from datetime import UTC, date, datetime, timedelta
from hashlib import sha256
from uuid import UUID, uuid4

import pytest
from conftest import install_registration, register_verified
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event, func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import sessionmaker

from app.core.config import get_settings
from app.core.dependencies import get_db
from app.core.security import verify_password
from app.db.models import (
    AgencyProfile,
    AuthIdentity,
    Base,
    TravelerProfile,
    User,
    UserSession,
)
from app.db.models_email_otp import EmailOtpChallenge
from app.db.models_registration import PendingRegistration
from app.main import app
from app.modules.auth import service as auth_service
from app.modules.auth.google_identity import GoogleIdentity
from app.modules.auth.router import get_registration_service
from app.modules.auth.schemas import TravelerRegistration
from app.modules.email.service import EmailErrorCode
from app.modules.email_otp.contracts import EmailOtpError, OtpErrorCode
from app.modules.profiles import validation as profile_validation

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
            AuthIdentity.__table__,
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


@pytest.fixture
def freeze_birth_date_clock(monkeypatch):
    def freeze(reference):
        instant = datetime.fromisoformat(reference).replace(tzinfo=UTC)

        class FrozenDateTime(datetime):
            @classmethod
            def now(cls, tz):
                return instant.astimezone(tz)

        monkeypatch.setattr(profile_validation, "datetime", FrozenDateTime)

    return freeze


@pytest.mark.parametrize("google", [False, True], ids=["email", "google"])
@pytest.mark.parametrize(
    ("reference", "birth_date", "valid", "age_error"),
    [
        pytest.param("2026-12-17T23:15:00", "2026-12-18", False, True, id="today"),
        pytest.param("2026-12-17T23:15:00", "2015-05-10", False, True, id="underage"),
        pytest.param("2026-12-17T23:15:00", "2014-12-18", True, False, id="birthday"),
        pytest.param("2026-12-17T23:15:00", "2014-12-19", False, True, id="tomorrow"),
        pytest.param("2026-12-17T23:15:00", "2014-12-17", True, False, id="yesterday"),
        pytest.param("2026-12-17T23:15:00", "1900-01-01", True, False, id="older"),
        pytest.param("2026-12-17T23:15:00", "2026-12-19", False, False, id="future"),
        pytest.param("2026-12-17T23:15:00", "2008-02-30", False, False, id="invalid"),
        pytest.param("2024-02-28T11:00:00", "2012-02-29", False, True, id="leap-feb28"),
        pytest.param("2024-02-29T11:00:00", "2012-02-29", True, False, id="leap-feb29"),
        pytest.param(
            "2028-02-29T11:00:00", "2016-02-28", True, False, id="feb29-older"
        ),
        pytest.param(
            "2028-02-29T11:00:00", "2016-03-01", False, True, id="feb29-younger"
        ),
    ],
)
def test_traveler_registration_minimum_age(
    registration,
    monkeypatch,
    freeze_birth_date_clock,
    google,
    reference,
    birth_date,
    valid,
    age_error,
):
    client, factory, mailbox, _ = registration
    freeze_birth_date_clock(reference)
    payload = {**_TRAVELER, "date_of_birth": birth_date}
    path = f"{_BASE}/register/traveler"
    if google:
        del payload["email"]
        del payload["password"]
        payload["id_token"] = "fixture-only-google-token"
        path = f"{_BASE}/google/register/traveler"

        def verify_google_token(_):
            assert valid, (
                "Age and date validation must run before Firebase verification"
            )
            return GoogleIdentity("age-fixture-uid", "agefixture@gmail.com")

        monkeypatch.setattr(auth_service, "verify_google_token", verify_google_token)

    response = client.post(path, json=payload)
    if not valid:
        assert response.status_code == 422
        error = response.json()["error"]
        assert error["code"] == "REQUEST_VALIDATION_FAILED"
        detail = error["details"][0]
        assert detail["location"] == ["body", "date_of_birth"]
        assert (detail["type"] == "traveler_registration_minimum_age") == age_error
        assert mailbox.messages == {}
        assert _counts(factory) == [0, 0, 0, 0]
        with factory() as db:
            assert db.scalar(select(func.count()).select_from(PendingRegistration)) == 0
            assert db.scalar(select(func.count()).select_from(EmailOtpChallenge)) == 0
        return

    if google:
        assert response.status_code == 201
        assert mailbox.messages == {}
    else:
        assert response.status_code == 202
        assert _counts(factory) == [0, 0, 0, 0]
        info = response.json()
        verified = _verify(
            client,
            info,
            {"Authorization": "Bearer " + info["continuation_token"]},
            mailbox.code(payload["email"]),
        )
        assert verified.status_code == 201
    assert _counts(factory) == [1, 1, 0, 1]
    with factory() as db:
        assert db.scalar(select(TravelerProfile.date_of_birth)) == date.fromisoformat(
            birth_date
        )


def test_underage_pending_traveler_cannot_resend_or_create_account(
    registration, freeze_birth_date_clock
):
    client, factory, mailbox, clock = registration
    freeze_birth_date_clock("2026-12-18T11:00:00")
    info, headers = _start(client, "traveler", _TRAVELER)
    code = mailbox.code(_TRAVELER["email"])
    with factory.begin() as db:
        row = db.get(PendingRegistration, UUID(info["registration_id"]))
        row.role_data = {**row.role_data, "date_of_birth": "2026-12-18"}

    clock.advance(61)
    resend = client.post(
        _url(info) + "/resend",
        headers=headers,
        json={"challenge_id": info["challenge"]["challenge_id"]},
    )
    assert resend.status_code == 410
    assert _verify(client, info, headers, code).status_code == 410
    assert _counts(factory) == [0, 0, 0, 0]
    with factory() as db:
        challenges = db.scalars(select(EmailOtpChallenge)).all()
        assert len(challenges) == 1
        assert challenges[0].consumed_at is None


@pytest.mark.parametrize("google", [False, True])
@pytest.mark.parametrize(
    ("role", "required", "invalid", "location"),
    [
        ("traveler", "first_name", "123", "first_name"),
        ("traveler", "last_name", "   ", "last_name"),
        ("traveler", "first_name", "ت" * 160, "last_name"),
        ("traveler", "phone_e164", "05551A3456", "phone_e164"),
        ("traveler", "date_of_birth", "1998-03-12T00:00:00", "date_of_birth"),
        ("traveler", "date_of_birth", "2001-02-29", "date_of_birth"),
        ("traveler", "date_of_birth", "2999-01-01", "date_of_birth"),
        ("traveler", "home_wilaya_code", "99", "home_wilaya_code"),
        ("agency", "agency_name", "  ", "agency_name"),
        ("agency", "agency_name", "ش" * 181, "agency_name"),
        ("agency", "contact_phone_e164", "+33555123456", "contact_phone_e164"),
        ("agency", None, {"wilaya_code": "00"}, "wilaya_code"),
        ("agency", None, {"city": "س" * 121}, "city"),
    ],
)
def test_invalid_role_details_stop_before_registration(
    registration, monkeypatch, google, role, required, invalid, location
):
    client, factory, mailbox, _ = registration
    monkeypatch.setattr(
        auth_service,
        "verify_google_token",
        lambda _: pytest.fail("Role details should be validated before Firebase"),
    )
    payload = dict(_TRAVELER if role == "traveler" else _AGENCY)
    if google:
        payload.pop("email")
        payload.pop("password")
        payload["id_token"] = "fixture-only-google-token"
    path = f"{_BASE}{'/google' if google else ''}/register/{role}"
    if required is not None:
        missing = client.post(
            path, json={k: v for k, v in payload.items() if k != required}
        )
        assert missing.status_code == 422
        assert missing.json()["error"]["details"][0]["location"] == ["body", required]
        payload[required] = invalid
    else:
        payload.update(invalid)
    rejected = client.post(path, json=payload)
    assert rejected.status_code == 422
    error = rejected.json()["error"]
    assert error["code"] == "REQUEST_VALIDATION_FAILED"
    assert error["details"][0]["location"] == ["body", location]
    assert "input" not in error["details"][0]
    assert mailbox.messages == {}
    assert _counts(factory) == [0, 0, 0, 0]
    with factory() as db:
        assert db.scalar(select(func.count()).select_from(PendingRegistration)) == 0
        assert db.scalar(select(func.count()).select_from(EmailOtpChallenge)) == 0


@pytest.mark.parametrize(
    ("role", "payload"), [("traveler", _TRAVELER), ("agency", _AGENCY)]
)
@pytest.mark.parametrize(
    ("field", "invalid", "code"),
    [
        ("email", None, "REQUEST_VALIDATION_FAILED"),
        ("email", "no-at-sign", "REQUEST_VALIDATION_FAILED"),
        ("email", "test..one@example.com", "REGISTRATION_EMAIL_INVALID"),
        ("password", None, "REQUEST_VALIDATION_FAILED"),
        ("password", "short", "REQUEST_VALIDATION_FAILED"),
        ("password", "🔑" * 129, "REQUEST_VALIDATION_FAILED"),
    ],
)
def test_invalid_email_or_password_never_opens_otp(
    registration, role, payload, field, invalid, code
):
    client, factory, mailbox, _ = registration
    data = dict(payload)
    if invalid is None:
        del data[field]
    else:
        data[field] = invalid
    response = client.post(f"{_BASE}/register/{role}", json=data)
    assert response.status_code == 422
    assert response.json()["error"]["code"] == code
    assert mailbox.messages == {}
    assert _counts(factory) == [0, 0, 0, 0]
    with factory() as db:
        assert db.scalar(select(func.count()).select_from(PendingRegistration)) == 0
        assert db.scalar(select(func.count()).select_from(EmailOtpChallenge)) == 0


@pytest.mark.parametrize(
    ("role", "payload"), [("traveler", _TRAVELER), ("agency", _AGENCY)]
)
def test_two_step_registration_creates_account_profile_and_session_only_after_otp(
    registration, role, payload
):
    client, factory, mailbox, clock = registration
    raw_password = " 🔑🔑🔑🔑 "
    through_request = {
        **payload,
        "email": f"  {payload['email'].upper()}  ",
        "password": raw_password,
    }
    if role == "traveler":
        through_request.update(
            first_name="  Test ", phone_e164=" 00213 (555) 00-00-01 "
        )
    else:
        through_request.update(
            agency_name="  Test Agency ",
            contact_phone_e164=" +213 (555) 00-00-02 ",
            city="  Oran ",
            address_text="   ",
        )
    body, headers = _start(client, role, through_request)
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
        assert pending.password_hash != raw_password and verify_password(
            raw_password, pending.password_hash
        )
        assert "password" not in pending.role_data
        assert pending.role_data == (
            {
                "first_name": "Test",
                "last_name": "Traveler",
                "phone_e164": "+213555000001",
                "date_of_birth": "1998-03-12",
                "home_wilaya_code": "16",
            }
            if role == "traveler"
            else {
                "agency_name": "Test Agency",
                "contact_phone_e164": "+213555000002",
                "city": "Oran",
                "wilaya_code": "31",
                "address_text": None,
                "description": None,
                "website_url": None,
                "owner_first_name_latin": None,
                "owner_last_name_latin": None,
                "owner_first_name_arabic": None,
                "owner_last_name_arabic": None,
                "owner_date_of_birth": None,
            }
        )
        assert (
            challenge.context_id == pending.id
            and challenge.context_kind == "registration"
        )
    assert (
        client.post(
            f"{_BASE}/login", json={"email": payload["email"], "password": raw_password}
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
            f"{_BASE}/login", json={"email": payload["email"], "password": raw_password}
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
