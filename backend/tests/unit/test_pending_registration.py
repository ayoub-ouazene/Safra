from datetime import UTC, datetime, timedelta
from hashlib import sha256
from uuid import UUID, uuid4

import pytest
from app.core.config import get_settings
from app.core.dependencies import get_db
from app.core.security import verify_password
from app.db.models import AgencyProfile, Base, TravelerProfile, User, UserSession
from app.db.models_email_otp import EmailOtpChallenge
from app.db.models_registration import PendingRegistration
from app.main import app
from app.modules.auth.router import get_registration_service
from app.modules.auth.schemas import TravelerRegistration
from app.modules.email.service import EmailErrorCode
from app.modules.email_otp.contracts import EmailOtpError, OtpErrorCode
from conftest import install_registration, register_verified
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event, func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import sessionmaker

_BASE = "/api/v1/auth"
_PASSWORD = "local-only-registration-test"
_TRAVELER = {
    "email": "traveler@example.com",
    "password": _PASSWORD,
    "first_name": "Test",
    "last_name": "Traveler",
    "phone_e164": "0555000001",
    "date_of_birth": "1998-03-12",
    "home_wilaya_code": "16",
}
_AGENCY = {
    "email": "agency@example.com",
    "password": _PASSWORD,
    "agency_name": "Test Agency",
    "contact_phone_e164": "0555000002",
    "city": "Oran",
    "wilaya_code": "31",
}


class _Clock:
    now = datetime(2026, 12, 18, 12, 30, tzinfo=UTC)

    def __call__(self):
        return self.now

    def advance(self, seconds):
        self.now += timedelta(seconds=seconds)


@pytest.fixture
def registration(tmp_path, monkeypatch):
    engine = create_engine(f"sqlite:///{(tmp_path / 'registration.db').as_posix()}")
    Base.metadata.create_all(
        engine,
        tables=[
            User.__table__,
            TravelerProfile.__table__,
            AgencyProfile.__table__,
            UserSession.__table__,
        ],
    )
    factory = sessionmaker(engine, autoflush=False)
    clock = _Clock()
    monkeypatch.setenv("SECRET_KEY", "unit-test-jwt-key-for-pending-registrations")
    get_settings.cache_clear()

    def get_test_db():
        with factory() as session:
            yield session

    app.dependency_overrides[get_db] = get_test_db
    mailbox = install_registration(app, factory, clock=clock)
    try:
        with TestClient(app, client=("192.0.2.10", 50000)) as client:
            yield client, factory, mailbox, clock
    finally:
        app.dependency_overrides.clear()
        get_settings.cache_clear()
        engine.dispose()


def _start(client, role, data, locale="ar"):
    response = client.post(
        f"{_BASE}/register/{role}", json=data, params={"locale": locale}
    )
    assert response.status_code == 202, response.text
    assert response.headers["cache-control"] == "no-store"
    assert {"access_token", "refresh_token", "password", "email"}.isdisjoint(
        response.json()
    )
    info = response.json()
    return info, {"Authorization": "Bearer " + info["continuation_token"]}


def _url(info):
    return f"{_BASE}/registrations/{info['registration_id']}"


def _verify(client, info, headers, code, challenge_id=None, **extra):
    return client.post(
        _url(info) + "/verify",
        headers=headers,
        json={
            "challenge_id": challenge_id or info["challenge"]["challenge_id"],
            "code": code,
            **extra,
        },
    )


def _counts(factory):
    with factory() as db:
        return [
            db.scalar(select(func.count()).select_from(model))
            for model in (User, TravelerProfile, AgencyProfile, UserSession)
        ]


@pytest.mark.parametrize(
    ("role", "payload"), [("traveler", _TRAVELER), ("agency", _AGENCY)]
)
def test_two_step_registration_creates_account_profile_and_session_only_after_otp(
    registration, role, payload
):
    client, factory, mailbox, clock = registration
    body, headers = _start(client, role, {**payload, "email": payload["email"].upper()})
    assert _counts(factory) == [0, 0, 0, 0]
    assert (
        body["state"] == "pending"
        and body["challenge"]["delivery_status"] == "accepted"
    )
    assert body["resend_available"] is False
    assert (
        '<html lang="ar" dir="rtl">' in mailbox.messages[payload["email"]].html_content
    )
    otp = mailbox.code(payload["email"])
    assert otp not in body.values()
    with factory() as db:
        pending = db.get(PendingRegistration, UUID(body["registration_id"]))
        challenge = db.get(EmailOtpChallenge, UUID(body["challenge"]["challenge_id"]))
        assert pending.email == payload["email"]
        assert (
            pending.continuation_digest
            == sha256(body["continuation_token"].encode()).digest()
        )
        assert pending.password_hash != _PASSWORD and verify_password(
            _PASSWORD, pending.password_hash
        )
        assert "password" not in pending.role_data
        assert (
            challenge.context_id == pending.id
            and challenge.context_kind == "registration"
        )
    assert (
        client.post(
            f"{_BASE}/login", json={"email": payload["email"], "password": _PASSWORD}
        ).status_code
        == 401
    )
    wrong = f"{(int(otp) + 1) % 1_000_000:06d}"
    assert (
        _verify(client, body, headers, wrong).json()["error"]["code"]
        == "REGISTRATION_CODE_INVALID"
    )
    assert _counts(factory) == [0, 0, 0, 0]
    with factory() as db:
        assert (
            db.get(
                EmailOtpChallenge, UUID(body["challenge"]["challenge_id"])
            ).failed_attempts
            == 1
        )

    completed = _verify(client, body, headers, otp)
    assert completed.status_code == 201
    assert completed.headers["cache-control"] == "no-store"
    assert completed.json()["access_token"] and completed.json()["refresh_token"]
    assert _counts(factory) == [1, int(role == "traveler"), int(role == "agency"), 1]
    with factory() as db:
        user = db.scalar(select(User))
        assert user.email_verified_at.replace(tzinfo=UTC) == clock.now
        if role == "agency":
            assert user.agency_profile.verification_status == "unverified"
        pending = db.get(PendingRegistration, UUID(body["registration_id"]))
        assert (
            pending.role_data is None
            and pending.password_hash is None
            and pending.completed_at is not None
        )
    assert (
        _verify(client, body, headers, otp).json()["error"]["code"]
        == "REGISTRATION_COMPLETED"
    )
    status = client.get(_url(body), headers=headers).json()
    assert (
        status["state"] == "completed"
        and status["challenge"] is None
        and "continuation_token" not in status
    )
    assert _counts(factory)[-1] == 1
    assert (
        client.post(
            f"{_BASE}/login", json={"email": payload["email"], "password": _PASSWORD}
        ).status_code
        == 200
    )


def test_resend_cooldown_old_code_and_lost_resend_response_recovery(registration):
    client, factory, mailbox, clock = registration
    body, headers = _start(client, "traveler", _TRAVELER)
    previous = body["challenge"]
    first_code = mailbox.code(_TRAVELER["email"])
    url = _url(body) + "/resend"
    retry = client.post(
        url, headers=headers, json={"challenge_id": previous["challenge_id"]}
    )
    assert (
        retry.status_code == 429
        and retry.json()["error"]["details"]["retry_after_seconds"] == 60
    )
    clock.advance(60)
    assert client.get(_url(body), headers=headers).json()["resend_available"] is True
    sent = client.post(
        url, headers=headers, json={"challenge_id": previous["challenge_id"]}
    )
    assert sent.status_code == 202
    recovered = client.get(_url(body), headers=headers).json()
    assert recovered["challenge"] == sent.json()["challenge"]
    assert recovered["challenge"]["expires_at"] == previous["expires_at"]
    assert recovered["challenge"]["challenge_id"] != previous["challenge_id"]
    assert client.post(url, headers=headers, json={}).json() == recovered
    assert (
        client.post(
            url, headers=headers, json={"challenge_id": previous["challenge_id"]}
        ).status_code
        == 409
    )
    assert _verify(client, body, headers, first_code).status_code == 400
    assert _verify(client, recovered, headers, first_code).status_code == 400
    assert _counts(factory) == [0, 0, 0, 0]
    assert (
        _verify(
            client, recovered, headers, mailbox.code(_TRAVELER["email"])
        ).status_code
        == 201
    )


def test_expiry_and_cancellation_allow_fresh_registration_without_account_reservation(
    registration,
):
    client, factory, mailbox, clock = registration
    body, headers = _start(client, "traveler", _TRAVELER)
    clock.advance(600)
    code = mailbox.code(_TRAVELER["email"])
    assert client.get(_url(body), headers=headers).json()["state"] == "expired"
    assert _verify(client, body, headers, code).status_code == 410
    second, second_headers = _start(client, "traveler", _TRAVELER)
    assert client.delete(_url(second), headers=second_headers).status_code == 204
    assert client.delete(_url(second), headers=second_headers).status_code == 204
    assert (
        _verify(
            client, second, second_headers, mailbox.code(_TRAVELER["email"])
        ).status_code
        == 410
    )
    with factory() as db:
        cancelled = db.get(PendingRegistration, UUID(second["registration_id"]))
        assert (
            cancelled.cancelled_at is not None
            and cancelled.password_hash is None
            and cancelled.role_data is None
        )
    assert _counts(factory) == [0, 0, 0, 0]
    assert register_verified(client, "traveler", json=_TRAVELER).status_code == 201


def test_continuation_credentials_and_challenges_cannot_be_swapped_or_used_to_change_email(
    registration,
):
    client, factory, mailbox, _ = registration
    old, old_headers = _start(client, "traveler", _TRAVELER)
    new, new_headers = _start(
        client, "traveler", {**_TRAVELER, "email": "new-address@example.com"}
    )
    old_code = mailbox.code(_TRAVELER["email"])
    unknown = f"{_BASE}/registrations/{uuid4()}"
    assert client.get(_url(old), headers=new_headers).status_code == 404
    assert client.get(unknown, headers=new_headers).status_code == 404
    assert client.get(_url(old)).status_code == 404
    assert client.delete(_url(old), headers=new_headers).status_code == 404
    assert _verify(client, old, new_headers, old_code).status_code == 404
    assert (
        _verify(
            client,
            new,
            new_headers,
            old_code,
            challenge_id=old["challenge"]["challenge_id"],
        ).status_code
        == 400
    )
    assert (
        _verify(
            client, old, old_headers, old_code, email="new-address@example.com"
        ).status_code
        == 422
    )
    assert _counts(factory) == [0, 0, 0, 0]
    assert _verify(client, old, old_headers, old_code).status_code == 201
    with factory() as db:
        assert db.scalar(select(User.email)) == _TRAVELER["email"]


def test_public_attempts_with_nonexistent_ids_charge_rate_limit_and_ignore_forwarded_ip(
    registration,
):
    client, factory, _, _ = registration
    for index in range(30):
        response = client.post(
            f"{_BASE}/registrations/{uuid4()}/verify",
            headers={"X-Forwarded-For": f"198.51.100.{index}"},
            json={"challenge_id": str(uuid4()), "code": "012345"},
        )
        assert response.status_code == 404
    blocked = client.get(
        f"{_BASE}/registrations/{uuid4()}",
        headers={"X-Forwarded-For": "198.51.100.100"},
    )
    assert (
        blocked.status_code == 429
        and blocked.json()["error"]["code"] == "REGISTRATION_RATE_LIMITED"
    )
    assert _counts(factory) == [0, 0, 0, 0]


def test_duplicate_legacy_email_and_traveler_phone_are_rejected(registration):
    client, factory, _, _ = registration
    with factory.begin() as db:
        db.add(
            User(
                email=_TRAVELER["email"].upper(),
                phone_e164="+213555000001",
                account_type="traveler",
                password_hash="legacy-test-fixture",
            )
        )
    bad_email = client.post(
        f"{_BASE}/register/agency", json={**_AGENCY, "email": _TRAVELER["email"]}
    )
    bad_phone = client.post(
        f"{_BASE}/register/traveler",
        json={**_TRAVELER, "email": "different@example.com"},
    )
    for response in (bad_email, bad_phone):
        assert response.status_code == 409
        assert response.json()["error"]["code"] == "ACCOUNT_ALREADY_EXISTS"
    with factory() as db:
        assert db.scalar(select(func.count()).select_from(PendingRegistration)) == 0


def test_database_failure_rolls_back_consumption_profile_user_and_session(
    registration, caplog
):
    client, factory, mailbox, _ = registration
    body, headers = _start(client, "agency", _AGENCY)
    private_value = "test-private-persistence-parameter"

    def reject(*args):
        raise IntegrityError(
            "synthetic failure", {"private": private_value}, Exception("write failed")
        )

    event.listen(UserSession, "before_insert", reject)
    try:
        failed = _verify(client, body, headers, mailbox.code(_AGENCY["email"]))
    finally:
        event.remove(UserSession, "before_insert", reject)
    assert (
        failed.status_code == 503
        and failed.json()["error"]["code"] == "REGISTRATION_UNAVAILABLE"
    )
    assert private_value not in failed.text + caplog.text
    assert _counts(factory) == [0, 0, 0, 0]
    with factory() as db:
        assert (
            db.get(
                EmailOtpChallenge, UUID(body["challenge"]["challenge_id"])
            ).consumed_at
            is None
        )
        pending = db.get(PendingRegistration, UUID(body["registration_id"]))
        assert pending.completed_at is None and pending.password_hash is not None
    assert (
        _verify(client, body, headers, mailbox.code(_AGENCY["email"])).status_code
        == 201
    )


@pytest.mark.parametrize(
    ("provider_error", "delivery_status", "can_verify"),
    [
        (EmailErrorCode.PROVIDER_REJECTED, "failed", False),
        (EmailErrorCode.TIMEOUT, "uncertain", True),
    ],
)
def test_provider_errors_expose_only_safe_delivery_state(
    registration, provider_error, delivery_status, can_verify
):
    client, factory, mailbox, clock = registration
    mailbox.failure = provider_error
    body, headers = _start(client, "agency", _AGENCY)
    assert body["challenge"]["delivery_status"] == delivery_status
    assert provider_error not in str(body)
    assert _counts(factory) == [0, 0, 0, 0]
    verified = _verify(client, body, headers, mailbox.code(_AGENCY["email"]))
    assert verified.status_code == (201 if can_verify else 400)
    if not can_verify:
        clock.advance(60)
        mailbox.failure = None
        response = client.post(
            _url(body) + "/resend",
            headers=headers,
            json={"challenge_id": body["challenge"]["challenge_id"]},
        )
        assert response.json()["challenge"]["delivery_status"] == "accepted"
        assert (
            _verify(
                client, response.json(), headers, mailbox.code(_AGENCY["email"])
            ).status_code
            == 201
        )


def test_exhausted_otp_cannot_be_recovered_by_resend(registration):
    client, factory, mailbox, clock = registration
    body, headers = _start(client, "traveler", _TRAVELER)
    otp = mailbox.code(_TRAVELER["email"])
    wrong = f"{(int(otp) + 1) % 1_000_000:06d}"
    for _ in range(4):
        assert _verify(client, body, headers, wrong).status_code == 400
    assert (
        _verify(client, body, headers, wrong).json()["error"]["code"]
        == "REGISTRATION_ATTEMPTS_EXHAUSTED"
    )
    clock.advance(60)
    assert _verify(client, body, headers, otp).status_code == 429
    assert client.get(_url(body), headers=headers).json()["resend_available"] is False
    resent = client.post(
        _url(body) + "/resend",
        headers=headers,
        json={"challenge_id": body["challenge"]["challenge_id"]},
    )
    assert (
        resent.status_code == 429
        and resent.json()["error"]["code"] == "REGISTRATION_ATTEMPTS_EXHAUSTED"
    )
    assert _counts(factory) == [0, 0, 0, 0]


def test_recover_pending_registration_before_otp_dispatch_respects_outer_expiry(
    registration,
):
    client, factory, mailbox, clock = registration
    service = client.app.dependency_overrides[get_registration_service].service
    registration_id, token = service._create(
        TravelerRegistration.model_validate(_TRAVELER), _TRAVELER["email"], "fr"
    )
    headers = {"Authorization": f"Bearer {token}"}
    url = f"{_BASE}/registrations/{registration_id}"
    status = client.get(url, headers=headers).json()
    assert status["challenge"] is None and status["resend_available"] is True
    clock.advance(19 * 60)
    response = client.post(url + "/resend", headers=headers, json={})
    assert response.status_code == 202
    status = response.json()
    assert status["challenge"]["expires_at"] == status["expires_at"]
    assert (
        "Ce code expire dans 1 minute."
        in mailbox.messages[_TRAVELER["email"]].text_content
    )
    clock.advance(60)
    assert (
        _verify(client, status, headers, mailbox.code(_TRAVELER["email"])).status_code
        == 410
    )
    assert _counts(factory) == [0, 0, 0, 0]


def test_configuration_failure_exposes_no_provider_details_or_pending_credentials(
    registration, monkeypatch
):
    client, factory, mailbox, _ = registration
    service = client.app.dependency_overrides[get_registration_service].service

    def reject():
        raise EmailOtpError(OtpErrorCode.CONFIGURATION)

    monkeypatch.setattr(service._otp, "validate_submission_configuration", reject)
    response = client.post(f"{_BASE}/register/agency", json=_AGENCY)
    assert response.status_code == 503
    assert response.json()["error"]["code"] == "REGISTRATION_UNAVAILABLE"
    assert "BREVO" not in response.text and "continuation_token" not in response.text
    assert not mailbox.messages
    with factory() as db:
        assert db.scalar(select(func.count()).select_from(PendingRegistration)) == 0
