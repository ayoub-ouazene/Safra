import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.core.config import get_settings
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, Base, TravelerProfile, User, UserSession
from app.main import app


@pytest.fixture
def client(monkeypatch):
    engine = create_engine("sqlite+pysqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(engine, tables=[User.__table__, TravelerProfile.__table__, AgencyProfile.__table__, UserSession.__table__])
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        with factory() as session:
            yield session

    monkeypatch.setenv("SECRET_KEY", "test-secret-that-is-long-enough-for-unit-tests-123456")
    get_settings.cache_clear()
    app.dependency_overrides[get_db] = override_get_db
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
    get_settings.cache_clear()
    engine.dispose()


@pytest.fixture
def traveler_payload():
    return {"email": "traveler@example.com", "password": "A-strong-test-password-123!", "full_name": "Test Traveler"}


def test_traveler_register_login_refresh_and_logout(client, traveler_payload) -> None:
    registered = client.post("/api/v1/auth/register/traveler", json=traveler_payload)
    assert registered.status_code == 201
    tokens = registered.json()
    assert tokens["account_type"] == "traveler"
    assert tokens["access_token"] and tokens["refresh_token"]

    authenticated = client.get("/api/v1/auth/session", headers={"Authorization": f"Bearer {tokens['access_token']}"})
    assert authenticated.status_code == 200
    assert authenticated.json()["account_type"] == "traveler"

    login_response = client.post("/api/v1/auth/login", json={"email": "TRAVELER@example.com", "password": traveler_payload["password"]})
    assert login_response.status_code == 200
    old_refresh = login_response.json()["refresh_token"]
    rotated = client.post("/api/v1/auth/refresh", json={"refresh_token": old_refresh})
    assert rotated.status_code == 200
    assert rotated.json()["refresh_token"] != old_refresh
    replay = client.post("/api/v1/auth/refresh", json={"refresh_token": old_refresh})
    assert replay.status_code == 401

    logout = client.post("/api/v1/auth/logout", json={"refresh_token": rotated.json()["refresh_token"]})
    assert logout.status_code == 204
    revoked_refresh = client.post("/api/v1/auth/refresh", json={"refresh_token": rotated.json()["refresh_token"]})
    assert revoked_refresh.status_code == 401


def test_agency_registration_defaults_unverified(client) -> None:
    response = client.post("/api/v1/auth/register/agency", json={
        "email": "agency@example.com", "password": "A-strong-test-password-123!",
        "agency_name": "Safra Agency", "contact_phone_e164": "+213555123456",
    })
    assert response.status_code == 201
    session = client.get("/api/v1/auth/session", headers={"Authorization": f"Bearer {response.json()['access_token']}"})
    assert session.json()["account_type"] == "agency_owner"


def test_auth_rejects_invalid_email_duplicate_and_weak_password(client, traveler_payload) -> None:
    invalid = client.post("/api/v1/auth/register/traveler", json={**traveler_payload, "email": "not-an-email"})
    assert invalid.status_code == 422
    assert invalid.json()["error"]["code"] == "REQUEST_VALIDATION_FAILED"

    weak = client.post("/api/v1/auth/register/traveler", json={**traveler_payload, "password": "short"})
    assert weak.status_code == 422

    assert client.post("/api/v1/auth/register/traveler", json=traveler_payload).status_code == 201
    duplicate = client.post("/api/v1/auth/register/traveler", json=traveler_payload)
    assert duplicate.status_code == 409
    assert duplicate.json()["error"]["code"] == "ACCOUNT_ALREADY_EXISTS"


def test_authentication_requires_valid_active_user(client) -> None:
    response = client.get("/api/v1/auth/session")
    assert response.status_code == 401
    assert response.json()["error"]["code"] == "AUTH_REQUIRED"

    invalid = client.get("/api/v1/auth/session", headers={"Authorization": "Bearer invalid"})
    assert invalid.status_code == 401
    assert invalid.json()["error"]["code"] == "INVALID_ACCESS_TOKEN"

