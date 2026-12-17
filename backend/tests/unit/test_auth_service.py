from datetime import UTC, datetime

import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.core.errors import AppError
from app.core.security import hash_password
from app.db.models import AgencyProfile, Base, TravelerProfile, User, UserSession
from app.modules.auth import service
from app.modules.auth.schemas import AgencyRegistration, TravelerRegistration


@pytest.fixture
def db_session():
    engine = create_engine("sqlite+pysqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(engine, tables=[User.__table__, TravelerProfile.__table__, AgencyProfile.__table__, UserSession.__table__])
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


def test_register_agency_defaults_unverified(db_session) -> None:
    result = create_verified_account(
        db_session,
        AgencyRegistration(
            email="owner@example.com", password="A-strong-test-password-123!", agency_name="Agency",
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
        db, email=payload.email, password_hash=hash_password(payload.password),
        details=payload, verified_at=datetime.now(UTC),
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
