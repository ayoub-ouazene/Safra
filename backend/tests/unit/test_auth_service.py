import pytest
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.core.errors import AppError
from app.db.models import AgencyProfile, Base, TravelerProfile, User, UserSession, User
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
    result = service.register_traveler(
        db_session,
        TravelerRegistration(email="Traveler@Example.com", password="A-strong-test-password-123!", full_name="Traveler"),
    )
    user = db_session.query(User).one()
    assert result["account_type"] == "traveler"
    assert user.email == "traveler@example.com"
    assert user.traveler_profile.full_name == "Traveler"
    assert len(user.sessions) == 1
    assert user.sessions[0].refresh_token_hash != result["refresh_token"]


def test_register_agency_defaults_unverified(db_session) -> None:
    result = service.register_agency(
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
    payload = TravelerRegistration(email="used@example.com", password="A-strong-test-password-123!", full_name="Traveler")
    service.register_traveler(db_session, payload)
    with pytest.raises(AppError) as error:
        service.register_traveler(db_session, payload)
    assert error.value.code == "ACCOUNT_ALREADY_EXISTS"
    assert db_session.query(User).count() == 1

