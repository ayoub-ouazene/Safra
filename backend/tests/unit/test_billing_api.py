import hashlib
import hmac
import json

from app.db.models import AgencyPlanCheckout
from app.main import app
from app.modules.billing import service
from test_reservations_api import agency_token, client, traveler_token


def test_agency_checkout_and_signed_webhook_activate_pro(client, monkeypatch):
    agency = agency_token(client)
    traveler = traveler_token(client)
    assert client.get("/api/v1/agency/billing/status", headers=traveler).status_code == 403
    assert client.post("/api/v1/agency/billing/checkouts", headers=traveler, json={"period": "monthly"}).status_code == 403

    monkeypatch.setattr(service, "_secret", lambda: "test_sk_example")
    monkeypatch.setattr(service, "_amount", lambda period: 1200 if period == "monthly" else 12000)
    checkout_response = {
        "id": "checkout_123",
        "checkout_url": "https://pay.chargily.dz/test/checkouts/checkout_123/pay",
    }
    monkeypatch.setattr(service, "_api", lambda method, path, *, payload=None: checkout_response)
    response = client.post(
        "/api/v1/agency/billing/checkouts", headers=agency,
        json={"period": "monthly", "locale": "fr"},
    )
    assert response.status_code == 200, response.text
    assert response.json()["checkout_id"] == "checkout_123"
    with app.state.test_session_factory() as db:
        attempt = db.query(AgencyPlanCheckout).one()
        attempt_id = str(attempt.id)

    paid = {
        "id": "event_123", "type": "checkout.paid", "livemode": "false",
        "data": {
            "id": "checkout_123", "status": "paid", "amount": 1200,
            "metadata": {"attempt_id": attempt_id},
        },
    }
    verified_checkout = {
        **paid["data"], "currency": "dzd", "livemode": False,
    }
    def provider_response(method, path, *, payload=None):
        assert method == "GET"
        assert path == "/checkouts/checkout_123"
        return verified_checkout
    monkeypatch.setattr(service, "_api", provider_response)
    raw = json.dumps(paid, separators=(",", ":")).encode()
    assert client.post(
        "/api/v1/billing/chargily/webhook", content=raw,
        headers={"signature": "wrong", "content-type": "application/json"},
    ).status_code == 403
    signature = hmac.new(b"test_sk_example", raw, hashlib.sha256).hexdigest()
    first = client.post(
        "/api/v1/billing/chargily/webhook", content=raw,
        headers={"signature": signature, "content-type": "application/json"},
    )
    assert first.status_code == 200, first.text
    activated = client.get("/api/v1/agency/billing/status", headers=agency).json()
    assert activated["plan"] == "pro"
    assert activated["expires_at"] is not None
    assert client.post(
        "/api/v1/billing/chargily/webhook", content=raw,
        headers={"signature": signature, "content-type": "application/json"},
    ).status_code == 200
    assert client.get("/api/v1/agency/billing/status", headers=agency).json()["expires_at"] == activated["expires_at"]
    assert client.get("/api/v1/agency/me", headers=agency).json()["plan_tier"] == "pro"


def test_return_from_browser_can_reconcile_paid_checkout(client, monkeypatch):
    agency = agency_token(client)
    monkeypatch.setattr(service, "_secret", lambda: "test_sk_example")
    monkeypatch.setattr(service, "_amount", lambda period: 2500 if period == "monthly" else 25000)
    monkeypatch.setattr(service, "_api", lambda method, path, *, payload=None: {
        "id": "checkout_reconcile",
        "checkout_url": "https://pay.chargily.dz/test/checkouts/checkout_reconcile/pay",
    })
    started = client.post(
        "/api/v1/agency/billing/checkouts", headers=agency,
        json={"period": "yearly", "locale": "ar"},
    )
    assert started.status_code == 200, started.text
    with app.state.test_session_factory() as db:
        attempt = db.query(AgencyPlanCheckout).one()
        attempt_id = str(attempt.id)

    def paid_checkout(method, path, *, payload=None):
        assert method == "GET"
        assert path == "/checkouts/checkout_reconcile"
        return {
            "id": "checkout_reconcile", "status": "paid", "amount": 25000,
            "currency": "dzd", "livemode": False,
            "metadata": {"attempt_id": attempt_id},
        }

    monkeypatch.setattr(service, "_api", paid_checkout)
    response = client.post("/api/v1/agency/billing/reconcile", headers=agency)
    assert response.status_code == 200, response.text
    assert response.json()["plan"] == "pro"
    assert response.json()["expires_at"] is not None
