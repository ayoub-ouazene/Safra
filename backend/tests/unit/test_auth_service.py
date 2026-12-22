from datetime import UTC, datetime

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.core.errors import AppError
from app.core.security import decode_access_token, hash_password
from app.db.models import (
    AgencyProfile,
    AuthIdentity,
    Base,
    TravelerProfile,
    User,
    UserSession,
)
from app.db.models_files import FileAsset
from app.main import app  # Load the complete model registry for isolated test runs.
from app.modules.auth import service
from app.modules.auth.google_identity import GoogleIdentity
from app.modules.auth.schemas import (
    AgencyRegistration,
    GoogleTravelerRegistration,
    TravelerRegistration,
)


@pytest.fixture
def db_session():
    engine = create_engine(
        "sqlite+pysqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    Base.metadata.create_all(
        engine,
        tables=[
            User.__table__,
            FileAsset.__table__,
            TravelerProfile.__table__,
            AgencyProfile.__table__,
            UserSession.__table__,
            AuthIdentity.__table__,
        ],
    )
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)
    with factory() as session:
        yield session
    engine.dispose()


def test_register_traveler_creates_account_profile_and_session(db_session) -> None:
    result = create_verified_account(
        db_session,
        TravelerRegistration(
            email="Traveler@Example.com",
            password="A-strong-test-password-123!",
            first_name=" Test ",
            last_name="Traveler",
            phone_e164="0555123456",
            date_of_birth="1998-03-12",
            home_wilaya_code="16",
        ),
    )
    user = db_session.query(User).one()
    assert result["account_type"] == "traveler"
    assert user.email == "traveler@example.com"
    assert user.traveler_profile.full_name == "Test Traveler"
    assert len(user.sessions) == 1
    assert user.sessions[0].refresh_token_hash != result["refresh_token"]


def test_traveler_name_keeps_the_script_entered_by_user(db_session) -> None:
    create_verified_account(
        db_session,
        TravelerRegistration(
            email="arabic-name@example.com",
            password="test-password-123",
            first_name="ليلى",
            last_name="بن عمر",
            phone_e164="0555123456",
            date_of_birth="1998-03-12",
            home_wilaya_code="16",
        ),
    )
    assert db_session.query(TravelerProfile).one().full_name == "ليلى بن عمر"


def test_register_agency_defaults_unverified(db_session) -> None:
    result = create_verified_account(
        db_session,
        AgencyRegistration(
            email="owner@gmail.com",
            password="A-strong-test-password-123!",
            agency_name="Agency",
            contact_phone_e164="+213555123456",
        ),
    )
    user = db_session.query(User).one()
    assert result["account_type"] == "agency_owner"
    assert user.agency_profile.verification_status == "unverified"


def test_duplicate_email_is_rejected_before_writing(db_session) -> None:
    payload = TravelerRegistration(
        email="used@example.com",
        password="A-strong-test-password-123!",
        first_name=" Test ",
        last_name="Traveler",
        phone_e164="0555123456",
        date_of_birth="1998-03-12",
        home_wilaya_code="16",
    )
    create_verified_account(db_session, payload)
    with pytest.raises(AppError) as error:
        create_verified_account(db_session, payload)
    assert error.value.code == "ACCOUNT_ALREADY_EXISTS"
    assert db_session.query(User).count() == 1


def create_verified_account(db, payload):
    result = service.create_verified_email_account(
        db,
        email=payload.email,
        password_hash=hash_password(payload.password),
        details=payload,
        verified_at=datetime.now(UTC),
    )
    db.commit()
    return result


def test_legacy_traveler_can_login_and_complete_missing_fields(db_session):
    from app.modules.profiles.schemas import TravelerProfileUpdate
    from app.modules.profiles.service import update_traveler_profile

    password = "A-strong-test-password-123!"
    user = User(
        account_type="traveler",
        email="legacy@example.com",
        password_hash=hash_password(password),
    )
    user.traveler_profile = TravelerProfile(full_name="Old Display Name")
    db_session.add(user)
    db_session.commit()
    assert service.login(db_session, user.email, password)["account_type"] == "traveler"
    assert user.email_verified_at is None
    profile = update_traveler_profile(
        db_session,
        user,
        TravelerProfileUpdate(
            phone_e164="0555123456", date_of_birth="1999-03-12", home_wilaya_code="01"
        ),
    )
    assert (
        profile.full_name == "Old Display Name"
        and profile.phone_e164 == "+213555123456"
    )


def test_google_registration_uses_verified_email_and_has_no_password(
    db_session, monkeypatch
):
    monkeypatch.setattr(
        service,
        "verify_google_token",
        lambda _: GoogleIdentity("firebase-uid", "google@gmail.com"),
    )
    result = service.google_register_traveler(
        db_session,
        GoogleTravelerRegistration(
            id_token="verified-token-placeholder",
            first_name="Google",
            last_name="Traveler",
            phone_e164="0555123456",
            date_of_birth="1998-03-12",
            home_wilaya_code="16",
        ),
    )
    user = db_session.query(User).one()
    assert result["account_type"] == "traveler"
    assert user.email == "google@gmail.com" and user.password_hash is None
    assert user.email_verified_at is not None
    assert db_session.query(AuthIdentity).one().subject == "firebase-uid"
    assert (
        service.google_login(db_session, "verified-token-placeholder")["account_type"]
        == "traveler"
    )
    with pytest.raises(AppError) as error:
        service.login(db_session, "google@gmail.com", "anything")
    assert error.value.code == "INVALID_CREDENTIALS"


def test_existing_password_account_requires_password_before_google_link(
    db_session, monkeypatch
):
    create_verified_account(
        db_session,
        TravelerRegistration(
            email="used@example.com",
            password="password123",
            first_name="Test",
            last_name="Traveler",
            phone_e164="0555123456",
            date_of_birth="1998-03-12",
            home_wilaya_code="16",
        ),
    )
    monkeypatch.setattr(
        service,
        "verify_google_token",
        lambda _: GoogleIdentity("firebase-uid", "used@example.com"),
    )
    with pytest.raises(AppError) as error:
        service.google_login(db_session, "verified-token-placeholder")
    assert error.value.code == "GOOGLE_LINK_REQUIRED"
    with pytest.raises(AppError) as error:
        service.login(
            db_session, "used@example.com", "wrong", "verified-token-placeholder"
        )
    assert error.value.code == "INVALID_CREDENTIALS"
    assert db_session.query(AuthIdentity).count() == 0
    service.login(
        db_session, "used@example.com", "password123", "verified-token-placeholder"
    )
    assert db_session.query(AuthIdentity).count() == 1
    assert (
        service.google_login(db_session, "verified-token-placeholder")["account_type"]
        == "traveler"
    )


def test_google_login_without_existing_safra_account_requests_registration(
    db_session, monkeypatch
):
    monkeypatch.setattr(
        service,
        "verify_google_token",
        lambda _: GoogleIdentity("new-firebase-uid", "new@gmail.com"),
    )
    with pytest.raises(AppError) as error:
        service.google_login(db_session, "verified-token-placeholder")
    assert error.value.code == "GOOGLE_REGISTRATION_REQUIRED"


def test_google_account_without_password_does_not_request_password_link(
    db_session, monkeypatch
):
    db_session.add(
        User(account_type="traveler", email="existing@example.com", password_hash=None)
    )
    db_session.commit()
    monkeypatch.setattr(
        service,
        "verify_google_token",
        lambda _: GoogleIdentity("different-firebase-uid", "existing@example.com"),
    )
    with pytest.raises(AppError) as error:
        service.google_login(db_session, "verified-token-placeholder")
    assert error.value.code == "GOOGLE_LINK_UNAVAILABLE"


@pytest.mark.parametrize("occupied", [False, True])
def test_changed_google_email_can_open_only_the_linked_account(
    db_session, monkeypatch, occupied
):
    identity = GoogleIdentity("established-uid", "original@gmail.com")
    monkeypatch.setattr(service, "verify_google_token", lambda _: identity)
    payload = GoogleTravelerRegistration(
        id_token="verified-token-placeholder",
        first_name="Google",
        last_name="Traveler",
        phone_e164="0555123456",
        date_of_birth="1998-03-12",
        home_wilaya_code="16",
    )
    service.google_register_traveler(db_session, payload)
    link = db_session.query(AuthIdentity).one()
    original = db_session.get(User, link.user_id)
    timestamp = original.email_verified_at
    if occupied:
        db_session.add(User(account_type="traveler", email="changed@example.com"))
        db_session.commit()
    identity = GoogleIdentity("established-uid", "changed@example.com")
    result = service.google_login(db_session, payload.id_token)
    assert decode_access_token(result["access_token"])["sub"] == str(original.id)
    assert original.email == "original@gmail.com"
    assert original.email_verified_at == timestamp
    assert db_session.query(AuthIdentity).one().user_id == original.id
    assert db_session.query(User).count() == (2 if occupied else 1)


def test_non_authoritative_google_email_requires_mailbox_proof(db_session, monkeypatch):
    identity = GoogleIdentity("external-uid", "external@example.com")
    monkeypatch.setattr(service, "verify_google_token", lambda _: identity)
    payload = GoogleTravelerRegistration(
        id_token="verified-token-placeholder",
        first_name="Google",
        last_name="Traveler",
        phone_e164="0555123456",
        date_of_birth="1998-03-12",
        home_wilaya_code="16",
    )
    for exchange in [
        lambda: service.google_login(db_session, payload.id_token),
        lambda: service.google_register_traveler(db_session, payload),
    ]:
        with pytest.raises(AppError) as error:
            exchange()
        assert error.value.code == "GOOGLE_MAILBOX_VERIFICATION_REQUIRED"
    assert db_session.query(User).count() == 0

    password = "legacy-password"
    user = User(
        account_type="traveler",
        email=identity.email,
        password_hash=hash_password(password),
    )
    db_session.add(user)
    db_session.commit()
    assert service.login(db_session, user.email, password)["account_type"] == "traveler"
    with pytest.raises(AppError) as error:
        service.login(db_session, user.email, password, payload.id_token)
    assert error.value.code == "GOOGLE_MAILBOX_VERIFICATION_REQUIRED"
    assert user.email_verified_at is None
    assert db_session.query(AuthIdentity).count() == 0
