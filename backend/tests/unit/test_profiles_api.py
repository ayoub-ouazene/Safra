from uuid import UUID, uuid4

import pytest
from app.core.config import get_settings
from conftest import install_registration, register_verified
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, Base, TravelerProfile, User, UserSession
from app.db.models_files import FileAsset
from app.db.models_agency_verification import AgencyVerificationSubmission, AgencyVerificationDocument
from app.main import app
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool


@pytest.fixture
def client(monkeypatch):
    engine = create_engine("sqlite+pysqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    Base.metadata.create_all(engine, tables=[User.__table__, FileAsset.__table__, TravelerProfile.__table__, AgencyProfile.__table__, UserSession.__table__, AgencyVerificationSubmission.__table__, AgencyVerificationDocument.__table__])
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


def test_agency_verification_submission_requires_owned_private_document(client) -> None:
    agency = register_verified(client, "agency", json={
        "email": "agency@example.com", "password": "A-strong-test-password-123!",
        "agency_name": "Agency", "contact_phone_e164": "+213555123456",
        "owner_first_name_latin": "Sample", "owner_last_name_latin": "Owner",
        "owner_first_name_arabic": "مثال", "owner_last_name_arabic": "مالك",
        "owner_date_of_birth": "1995-03-12",
    }).json()
    headers = {"Authorization": f"Bearer {agency['access_token']}"}
    profile = client.get("/api/v1/agency/me", headers=headers).json()
    assert profile["owner_first_name_arabic"] == "مثال"
    assert profile["verification_status"] == "unverified"

    missing = client.post("/api/v1/agency/me/verification", headers=headers, json={
        "documents": [{"file_asset_id": str(uuid4()), "kind": "business_registration"}],
    })
    assert missing.status_code == 422

    asset_id, public_id = uuid4(), uuid4()
    user_id = UUID(client.get("/api/v1/me", headers=headers).json()["user_id"])
    session_generator = app.dependency_overrides[get_db]()
    db = next(session_generator)
    try:
        db.add(FileAsset(
            id=asset_id, uploaded_by_user_id=user_id,
            storage_provider="cloudinary", bucket_name="test", object_key=str(asset_id),
            original_filename="business.pdf", mime_type="application/pdf", size_bytes=123,
            purpose="agency_verification", visibility="private", asset_status="active",
        ))
        db.add(FileAsset(
            id=public_id, uploaded_by_user_id=user_id,
            storage_provider="cloudinary", bucket_name="test", object_key=str(public_id),
            original_filename="public.pdf", mime_type="application/pdf", size_bytes=123,
            purpose="agency_verification", visibility="public", asset_status="active",
        ))
        db.commit()
    finally:
        session_generator.close()

    assert client.post("/api/v1/agency/me/verification", headers=headers, json={
        "documents": [{"file_asset_id": str(public_id), "kind": "other"}],
    }).status_code == 422

    submitted = client.post("/api/v1/agency/me/verification", headers=headers, json={
        "documents": [{"file_asset_id": str(asset_id), "kind": "business_registration"}],
    })
    assert submitted.status_code == 200
    assert submitted.json()["status"] == "under_review"
    assert client.get("/api/v1/agency/me", headers=headers).json()["verification_status"] == "under_review"
    assert client.post("/api/v1/agency/me/verification", headers=headers, json={
        "documents": [{"file_asset_id": str(asset_id), "kind": "business_registration"}],
    }).status_code == 409
    dismissed = client.patch("/api/v1/agency/me/verification/reminder", headers=headers, json={"dismissed": True})
    assert dismissed.status_code == 200
    assert dismissed.json()["reminders_dismissed"] is True


def register_traveler(client) -> dict[str, str]:
    response = register_verified(
        client, "traveler",
        json={
            "email": "traveler@example.com",
            "password": "A-strong-test-password-123!",
            "first_name": "Test",
            "last_name": "Traveler",
            "phone_e164": f"+2135{uuid4().int % 100000000:08d}",
            "date_of_birth": "1998-03-12",
            "home_wilaya_code": "16",
        },
    )
    assert response.status_code == 201
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def test_me_and_traveler_profile_read_update_and_ownership(client) -> None:
    headers = register_traveler(client)
    me = client.get("/api/v1/me", headers=headers)
    assert me.status_code == 200
    assert me.json()["account_type"] == "traveler"

    profile = client.get("/api/v1/me/traveler-profile", headers=headers)
    assert profile.status_code == 200
    assert profile.json()["full_name"] == "Test Traveler"

    updated = client.patch("/api/v1/me/traveler-profile", headers=headers, json={
        "full_name": "Updated Traveler", "home_wilaya_code": "16", "home_city": "Algiers",
    })
    assert updated.status_code == 200
    assert updated.json()["full_name"] == "Updated Traveler"
    assert updated.json()["home_wilaya_code"] == "16"

    assert client.get("/api/v1/me/traveler-profile").status_code == 401


def test_profile_rejects_wrong_role_invalid_wilaya_and_empty_patch(client) -> None:
    agency = register_verified(client, "agency", json={
        "email": "agency@example.com", "password": "A-strong-test-password-123!",
        "agency_name": "Agency", "contact_phone_e164": "+213555123456",
    }).json()
    agency_headers = {"Authorization": f"Bearer {agency['access_token']}"}
    forbidden = client.get("/api/v1/me/traveler-profile", headers=agency_headers)
    assert forbidden.status_code == 403

    traveler_headers = register_traveler(client)
    invalid_code = client.patch("/api/v1/me/traveler-profile", headers=traveler_headers, json={"home_wilaya_code": "XYZ"})
    assert invalid_code.status_code == 422
    empty_patch = client.patch("/api/v1/me/traveler-profile", headers=traveler_headers, json={})
    assert empty_patch.status_code == 422


def test_agency_profile_owner_can_read_but_traveler_cannot(client) -> None:
    agency = register_verified(client, "agency", json={
        "email": "agency@example.com", "password": "A-strong-test-password-123!",
        "agency_name": "Agency", "contact_phone_e164": "+213555123456",
    }).json()
    agency_headers = {"Authorization": f"Bearer {agency['access_token']}"}
    profile = client.get("/api/v1/agency/me", headers=agency_headers)
    assert profile.status_code == 200
    assert profile.json()["verification_status"] == "unverified"

    traveler_headers = register_traveler(client)
    assert client.get("/api/v1/agency/me", headers=traveler_headers).status_code == 403


def test_profile_images_are_optional_and_must_belong_to_the_right_account(client) -> None:
    from uuid import UUID

    traveler_headers = register_traveler(client)
    agency = register_verified(client, "agency", json={
        "email": "agency@example.com", "password": "A-strong-test-password-123!",
        "agency_name": "Agency", "contact_phone_e164": "+213555123456",
    }).json()
    agency_headers = {"Authorization": f"Bearer {agency['access_token']}"}
    traveler_id = UUID(client.get("/api/v1/me", headers=traveler_headers).json()["user_id"])
    agency_id = UUID(client.get("/api/v1/me", headers=agency_headers).json()["user_id"])
    traveler_photo_id, agency_photo_id = uuid4(), uuid4()
    session_generator = app.dependency_overrides[get_db]()
    db = next(session_generator)
    try:
        for asset_id, owner_id, purpose in [
            (traveler_photo_id, traveler_id, "traveler_avatar"),
            (agency_photo_id, agency_id, "agency_logo"),
        ]:
            db.add(FileAsset(
                id=asset_id, uploaded_by_user_id=owner_id,
                storage_provider="cloudinary", bucket_name="test", object_key=str(asset_id),
                original_filename="profile.jpg", mime_type="image/jpeg", size_bytes=123,
                purpose=purpose, visibility="private", asset_status="active",
            ))
        db.commit()
    finally:
        session_generator.close()

    assert client.get("/api/v1/me/traveler-profile", headers=traveler_headers).json()["avatar_asset_id"] is None
    assert client.get("/api/v1/agency/me", headers=agency_headers).json()["logo_asset_id"] is None
    assert client.patch("/api/v1/me/traveler-profile", headers=traveler_headers,
                        json={"avatar_asset_id": str(agency_photo_id)}).status_code == 422
    assert client.patch("/api/v1/agency/me", headers=agency_headers,
                        json={"logo_asset_id": str(traveler_photo_id)}).status_code == 422
    assert client.patch("/api/v1/me/traveler-profile", headers=traveler_headers,
                        json={"avatar_asset_id": str(traveler_photo_id)}).json()["avatar_asset_id"] == str(traveler_photo_id)
    assert client.patch("/api/v1/agency/me", headers=agency_headers,
                        json={"logo_asset_id": str(agency_photo_id)}).json()["logo_asset_id"] == str(agency_photo_id)
    assert client.patch("/api/v1/me/traveler-profile", headers=traveler_headers,
                        json={"avatar_asset_id": None}).json()["avatar_asset_id"] is None
    assert client.patch("/api/v1/agency/me", headers=agency_headers,
                        json={"logo_asset_id": None}).json()["logo_asset_id"] is None


def test_birth_date_migration_preserves_existing_rows():
    import runpy
    from pathlib import Path

    from alembic.migration import MigrationContext
    from alembic.operations import Operations
    from sqlalchemy import inspect, text

    revision = runpy.run_path(
        str(
            Path(__file__).resolve().parents[2]
            / "alembic/versions/20261201_0005_traveler_birth_date.py"
        )
    )
    engine = create_engine("sqlite+pysqlite://")
    with engine.begin() as connection:
        connection.execute(
            text("CREATE TABLE traveler_profiles (full_name VARCHAR(160) NOT NULL)")
        )
        connection.execute(
            text("INSERT INTO traveler_profiles VALUES ('Legacy Traveler')")
        )
        with Operations.context(MigrationContext.configure(connection)):
            revision["upgrade"]()
        assert connection.execute(
            text("SELECT full_name, date_of_birth FROM traveler_profiles")
        ).one() == ("Legacy Traveler", None)
        assert inspect(connection).get_columns("traveler_profiles")[-1]["nullable"]
    engine.dispose()
