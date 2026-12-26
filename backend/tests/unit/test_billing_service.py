import hashlib
import hmac
import json
from datetime import datetime, timezone
from types import SimpleNamespace
from uuid import uuid4

import pytest

from app.core.errors import AppError
from app.db.models import AgencyPlanCheckout
from app.db import models_trips  # noqa: F401 - registers Trip relationships
from app.modules.billing import service


class _DB:
    def __init__(self, agency):
        self.agency = agency
        self.attempt = None
        self.commits = 0

    def scalar(self, query):
        return None

    def add(self, value):
        if isinstance(value, AgencyPlanCheckout):
            self.attempt = value

    def commit(self):
        self.commits += 1


def test_chargily_checkout_uses_test_api_and_records_period(monkeypatch):
    agency = SimpleNamespace(id=uuid4(), plan_tier="simple", plan_expires_at=None)
    db = _DB(agency)
    captured = {}
    monkeypatch.setattr(service, "_secret", lambda: "test_sk_example")
    monkeypatch.setattr(service, "_amount", lambda period: 1000 if period == "monthly" else 10000)
    monkeypatch.setattr(service, "_agency", lambda *args, **kwargs: agency)
    monkeypatch.setattr(service, "_return_origin", lambda: "https://safra-travel-dz.vercel.app")
    monkeypatch.setattr(service, "get_settings", lambda: SimpleNamespace(chargily_webhook_url=""))

    def fake_api(method, path, *, payload):
        captured.update(method=method, path=path, payload=payload)
        return {"id": "checkout_123", "checkout_url": "https://pay.chargily.dz/test/checkouts/checkout_123/pay"}

    monkeypatch.setattr(service, "_api", fake_api)
    result = service.create_checkout(db, uuid4(), "monthly", "fr")
    assert result["checkout_id"] == "checkout_123"
    assert captured["path"] == "/checkouts"
    assert captured["payload"]["amount"] == 1000
    assert captured["payload"]["locale"] == "fr"
    assert db.attempt.period == "monthly"
    assert captured["payload"]["metadata"]["attempt_id"] == str(db.attempt.id)
    assert db.commits == 1


def test_paid_checkout_grants_one_month_once_and_rejects_wrong_amount():
    agency = SimpleNamespace(id=uuid4(), plan_tier="simple", plan_expires_at=None, updated_at=None)
    attempt = AgencyPlanCheckout(
        id=uuid4(), agency_id=agency.id, chargily_checkout_id="checkout_123",
        amount_dzd=1000, period="monthly", status="pending",
    )

    class _PaidDB:
        def __init__(self):
            self.commits = 0

        def scalar(self, query):
            assert query.get_execution_options()["populate_existing"]
            return attempt if query.column_descriptions[0]["entity"] is AgencyPlanCheckout else agency

        def commit(self):
            self.commits += 1

    db = _PaidDB()
    checkout = {
        "id": "checkout_123", "status": "paid", "livemode": False,
        "amount": 999, "currency": "dzd", "metadata": {"attempt_id": str(attempt.id)},
    }
    assert service._apply_checkout(db, attempt, checkout) is False
    assert agency.plan_tier == "simple"
    checkout["amount"] = 1000
    assert service._apply_checkout(db, attempt, checkout) is True
    assert agency.plan_tier == "pro"
    assert agency.plan_expires_at > datetime.now(timezone.utc)
    expiry = agency.plan_expires_at
    assert service._apply_checkout(db, attempt, checkout) is True
    assert agency.plan_expires_at == expiry
    assert attempt.status == "paid"


def test_new_tap_creates_fresh_checkout_instead_of_reusing_pending(monkeypatch):
    agency = SimpleNamespace(id=uuid4(), plan_tier="simple", plan_expires_at=None)
    db = _DB(agency)
    created = []
    monkeypatch.setattr(service, "_secret", lambda: "test_sk_example")
    monkeypatch.setattr(service, "_amount", lambda period: 2500)
    monkeypatch.setattr(service, "_agency", lambda *args, **kwargs: agency)
    monkeypatch.setattr(service, "_return_origin", lambda: "https://safra-travel-dz.vercel.app")
    monkeypatch.setattr(service, "get_settings", lambda: SimpleNamespace(chargily_webhook_url=""))

    def fake_api(method, path, *, payload):
        checkout_id = f"checkout_{len(created) + 1}"
        created.append(checkout_id)
        return {"id": checkout_id, "checkout_url": f"https://pay.chargily.dz/test/checkouts/{checkout_id}/pay"}

    monkeypatch.setattr(service, "_api", fake_api)
    first = service.create_checkout(db, uuid4(), "monthly", "en")
    second = service.create_checkout(db, uuid4(), "monthly", "en")
    assert first["checkout_id"] != second["checkout_id"]
    assert len(created) == 2


def test_expired_provider_checkout_closes_local_pending_attempt():
    attempt = AgencyPlanCheckout(
        id=uuid4(), agency_id=uuid4(), chargily_checkout_id="checkout_expired",
        amount_dzd=2500, period="monthly", status="pending",
    )
    db = SimpleNamespace(commit=lambda: None, scalar=lambda _: attempt)
    checkout = {
        "id": "checkout_expired", "status": "expired", "livemode": False,
        "amount": 2500, "currency": "dzd", "metadata": {"attempt_id": str(attempt.id)},
    }
    assert service._apply_checkout(db, attempt, checkout) is False
    assert attempt.status == "failed"


def test_webhook_requires_valid_signature_before_mutation(monkeypatch):
    monkeypatch.setattr(service, "_secret", lambda: "test_sk_example")
    payload = json.dumps({"type": "checkout.paid", "data": {"id": "checkout_123"}}).encode()
    with pytest.raises(AppError) as error:
        service.receive_webhook(SimpleNamespace(), payload, "wrong")
    assert error.value.code == "INVALID_BILLING_SIGNATURE"
    assert hmac.new(b"test_sk_example", payload, hashlib.sha256).hexdigest() != "wrong"


def test_expired_pro_downgrades_and_notifies_once(monkeypatch):
    agency = SimpleNamespace(
        id=uuid4(), owner_user_id=uuid4(), plan_tier="pro",
        plan_expires_at=datetime(2025, 1, 1, tzinfo=timezone.utc), updated_at=None,
    )
    notifications = []
    monkeypatch.setattr(service, "add_notification", lambda db, item: notifications.append(item))
    db = SimpleNamespace()
    assert service._expire(db, agency, datetime.now(timezone.utc)) is True
    assert agency.plan_tier == "simple"
    assert notifications[0].notification_type == "agency_plan_expired"
    assert service._expire(db, agency, datetime.now(timezone.utc)) is False
    assert len(notifications) == 1


def test_calendar_month_and_year_handle_leap_days():
    assert service._add_period(datetime(2024, 1, 31, tzinfo=timezone.utc), "monthly").day == 29
    assert service._add_period(datetime(2024, 2, 29, tzinfo=timezone.utc), "yearly") == datetime(2025, 2, 28, tzinfo=timezone.utc)
