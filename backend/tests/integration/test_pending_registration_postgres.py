import os
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier, Event
from uuid import UUID, uuid4

import pytest
from app.core.config import get_settings
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, AuthIdentity, User, UserSession
from app.db.models_email_otp import EmailOtpChallenge
from app.db.models_registration import PendingRegistration
from app.main import app
from app.modules.auth import service as accounts
from app.modules.auth.google_identity import GoogleIdentity
from conftest import install_registration
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, func, select
from sqlalchemy.engine import make_url
from sqlalchemy.orm import sessionmaker


@pytest.fixture
def postgres_registration(monkeypatch):
    database_url = os.getenv("SAFRA_OTP_TEST_POSTGRES_URL")
    if not database_url:
        pytest.skip("Use a migrated, disposable local PostgreSQL database")
    url = make_url(database_url)
    if (
        url.drivername != "postgresql+psycopg"
        or url.host not in {"localhost", "127.0.0.1", "::1"}
        or not (url.database or "").startswith("safra_otp_test_")
        or url.query
    ):
        pytest.fail(
            "Use a loopback PostgreSQL URL and a database named safra_otp_test_*"
        )
    engine = create_engine(
        url, connect_args={"connect_timeout": 5}, hide_parameters=True
    )
    sessions = sessionmaker(engine, autoflush=False)
    monkeypatch.setenv(
        "SECRET_KEY", "integration-test-jwt-key-for-phase3-registrations"
    )
    get_settings.cache_clear()

    def test_db():
        with sessions() as db:
            yield db

    app.dependency_overrides[get_db] = test_db
    mailbox = install_registration(app, sessions)
    try:
        with TestClient(app) as client:
            yield client, sessions, mailbox
    finally:
        app.dependency_overrides.clear()
        get_settings.cache_clear()
        engine.dispose()


def _start(client, mailbox, email):
    result = client.post(
        "/api/v1/auth/register/agency",
        json={
            "email": email,
            "password": "a-local-test-password",
            "agency_name": "PostgreSQL Registration",
            "contact_phone_e164": "+213555123456",
        },
    )
    assert result.status_code == 202
    pending = result.json()
    return pending, mailbox.code(email)


def _verify(client, pending, code):
    return client.post(
        f"/api/v1/auth/registrations/{pending['registration_id']}/verify",
        headers={"Authorization": f"Bearer {pending['continuation_token']}"},
        json={"challenge_id": pending["challenge"]["challenge_id"], "code": code},
    )


def test_postgres_concurrent_verification_issues_one_session(postgres_registration):
    client, sessions, mailbox = postgres_registration
    email = f"same-challenge-{uuid4().hex}@example.com"
    pending, code = _start(client, mailbox, email)
    barrier = Barrier(2, timeout=10)

    def verify():
        barrier.wait()
        return _verify(client, pending, code)

    with ThreadPoolExecutor(max_workers=2) as executor:
        futures = [executor.submit(verify) for _ in range(2)]
        responses = [future.result(timeout=20) for future in futures]
    assert sorted(response.status_code for response in responses) == [201, 409]
    rejected = next(
        response.json() for response in responses if response.status_code == 409
    )
    assert rejected["error"]["code"] == "REGISTRATION_COMPLETED"
    assert "access_token" not in rejected and "refresh_token" not in rejected
    with sessions() as db:
        user = db.scalar(select(User).where(User.email == email))
        assert user.email_verified_at is not None
        assert (
            db.scalar(
                select(func.count())
                .select_from(AgencyProfile)
                .where(AgencyProfile.owner_user_id == user.id)
            )
            == 1
        )
        assert (
            db.scalar(
                select(func.count())
                .select_from(UserSession)
                .where(UserSession.user_id == user.id)
            )
            == 1
        )


def test_postgres_competing_pending_registrations_create_one_account(
    postgres_registration,
):
    client, sessions, mailbox = postgres_registration
    email = f"same-email-{uuid4().hex}@example.com"
    first, first_code = _start(client, mailbox, email)
    second, second_code = _start(client, mailbox, email)
    barrier = Barrier(2, timeout=10)

    def verify(pending, code):
        barrier.wait()
        return _verify(client, pending, code)

    with ThreadPoolExecutor(max_workers=2) as executor:
        futures = [
            executor.submit(verify, first, first_code),
            executor.submit(verify, second, second_code),
        ]
        responses = [future.result(timeout=20) for future in futures]
    assert sorted(response.status_code for response in responses) == [201, 409]
    winning_index = next(
        index for index, response in enumerate(responses) if response.status_code == 201
    )
    loser = second if winning_index == 0 else first
    assert (
        responses[1 - winning_index].json()["error"]["code"] == "ACCOUNT_ALREADY_EXISTS"
    )
    with sessions() as db:
        assert (
            db.scalar(select(func.count()).select_from(User).where(User.email == email))
            == 1
        )
        challenge = db.get(EmailOtpChallenge, UUID(loser["challenge"]["challenge_id"]))
        assert challenge.consumed_at is None


def test_postgres_email_uniqueness_race_rolls_back_otp(
    postgres_registration, monkeypatch
):
    client, sessions, mailbox = postgres_registration
    email = f"competing-account-{uuid4().hex}@example.com"
    pending, code = _start(client, mailbox, email)
    checked = Event()
    insert_finished = Event()
    check_conflict = accounts.check_registration_conflict

    def pause_after_conflict_check(db, address, phone):
        check_conflict(db, address, phone)
        checked.set()
        assert insert_finished.wait(timeout=10)

    monkeypatch.setattr(
        accounts, "check_registration_conflict", pause_after_conflict_check
    )
    with ThreadPoolExecutor(max_workers=1) as executor:
        verification = executor.submit(_verify, client, pending, code)
        try:
            assert checked.wait(timeout=10)
            with sessions.begin() as db:
                db.add(
                    User(
                        email=email.upper(),
                        account_type="traveler",
                        password_hash="test-competitor",
                    )
                )
        finally:
            insert_finished.set()
        result = verification.result(timeout=20)
    assert result.status_code == 409
    assert result.json()["error"]["code"] == "ACCOUNT_ALREADY_EXISTS"
    with sessions() as db:
        assert (
            db.get(
                EmailOtpChallenge, UUID(pending["challenge"]["challenge_id"])
            ).consumed_at
            is None
        )
        assert (
            db.get(PendingRegistration, UUID(pending["registration_id"])).completed_at
            is None
        )
        competitor = db.scalar(select(User).where(User.email == email.upper()))
        assert (
            db.scalar(
                select(func.count())
                .select_from(UserSession)
                .where(UserSession.user_id == competitor.id)
            )
            == 0
        )


@pytest.mark.parametrize("winner", ["google", "otp"])
def test_concurrent_google_and_otp_signup_share_email_uniqueness(
    postgres_registration, monkeypatch, winner
):
    client, sessions, mailbox = postgres_registration
    email = f"mixed-{uuid4().hex}@gmail.com"
    pending, code = _start(client, mailbox, email.upper())
    monkeypatch.setattr(
        accounts, "verify_google_token", lambda _: GoogleIdentity(email, email)
    )
    check_conflict = accounts.check_registration_conflict
    loser_checked = Event()
    winner_finished = Event()

    def pause_loser(db, address, phone):
        check_conflict(db, address, phone)
        method = "google" if phone else "otp"
        if method != winner:
            loser_checked.set()
            assert winner_finished.wait(timeout=15)

    monkeypatch.setattr(accounts, "check_registration_conflict", pause_loser)

    def google():
        return client.post(
            "/api/v1/auth/google/register/traveler",
            json={
                "id_token": "local-mocked-firebase-token",
                "first_name": "Google",
                "last_name": "Traveler",
                "phone_e164": f"+21355{uuid4().int % 10000000:07d}",
                "date_of_birth": "1998-03-12",
                "home_wilaya_code": "16",
            },
        )

    flows = {"google": google, "otp": lambda: _verify(client, pending, code)}
    with ThreadPoolExecutor(max_workers=1) as executor:
        losing_request = executor.submit(
            flows["otp" if winner == "google" else "google"]
        )
        try:
            assert loser_checked.wait(timeout=15)
            successful = flows[winner]()
        finally:
            winner_finished.set()
        rejected = losing_request.result(timeout=15)
    assert successful.status_code == 201
    assert rejected.status_code == 409
    assert rejected.json()["error"]["code"] == "ACCOUNT_ALREADY_EXISTS"
    with sessions() as db:
        user = db.scalars(select(User).where(func.lower(User.email) == email)).one()
        assert user.email == email and user.email_verified_at is not None
        assert len(user.sessions) == 1
        identity = db.scalar(
            select(AuthIdentity).where(AuthIdentity.user_id == user.id)
        )
        challenge = db.get(
            EmailOtpChallenge, UUID(pending["challenge"]["challenge_id"])
        )
        assert (identity is not None) == (winner == "google")
        assert (challenge.consumed_at is not None) == (winner == "otp")
