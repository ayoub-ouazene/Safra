import asyncio
import json
import os
from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta
from hashlib import sha256
from threading import Barrier, Event
from time import monotonic
from uuid import uuid4

import httpx
import pytest
from app.core.config import get_settings
from app.core.dependencies import get_db
from app.core.security import hash_password, verify_password
from app.db.models import (
    AgencyProfile,
    AuthIdentity,
    TravelerProfile,
    User,
    UserSession,
)
from app.db.models_password_reset import PasswordResetToken
from app.main import app
from app.modules.auth import password_reset
from app.modules.auth import service as auth_service
from app.modules.auth.google_identity import GoogleIdentity
from app.modules.auth.password_reset import PasswordResetService
from app.modules.auth.router import get_password_reset_service, get_registration_service
from app.modules.email.service import BrevoEmailService
from app.modules.email_otp.contracts import (
    EmailOtpError,
    OtpContext,
    OtpContextKind,
    OtpErrorCode,
    OtpPurpose,
    OtpTarget,
)
from conftest import install_registration, register_verified
from fastapi.testclient import TestClient
from pydantic import SecretStr
from sqlalchemy import create_engine, event, func, select, text
from sqlalchemy.engine import make_url
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import sessionmaker
from sqlalchemy.schema import CreateSchema, DropSchema

AUTH = "/api/v1/auth"
REQUEST = f"{AUTH}/password-reset/request"
CONFIRM = f"{AUTH}/password-reset/confirm"
ORIGIN = "https://safra.example.com"
OLD_PASSWORD = "old-test-password"
NEW_PASSWORD = " new🧳password "
GENERIC = {
    "message": "If the account is eligible, a password reset email will be sent."
}


@pytest.fixture
def sessions():
    raw_url = os.getenv("SAFRA_RESET_TEST_POSTGRES_URL")
    if not raw_url:
        pytest.skip(
            "Set SAFRA_RESET_TEST_POSTGRES_URL to a migrated disposable local database"
        )
    url = make_url(raw_url)
    if (
        url.drivername != "postgresql+psycopg"
        or url.host not in {"127.0.0.1", "::1", "localhost"}
        or not (url.database or "").startswith("safra_reset_test_")
        or url.query
    ):
        pytest.fail(
            "Use a loopback PostgreSQL URL and a database named safra_reset_test_*"
        )
    engine = create_engine(
        url, connect_args={"connect_timeout": 5}, hide_parameters=True
    )
    schema = f"reset_{uuid4().hex}"
    with engine.begin() as conn:
        conn.execute(CreateSchema(schema))
        for table in (
            "users",
            "traveler_profiles",
            "agency_profiles",
            "auth_identities",
            "user_sessions",
            "password_reset_tokens",
            "email_otp_rate_buckets",
            "email_otp_challenges",
            "pending_registrations",
        ):
            conn.execute(
                text(
                    f"CREATE TABLE {schema}.{table} (LIKE public.{table} INCLUDING ALL)"
                )
            )
        conn.execute(
            text(
                f"ALTER TABLE {schema}.password_reset_tokens ADD FOREIGN KEY (user_id) "
                f"REFERENCES {schema}.users (id) ON DELETE CASCADE"
            )
        )
    try:
        isolated = engine.execution_options(schema_translate_map={None: schema})
        yield sessionmaker(isolated, autoflush=False, expire_on_commit=False)
    finally:
        with engine.begin() as conn:
            conn.execute(DropSchema(schema, cascade=True))
        engine.dispose()


class Relay:
    def __init__(self):
        self.messages = []
        self.status = 201
        self.delay = 0
        self.pause = None

    async def post(self, request):
        assert str(request.url) == "https://api.brevo.com/v3/smtp/email"
        self.messages.append(json.loads(request.content))
        if self.pause is not None:
            entered, release = self.pause
            entered.set()
            assert await asyncio.to_thread(release.wait, 10)
        if self.delay:
            await asyncio.sleep(self.delay)
        if self.status == 408:
            raise httpx.ReadTimeout("simulated provider timeout")
        return httpx.Response(
            self.status, json={"messageId": "<mock@relay.example.com>"}
        )

    def token(self, position=-1):
        return (
            self.messages[position]["textContent"]
            .split("#token=", 1)[1]
            .splitlines()[0]
        )


@pytest.fixture
def recovery(sessions, monkeypatch):
    monkeypatch.setattr(password_reset, "_RESPONSE_FLOOR_SECONDS", 0)
    relay = Relay()
    settings = get_settings().model_copy(
        update={
            "password_reset_website_origin": ORIGIN,
            "brevo_api_key": SecretStr("mock-brevo-key"),
            "brevo_sender_email": "sender@example.com",
            "brevo_sender_name": "Safra",
        }
    )
    time = [datetime(2026, 12, 18, 12, 59, 45, tzinfo=UTC)]
    mailer = BrevoEmailService(settings, transport=httpx.MockTransport(relay.post))
    service = PasswordResetService(
        settings, sessions, mailer=mailer, clock=lambda: time[0]
    )

    def override_db():
        with sessions() as db:
            yield db

    app.dependency_overrides[get_db] = override_db
    app.dependency_overrides[get_password_reset_service] = lambda: service
    install_registration(app, sessions)
    try:
        with TestClient(app, client=("192.0.2.1", 8080)) as client:
            yield client, relay, time, service
    finally:
        app.dependency_overrides.clear()


def _user(sessions, email="recover@example.com", **overrides):
    defaults = {
        "account_type": "traveler",
        "email": email,
        "email_verified_at": datetime(2026, 10, 1, tzinfo=UTC),
        "password_hash": hash_password(OLD_PASSWORD),
        "account_status": "active",
    }
    with sessions.begin() as db:
        user = User(**(defaults | overrides))
        db.add(user)
    return user


def _request(client, email="recover@example.com", **extra):
    response = client.post(REQUEST, json={"email": email, **extra})
    assert response.status_code == 202
    assert response.json() == GENERIC
    assert response.headers["Cache-Control"] == "no-store"
    return response


def _confirm(client, token, password=NEW_PASSWORD):
    return client.post(CONFIRM, json={"token": token, "new_password": password})


def _assert_invalid(response):
    assert response.status_code == 400
    assert response.json()["error"]["code"] == "PASSWORD_RESET_TOKEN_INVALID"


def _rows(sessions):
    with sessions() as db:
        return db.scalars(
            select(PasswordResetToken).order_by(PasswordResetToken.created_at)
        ).all()


@pytest.mark.parametrize("role", ["traveler", "agency"])
def test_recover_verified_otp_accounts_and_preserve_profiles(
    sessions, recovery, monkeypatch, role
):
    client, relay, time, _ = recovery
    email = f"{role}@example.com"
    details = {
        "traveler": {
            "first_name": "Amina",
            "last_name": "Test",
            "phone_e164": "0555123456",
            "date_of_birth": "1997-01-12",
            "home_wilaya_code": "16",
        },
        "agency": {"agency_name": "Safra Agency", "contact_phone_e164": "0555123457"},
    }
    registered = register_verified(
        client, role, json=details[role] | {"email": email, "password": OLD_PASSWORD}
    )
    assert registered.status_code == 201
    old = registered.json()
    with sessions.begin() as db:
        user = db.scalar(select(User).where(User.email == email))
        user_id, verified_at = user.id, user.email_verified_at
        db.add(
            AuthIdentity(
                user_id=user_id, provider="firebase_google", subject="linked-google"
            )
        )

    response = client.post(
        REQUEST,
        headers={"host": "another.example.com"},
        json={"email": f"  {email.upper()} ", "locale": "ar-DZ"},
    )
    assert response.json() == GENERIC
    message = relay.messages[0]
    token = relay.token()
    assert len(token) == 43
    assert message["to"] == [
        {
            "email": email,
            "contactPixelTrackingConsent": False,
            "removeTrackingPixel": True,
        }
    ]
    assert 'lang="ar" dir="rtl"' in message["htmlContent"]
    assert f'href="{ORIGIN}/reset-password#token={token}"' in message["htmlContent"]
    assert "another.example.com" not in message["textContent"]
    (stored,) = _rows(sessions)
    assert stored.token_hash == sha256(token.encode()).hexdigest()
    assert stored.token_hash != token
    assert stored.user_id == user_id
    assert stored.expires_at == time[0] + timedelta(minutes=15)
    assert stored.consumed_at is None
    assert client.get("/reset-password").status_code == 404
    assert client.get(CONFIRM).status_code == 405
    assert _rows(sessions)[0].consumed_at is None

    reset = _confirm(client, token)
    assert reset.status_code == 204
    assert reset.content == b""
    _assert_invalid(_confirm(client, token))
    assert (
        client.post(
            f"{AUTH}/refresh", json={"refresh_token": old["refresh_token"]}
        ).status_code
        == 401
    )
    assert (
        client.get(
            f"{AUTH}/session",
            headers={"Authorization": f"Bearer {old['access_token']}"},
        ).status_code
        == 401
    )
    assert (
        client.post(
            f"{AUTH}/login", json={"email": email, "password": OLD_PASSWORD}
        ).status_code
        == 401
    )
    new = client.post(f"{AUTH}/login", json={"email": email, "password": NEW_PASSWORD})
    assert new.status_code == 200
    assert (
        client.get(
            f"{AUTH}/session",
            headers={"Authorization": f"Bearer {new.json()['access_token']}"},
        ).status_code
        == 200
    )
    assert (
        client.post(
            f"{AUTH}/refresh", json={"refresh_token": new.json()["refresh_token"]}
        ).status_code
        == 200
    )

    monkeypatch.setattr(
        auth_service,
        "verify_google_token",
        lambda _: GoogleIdentity("linked-google", email),
    )
    assert (
        client.post(
            f"{AUTH}/google", json={"id_token": "mock-google-id-token-for-test"}
        ).status_code
        == 200
    )
    with sessions() as db:
        user = db.get(User, user_id)
        assert user.email_verified_at == verified_at
        assert user.account_type == old["account_type"]
        assert verify_password(NEW_PASSWORD, user.password_hash)
        assert user.auth_identities[0].subject == "linked-google"
        if role == "traveler":
            assert db.get(TravelerProfile, user_id).full_name == "Amina Test"
        else:
            profile = db.scalar(
                select(AgencyProfile).where(AgencyProfile.owner_user_id == user_id)
            )
            assert profile.agency_name == "Safra Agency"
            assert profile.verification_status == "unverified"


def test_ineligible_and_unknown_requests_are_indistinguishable(sessions, recovery):
    client, relay, time, _ = recovery
    cases = {
        "unverified": {"email_verified_at": None},
        "google-only": {"password_hash": None},
        "suspended": {"account_status": "suspended"},
        "deactivated": {"account_status": "deactivated"},
        "deleted": {"deleted_at": time[0]},
    }
    for name, attrs in cases.items():
        user = _user(sessions, f"{name}@example.com", **attrs)
        if name == "google-only":
            with sessions.begin() as db:
                db.add(
                    AuthIdentity(
                        user_id=user.id,
                        provider="firebase_google",
                        subject="google-only",
                    )
                )
        _request(client, user.email)
    _request(client, "unknown@example.com")
    _request(client, "invalid..address@example.com")
    assert relay.messages == []
    assert _rows(sessions) == []
    with sessions() as db:
        unverified = db.scalar(
            select(User).where(User.email == "unverified@example.com")
        )
        assert unverified.email_verified_at is None
        google_only = db.scalar(
            select(User).where(User.email == "google-only@example.com")
        )
        assert google_only.password_hash is None


def test_latency_floor_is_shared_by_success_unknown_and_failure(
    sessions, recovery, monkeypatch
):
    client, relay, time, _ = recovery
    _user(sessions)
    monkeypatch.setattr(password_reset, "_RESPONSE_FLOOR_SECONDS", 0.15)
    relay.delay = 0.04
    for address, status in [
        ("recover@example.com", 201),
        ("unknown@example.com", 201),
        ("recover@example.com", 503),
    ]:
        relay.status = status
        start = monotonic()
        _request(client, address)
        assert monotonic() - start >= 0.15
        time[0] += timedelta(seconds=60)


@pytest.mark.parametrize("failure", [400, 408, 429, 503])
def test_failed_replacement_keeps_previous_token(sessions, recovery, caplog, failure):
    client, relay, time, _ = recovery
    _user(sessions)
    _request(client, locale="fr-CA")
    first = relay.token()
    assert "Réinitialiser le mot de passe" in relay.messages[0]["textContent"]
    time[0] += timedelta(seconds=60)
    relay.status = failure
    response = _request(client)
    failed = relay.token()
    assert first != failed
    assert failed not in response.text and failed not in caplog.text
    assert len(_rows(sessions)) == 1
    _assert_invalid(_confirm(client, failed))
    assert _confirm(client, first).status_code == 204


def test_replacement_cooldown_and_exact_expiry(sessions, recovery):
    client, relay, time, _ = recovery
    _user(sessions)
    _request(client, locale="es")
    assert 'lang="en" dir="ltr"' in relay.messages[0]["htmlContent"]
    first = relay.token()
    time[0] += timedelta(seconds=59)  # Crosses the hour while still cooling down.
    _request(client, "RECOVER@example.com")
    assert len(relay.messages) == 1
    time[0] += timedelta(seconds=1)
    _request(client)
    second = relay.token()
    assert first != second
    old, replacement = _rows(sessions)
    assert old.consumed_at == time[0]
    assert replacement.consumed_at is None
    _assert_invalid(_confirm(client, first))
    _assert_invalid(_confirm(client, "a" * 43))
    _assert_invalid(_confirm(client, "malformed"))
    time[0] = replacement.expires_at
    _assert_invalid(_confirm(client, second))


def test_invalid_password_leaves_the_token_usable(sessions, recovery):
    client, relay, _, _ = recovery
    _user(sessions)
    _request(client)
    token = relay.token()
    for password in ("12345", "🧳" * 129):
        invalid = _confirm(client, token, password)
        assert invalid.status_code == 422
        assert token not in invalid.text and password not in invalid.text
        assert invalid.json()["error"]["details"][0]["location"] == [
            "body",
            "new_password",
        ]
    assert _rows(sessions)[0].consumed_at is None
    assert _confirm(client, token, "🧳" * 128).status_code == 204


@pytest.mark.parametrize(
    "changes",
    [
        {"account_status": "suspended"},
        {"email_verified_at": None},
        {"password_hash": None},
    ],
)
def test_confirmation_rechecks_account_eligibility(sessions, recovery, changes):
    client, relay, _, _ = recovery
    user = _user(sessions)
    _request(client)
    with sessions.begin() as db:
        current = db.get(User, user.id)
        for field, value in changes.items():
            setattr(current, field, value)
    _assert_invalid(_confirm(client, relay.token()))
    assert _rows(sessions)[0].consumed_at is None


def test_per_recipient_quota_is_independent_of_otp(sessions, recovery, monkeypatch):
    client, relay, time, _ = recovery
    monkeypatch.setattr(password_reset, "_EMAIL_LIMIT_PER_HOUR", 2)
    _user(sessions)
    for _ in range(3):
        time[0] += timedelta(minutes=1)
        _request(client)
    assert len(relay.messages) == 2

    # Recovery spent two address slots. OTP should still admit all five of its own slots.
    registration = app.dependency_overrides[get_registration_service]()
    otp = registration._otp

    def issue_otp():
        target = OtpTarget(
            "recover@example.com",
            OtpPurpose.REGISTRATION,
            OtpContext(OtpContextKind.REGISTRATION, uuid4()),
        )
        return asyncio.run(otp.issue(target))

    for _ in range(5):
        issue_otp()
    with pytest.raises(EmailOtpError) as raised:
        issue_otp()
    assert raised.value.code == OtpErrorCode.RATE_LIMITED


@pytest.mark.parametrize("scope", ["_IP_LIMIT_PER_HOUR", "_GLOBAL_LIMIT_PER_DAY"])
def test_ip_and_global_limits_apply_before_account_lookup(
    sessions, recovery, monkeypatch, scope
):
    client, relay, _, _ = recovery
    monkeypatch.setattr(password_reset, scope, 1)
    _user(sessions)
    _request(client, "unknown@example.com")
    _request(client)
    assert relay.messages == []


def test_concurrent_requests_and_confirmations_only_succeed_once(sessions, recovery):
    client, relay, _, _ = recovery
    _user(sessions)

    def race(operation):
        gate = Barrier(3, timeout=10)

        def run():
            gate.wait()
            return operation()

        with ThreadPoolExecutor(max_workers=3) as workers:
            futures = [workers.submit(run) for _ in range(3)]
            return [future.result(timeout=15) for future in futures]

    race(lambda: _request(client))
    assert len(relay.messages) == 1
    results = race(lambda: _confirm(client, relay.token()))
    assert sorted(result.status_code for result in results) == [204, 400, 400]
    assert _rows(sessions)[0].consumed_at is not None


def test_reset_while_replacement_is_being_delivered(sessions, recovery):
    client, relay, time, _ = recovery
    _user(sessions)
    _request(client)
    first = relay.token()
    time[0] += timedelta(seconds=60)
    entered, release = Event(), Event()
    relay.pause = (entered, release)
    with ThreadPoolExecutor(max_workers=1) as workers:
        replacement = workers.submit(_request, client)
        try:
            assert entered.wait(5)
            assert _confirm(client, first).status_code == 204
        finally:
            release.set()
        replacement.result(timeout=10)
    assert len(relay.messages) == 2
    assert len(_rows(sessions)) == 1
    _assert_invalid(_confirm(client, relay.token()))


def test_delayed_provider_acceptance_cannot_supersede_a_newer_link(sessions, recovery):
    client, relay, time, _ = recovery
    _user(sessions)
    entered, release = Event(), Event()
    relay.pause = (entered, release)
    with ThreadPoolExecutor(max_workers=1) as workers:
        older = workers.submit(_request, client)
        try:
            assert entered.wait(5)
            relay.pause = None
            time[0] += timedelta(seconds=60)
            _request(client)
        finally:
            release.set()
        older.result(timeout=10)
    assert len(_rows(sessions)) == 1
    _assert_invalid(_confirm(client, relay.token(0)))
    assert _confirm(client, relay.token(1)).status_code == 204


def test_password_login_rechecks_credentials_after_a_concurrent_reset(
    sessions, recovery, monkeypatch
):
    client, relay, _, _ = recovery
    user = _user(sessions)
    _request(client)
    entered, release = Event(), Event()

    def verify_then_wait(password, encoded):
        verified = verify_password(password, encoded)
        entered.set()
        assert release.wait(10)
        return verified

    monkeypatch.setattr(auth_service, "verify_password", verify_then_wait)
    with ThreadPoolExecutor(max_workers=1) as workers:
        login = workers.submit(
            client.post,
            f"{AUTH}/login",
            json={"email": user.email, "password": OLD_PASSWORD},
        )
        try:
            assert entered.wait(5)
            assert _confirm(client, relay.token()).status_code == 204
        finally:
            release.set()
        assert login.result(timeout=10).status_code == 401


def test_refresh_racing_confirmation_cannot_leave_a_live_session(
    sessions, recovery, monkeypatch
):
    client, relay, _, _ = recovery
    user = _user(sessions)
    old = client.post(
        f"{AUTH}/login", json={"email": user.email, "password": OLD_PASSWORD}
    ).json()
    _request(client)
    entered, waiting, release = Event(), Event(), Event()
    issue_session = auth_service._issue_session

    def issue_then_wait(db, current_user):
        result = issue_session(db, current_user)
        entered.set()
        assert release.wait(10)
        return result

    def observe_reset_lock(conn, cursor, statement, parameters, context, executemany):
        if "FROM" in statement and ".users" in statement and "FOR UPDATE" in statement:
            waiting.set()

    monkeypatch.setattr(auth_service, "_issue_session", issue_then_wait)
    engine = sessions.kw["bind"]
    with ThreadPoolExecutor(max_workers=2) as workers:
        refresh = workers.submit(
            client.post, f"{AUTH}/refresh", json={"refresh_token": old["refresh_token"]}
        )
        try:
            assert entered.wait(5)
            event.listen(engine, "before_cursor_execute", observe_reset_lock)
            try:
                confirm = workers.submit(_confirm, client, relay.token())
                assert waiting.wait(5)
            finally:
                event.remove(engine, "before_cursor_execute", observe_reset_lock)
        finally:
            release.set()
        rotated = refresh.result(timeout=10)
        assert confirm.result(timeout=10).status_code == 204
    assert rotated.status_code == 200
    assert (
        client.post(
            f"{AUTH}/refresh", json={"refresh_token": rotated.json()["refresh_token"]}
        ).status_code
        == 401
    )
    assert (
        client.get(
            f"{AUTH}/session",
            headers={"Authorization": f"Bearer {rotated.json()['access_token']}"},
        ).status_code
        == 401
    )


def test_confirmation_rolls_back_token_password_and_session_revocation(
    sessions, recovery
):
    client, relay, _, service = recovery
    user = _user(sessions)
    access = client.post(
        f"{AUTH}/login", json={"email": user.email, "password": OLD_PASSWORD}
    ).json()
    _request(client)
    token = relay.token()

    def fail_commit(db):
        if any(
            isinstance(obj, User) and obj.password_session_version for obj in db.dirty
        ):
            db.flush()
            raise SQLAlchemyError("commit failed for test")

    event.listen(sessions, "before_commit", fail_commit)
    try:
        with pytest.raises(SQLAlchemyError):
            service.confirm(token, NEW_PASSWORD)
    finally:
        event.remove(sessions, "before_commit", fail_commit)

    assert _rows(sessions)[0].consumed_at is None
    with sessions() as db:
        current = db.get(User, user.id)
        assert current.password_session_version is None
        assert verify_password(OLD_PASSWORD, current.password_hash)
        assert db.scalar(select(UserSession.revoked_at)) is None
        assert db.scalar(select(func.count()).select_from(UserSession)) == 1
    assert (
        client.get(
            f"{AUTH}/session",
            headers={"Authorization": f"Bearer {access['access_token']}"},
        ).status_code
        == 200
    )
    assert _confirm(client, token).status_code == 204
