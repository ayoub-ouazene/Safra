from datetime import datetime, timedelta, timezone
import time
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from sqlalchemy.types import Text, TypeDecorator

from app.core.config import get_settings
from conftest import install_registration, register_verified
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, Base, TravelerProfile, User, UserSession
from app.db.models_files import FileAsset
from app.db.models_trips import Trip, TripMedia
from app.main import app


class StringList(TypeDecorator):
    impl = Text
    cache_ok = True

    def process_bind_param(self, value, dialect):
        return ",".join(value or [])

    def process_result_value(self, value, dialect):
        return value.split(",") if value else []


@pytest.fixture
def client(monkeypatch):
    engine = create_engine("sqlite+pysqlite://", connect_args={"check_same_thread": False}, poolclass=StaticPool)
    original_types = [(column, column.type, column.server_default) for column in (Trip.__table__.c.included_services, Trip.__table__.c.excluded_services)]
    for column, _, _ in original_types:
        column.type = StringList()
        column.server_default = None
    for table in (FileAsset.__table__, TripMedia.__table__):
        table.c.id.server_default = None
        table.c.id.default = None
    Base.metadata.create_all(engine, tables=[
        User.__table__, TravelerProfile.__table__, AgencyProfile.__table__, UserSession.__table__,
        FileAsset.__table__, Trip.__table__, TripMedia.__table__,
    ])
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        with factory() as session:
            yield session

    monkeypatch.setenv("SECRET_KEY", "test-secret-that-is-long-enough-for-unit-tests-123456")
    monkeypatch.setenv("CLOUDINARY_CLOUD_NAME", "safra-test")
    monkeypatch.setenv("CLOUDINARY_API_KEY", "test-api-key")
    monkeypatch.setenv("CLOUDINARY_API_SECRET", "test-api-secret")
    monkeypatch.setenv("CLOUDINARY_UPLOAD_FOLDER", "safra")
    get_settings.cache_clear()
    app.dependency_overrides[get_db] = override_get_db
    install_registration(app, factory)
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
    get_settings.cache_clear()
    for column, column_type, server_default in original_types:
        column.type = column_type
        column.server_default = server_default
    engine.dispose()


def register(client, account_type: str) -> dict[str, str]:
    path = "agency" if account_type == "agency_owner" else "traveler"
    payload = {
        "email": f"{account_type}-{uuid4().hex[:8]}@example.com",
        "password": "A-strong-test-password-123!",
    }
    if account_type == "agency_owner":
        payload.update({"agency_name": "File Agency", "contact_phone_e164": "+213555123456"})
    else:
        payload.update(
            {
                "first_name": "File",
                "last_name": "Traveler",
                "date_of_birth": "1996-04-16",
                "home_wilaya_code": "16",
                "phone_e164": f"+2135{uuid4().int % 100000000:08d}",
            }
        )
    response = register_verified(client, path, json=payload)
    assert response.status_code == 201, response.text
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def create_trip(client, headers) -> str:
    starts = datetime.now(timezone.utc) + timedelta(days=30)
    response = client.post("/api/v1/agency/trips", headers=headers, json={
        "title": "File test trip", "description": "Description", "category_code": "sahara",
        "departure_wilaya_code": "16", "departure_city": "Algiers", "departure_location": "Station",
        "destination_wilaya_code": "01", "destination_city": "Adrar", "destination_location": "Town",
        "starts_at": starts.isoformat(), "ends_at": (starts + timedelta(days=1)).isoformat(),
        "duration_days": 2, "price_per_person_dzd": "1000", "capacity": 5,
    })
    assert response.status_code == 201, response.text
    return response.json()["id"]


def test_agency_completes_public_trip_image_without_storing_bytes(client):
    headers = register(client, "agency_owner")
    trip_id = create_trip(client, headers)
    key = str(uuid4())
    authorized = client.post("/api/v1/files/presign-upload", headers=headers, json={
        "original_filename": "cover.jpg", "mime_type": "image/jpeg", "size_bytes": 2048,
        "purpose": "trip_image", "trip_id": trip_id, "idempotency_key": key,
    })
    assert authorized.status_code == 200, authorized.text
    authorization = authorized.json()
    assert "test-api-secret" not in authorized.text
    assert authorization["delivery_type"] == "upload"

    completed = client.post("/api/v1/files/complete-upload", headers=headers, json={
        "public_id": authorization["public_id"], "resource_type": "image",
        "original_filename": "cover.jpg", "mime_type": "image/jpeg", "size_bytes": 2048,
        "purpose": "trip_image", "signature": authorization["signature"],
        "upload_timestamp": authorization["timestamp"], "trip_id": trip_id, "idempotency_key": key,
    })
    assert completed.status_code == 200, completed.text
    assert completed.json()["visibility"] == "public"
    replay = client.post("/api/v1/files/complete-upload", headers=headers, json={
        "public_id": authorization["public_id"], "resource_type": "image",
        "original_filename": "cover.jpg", "mime_type": "image/jpeg", "size_bytes": 2048,
        "purpose": "trip_image", "signature": authorization["signature"],
        "upload_timestamp": authorization["timestamp"], "trip_id": trip_id, "idempotency_key": key,
    })
    assert replay.status_code == 200
    assert replay.json()["file_id"] == completed.json()["file_id"]

    access = client.get(f"/api/v1/files/{completed.json()['file_id']}/access", headers=headers)
    assert access.status_code == 200, access.text
    assert access.json()["expires_at"] is None


def test_private_avatar_access_is_limited_to_owner(client):
    traveler = register(client, "traveler")
    other = register(client, "traveler")
    key = str(uuid4())
    authorized = client.post("/api/v1/files/presign-upload", headers=traveler, json={
        "original_filename": "avatar.png", "mime_type": "image/png", "size_bytes": 1024,
        "purpose": "traveler_avatar", "idempotency_key": key,
    })
    assert authorized.status_code == 200, authorized.text
    authorization = authorized.json()
    assert authorization["delivery_type"] == "authenticated"
    completed = client.post("/api/v1/files/complete-upload", headers=traveler, json={
        "public_id": authorization["public_id"], "resource_type": "image",
        "original_filename": "avatar.png", "mime_type": "image/png", "size_bytes": 1024,
        "purpose": "traveler_avatar", "signature": authorization["signature"],
        "upload_timestamp": authorization["timestamp"], "idempotency_key": key,
    })
    assert completed.status_code == 200, completed.text
    denied = client.get(f"/api/v1/files/{completed.json()['file_id']}/access", headers=other)
    assert denied.status_code == 403


def test_reservation_upload_requires_trip_and_form_field_scope(client):
    traveler = register(client, "traveler")
    response = client.post("/api/v1/files/presign-upload", headers=traveler, json={
        "original_filename": "passport.pdf", "mime_type": "application/pdf", "size_bytes": 4096,
        "purpose": "reservation_upload", "idempotency_key": str(uuid4()),
    })
    assert response.status_code == 403
    assert response.json()["error"]["code"] == "FILE_ACCESS_DENIED"


def test_invalid_signature_is_rejected(client):
    headers = register(client, "agency_owner")
    response = client.post("/api/v1/files/complete-upload", headers=headers, json={
        "public_id": "safra/agency_logo/not-valid", "resource_type": "image",
        "original_filename": "logo.png", "mime_type": "image/png", "size_bytes": 1024,
        "purpose": "agency_logo", "signature": "invalid", "upload_timestamp": int(time.time()),
        "idempotency_key": str(uuid4()),
    })
    assert response.status_code == 409
    assert response.json()["error"]["code"] == "UPLOAD_AUTHORIZATION_INVALID"
