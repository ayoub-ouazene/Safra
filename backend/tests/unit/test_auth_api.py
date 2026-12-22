import pytest
from conftest import install_registration, register_verified
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.core.config import get_settings
from app.core.dependencies import get_db
from app.db.models import (
    AgencyProfile,
    AuthIdentity,
    Base,
    TravelerProfile,
    User,
    UserSession,
)
from app.main import app
from app.modules.auth import service
from app.modules.auth.google_identity import GoogleIdentity


@pytest.fixture
def client(monkeypatch):
    engine = create_engine("sqlite+pysqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(engine, tables=[User.__table__, TravelerProfile.__table__, AgencyProfile.__table__, UserSession.__table__, AuthIdentity.__table__])
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        with factory() as session:
            yield session

    monkeypatch.setenv("SECRET_KEY", "test-secret-that-is-long-enough-for-unit-tests-123456")
    get_settings.cache_clear()
    app.dependency_overrides[get_db] = override_get_db
    install_registration(app, factory)
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
    get_settings.cache_clear()
    engine.dispose()


@pytest.fixture
def traveler_payload():
    return {
        "email": "traveler@example.com",
        "password": "A-strong-test-password-123!",
        "first_name": "Test",
        "last_name": "Traveler",
        "phone_e164": "0555123456",
        "date_of_birth": "1998-03-12",
        "home_wilaya_code": "16",
    }


def test_traveler_register_login_refresh_and_logout(client, traveler_payload) -> None:
    registered = register_verified(client, "traveler", json=traveler_payload)
    assert registered.status_code == 201
    tokens = registered.json()
    assert tokens["account_type"] == "traveler"
    assert tokens["access_token"] and tokens["refresh_token"]

    authenticated = client.get("/api/v1/auth/session", headers={"Authorization": f"Bearer {tokens['access_token']}"})
    assert authenticated.status_code == 200
    assert authenticated.json()["account_type"] == "traveler"

    profile = client.get("/api/v1/me/traveler-profile", headers={"Authorization": f"Bearer {tokens['access_token']}"})
    assert profile.status_code == 200
    assert profile.json()["full_name"] == "Test Traveler"
    assert "first_name_arabic" not in profile.json()
    assert "first_name_latin" not in profile.json()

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
    response = register_verified(client, "agency", json={
        "email": "agency@example.com", "password": "A-strong-test-password-123!",
        "agency_name": "Safra Agency", "contact_phone_e164": "+213555123456",
    })
    assert response.status_code == 201
    session = client.get("/api/v1/auth/session", headers={"Authorization": f"Bearer {response.json()['access_token']}"})
    assert session.json()["account_type"] == "agency_owner"


def test_google_registration_then_sign_in_uses_existing_safra_session(client, monkeypatch):
    monkeypatch.setattr(service, "verify_google_token", lambda _: GoogleIdentity("firebase-uid", "google@gmail.com"))
    pending = client.post("/api/v1/auth/google", json={"id_token": "verified-token-placeholder"})
    assert pending.status_code == 409
    assert pending.json()["error"]["code"] == "GOOGLE_REGISTRATION_REQUIRED"

    registered = client.post("/api/v1/auth/google/register/traveler", json={
        "id_token": "verified-token-placeholder", "first_name": "Google", "last_name": "Traveler",
        "phone_e164": "0555123456", "date_of_birth": "1998-03-12", "home_wilaya_code": "16",
    })
    assert registered.status_code == 201
    assert registered.json()["account_type"] == "traveler"
    profile = client.get("/api/v1/me/traveler-profile", headers={"Authorization": f"Bearer {registered.json()['access_token']}"})
    assert profile.status_code == 200
    assert profile.json()["full_name"] == "Google Traveler"
    logged_in = client.post("/api/v1/auth/google", json={"id_token": "verified-token-placeholder"})
    assert logged_in.status_code == 200
    session = client.get("/api/v1/auth/session", headers={"Authorization": f"Bearer {logged_in.json()['access_token']}"})
    assert session.status_code == 200
    assert session.json()["google_uid"] == "firebase-uid"


def test_google_agency_registration_session_and_account_isolation(client, monkeypatch):
    identity = GoogleIdentity("owner-uid", "owner@gmail.com")
    monkeypatch.setattr(service, "verify_google_token", lambda _: identity)
    token = {"id_token": "verified-token-placeholder"}
    created = client.post("/api/v1/auth/google/register/agency", json={
        **token, "agency_name": "Atlas", "contact_phone_e164": "0555123456",
    })
    assert created.status_code == 201
    login = client.post("/api/v1/auth/google", json=token)
    assert login.status_code == 200
    assert login.json()["account_type"] == "agency_owner"
    refresh = client.post("/api/v1/auth/refresh", json={"refresh_token": login.json()["refresh_token"]})
    assert refresh.status_code == 200
    headers = {"Authorization": f"Bearer {refresh.json()['access_token']}"}
    assert client.get("/api/v1/auth/session", headers=headers).json()["google_uid"] == identity.uid
    assert client.get("/api/v1/agency/me", headers=headers).json()["agency_name"] == "Atlas"
    assert client.get("/api/v1/me/traveler-profile", headers=headers).status_code == 403
    identity = GoogleIdentity("another-uid", "owner@gmail.com")
    conflict = client.post("/api/v1/auth/google", json=token)
    assert conflict.status_code == 409
    assert conflict.json()["error"]["code"] == "GOOGLE_LINK_CONFLICT"
    logout = client.post("/api/v1/auth/logout", json={"refresh_token": refresh.json()["refresh_token"]})
    assert logout.status_code == 204
    assert client.post("/api/v1/auth/refresh", json={"refresh_token": refresh.json()["refresh_token"]}).status_code == 401


def test_six_character_password_and_local_agency_phone(client, traveler_payload) -> None:
    traveler = register_verified(client, "traveler", json={
        **traveler_payload, "password": "secret",
    })
    assert traveler.status_code == 201, traveler.text
    agency = register_verified(client, "agency", json={
        "email": "local-agency@example.com",
        "password": "secret",
        "agency_name": "Local Agency",
        "contact_phone_e164": "0555123456",
    })
    assert agency.status_code == 201, agency.text


def test_auth_rejects_invalid_email_duplicate_and_weak_password(client, traveler_payload) -> None:
    invalid = client.post("/api/v1/auth/register/traveler", json={**traveler_payload, "email": "not-an-email"})
    assert invalid.status_code == 422
    assert invalid.json()["error"]["code"] == "REQUEST_VALIDATION_FAILED"

    weak = client.post("/api/v1/auth/register/traveler", json={**traveler_payload, "password": "short"})
    assert weak.status_code == 422

    assert register_verified(client, "traveler", json=traveler_payload).status_code == 201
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


@pytest.mark.parametrize(
    "field,bad",
    [
        ("first_name", "  "),
        ("first_name", "123"),
        ("last_name", ""),
        ("email", "user@example"),
        ("phone_e164", "+33123456789"),
        ("date_of_birth", "2999-01-01"),
        ("date_of_birth", "2001-02-29"),
        ("home_wilaya_code", "59"),
    ],
)
def test_traveler_registration_validates_demographics(
    client, traveler_payload, field, bad
):
    assert (
        client.post(
            "/api/v1/auth/register/traveler", json={**traveler_payload, field: bad}
        ).status_code
        == 422
    )
    assert (
        client.post(
            "/api/v1/auth/register/traveler",
            json={k: v for k, v in traveler_payload.items() if k != field},
        ).status_code
        == 422
    )


def test_registered_profile_survives_login_and_patch(client, traveler_payload):
    assert (
        register_verified(client, "traveler", json=traveler_payload).status_code
        == 201
    )

    def login():
        result = client.post(
            "/api/v1/auth/login",
            json={k: traveler_payload[k] for k in ("email", "password")},
        )
        return {"Authorization": "Bearer " + result.json()["access_token"]}

    path = "/api/v1/me/traveler-profile"
    data = client.get(path, headers=login()).json()
    assert (
        data["full_name"],
        data["phone_e164"],
        data["date_of_birth"],
        data["home_wilaya_code"],
    ) == ("Test Traveler", "+213555123456", "1998-03-12", "16")
    patch = {
        "phone_e164": "021123456",
        "date_of_birth": "2020-02-29",
        "home_wilaya_code": "58",
    }
    assert client.patch(path, headers=login(), json=patch).status_code == 200
    assert client.get(path, headers=login()).json() == {
        **data,
        **patch,
        "phone_e164": "+21321123456",
    }
    assert (
        client.patch(
            path, headers=login(), json={"email": "other@example.com"}
        ).status_code
        == 422
    )


def test_agency_registration_populates_editable_profile(client):
    body = {
        "email": "agency@example.org",
        "password": "twelve-characters-long",
        "agency_name": " Safra Tours ",
        "contact_phone_e164": "+213555123456",
        "city": "Oran",
        "wilaya_code": "31",
        "description": "Local expeditions",
        "address_text": "Station road",
        "website_url": "https://example.org",
    }
    for key, value in [
        ("wilaya_code", "00"),
        ("contact_phone_e164", "12345678"),
        ("agency_name", "  "),
    ]:
        assert (
            client.post(
                "/api/v1/auth/register/agency", json={**body, key: value}
            ).status_code
            == 422
        )
    created = register_verified(client, "agency", json=body)
    assert created.status_code == 201
    headers = {"Authorization": f"Bearer {created.json()['access_token']}"}
    profile = client.get("/api/v1/agency/me", headers=headers).json()
    assert profile["agency_name"] == "Safra Tours"
    assert profile["contact_email"] == body["email"]
    for key in [
        "city",
        "wilaya_code",
        "description",
        "address_text",
        "website_url",
        "contact_phone_e164",
    ]:
        assert profile[key] == body[key]
    assert (
        client.patch(
            "/api/v1/agency/me", headers=headers, json={"city": "Algiers"}
        ).json()["city"]
        == "Algiers"
    )
