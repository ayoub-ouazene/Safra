from datetime import datetime, timedelta, timezone
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from sqlalchemy.types import JSON, Text, TypeDecorator

from app.core.config import get_settings
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, Base, Notification, TravelerProfile, User, UserSession
from app.db.models_files import FileAsset
from app.db.models_reservations import (
    Reservation,
    ReservationAnswer,
    ReservationAnswerFile,
    ReservationParticipant,
    ReservationStatusHistory,
    TripFormField,
    TripFormVersion,
)
from app.db.models_trips import Trip, TripMedia
from app.db.models_announcements import TripAnnouncement
from app.db.models_notifications import PushDevice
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
    list_columns = [Trip.__table__.c.included_services, Trip.__table__.c.excluded_services]
    original_list_types = [(column, column.type, column.server_default) for column in list_columns]
    for column, _, _ in original_list_types:
        column.type = StringList()
        column.server_default = None
    json_columns = [
        TripFormField.__table__.c.options_json,
        TripFormField.__table__.c.validation_json,
        TripFormField.__table__.c.allowed_mime_types,
        ReservationAnswer.__table__.c.answer_value,
        Notification.__table__.c.data_json,
    ]
    original_json_types = [(column, column.type, column.server_default) for column in json_columns]
    for column, _, _ in original_json_types:
        column.type = JSON()
        column.server_default = None
    tables = [
        User.__table__, TravelerProfile.__table__, AgencyProfile.__table__, UserSession.__table__,
        FileAsset.__table__, Trip.__table__, TripMedia.__table__, TripFormVersion.__table__, TripFormField.__table__,
        Reservation.__table__, ReservationParticipant.__table__, ReservationAnswer.__table__, ReservationAnswerFile.__table__,
        ReservationStatusHistory.__table__, Notification.__table__, TripAnnouncement.__table__, PushDevice.__table__,
    ]
    for table in tables:
        if "id" in table.c:
            table.c.id.server_default = None
    Base.metadata.create_all(engine, tables=tables)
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
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
    get_settings.cache_clear()
    for column, original_type, original_default in original_list_types:
        column.type = original_type
        column.server_default = original_default
    for column, original_type, original_default in original_json_types:
        column.type = original_type
        column.server_default = original_default
    engine.dispose()


def agency_token(client, email=None):
    response = client.post("/api/v1/auth/register/agency", json={
        "email": email or f"agency-{uuid4().hex[:8]}@example.com",
        "password": "A-strong-test-password-123!",
        "agency_name": "Agency",
        "contact_phone_e164": "+213555123456",
    })
    assert response.status_code == 201, response.text
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def create_trip(client, headers, **changes):
    starts = datetime.now(timezone.utc) + timedelta(days=30)
    payload = {
        "title": "Desert tour", "description": "A tour", "category_code": "sahara",
        "departure_wilaya_code": "16", "departure_city": "Algiers", "departure_location": "Station",
        "destination_wilaya_code": "01", "destination_city": "Adrar", "destination_location": "Town",
        "starts_at": starts.isoformat(), "ends_at": (starts + timedelta(days=2)).isoformat(),
        "duration_days": 3, "price_per_person_dzd": "10000", "capacity": 12,
    }
    return client.post("/api/v1/agency/trips", headers=headers, json={**payload, **changes})


def traveler_token(client, email=None):
    response = client.post(
        "/api/v1/auth/register/traveler",
        json={
            "email": email or f"traveler-{uuid4().hex[:8]}@example.com",
            "password": "A-strong-test-password-123!",
            "first_name": "Test",
            "last_name": "Traveler",
            "phone_e164": f"+2135{uuid4().int % 100000000:08d}",
            "date_of_birth": "1998-03-12",
            "home_wilaya_code": "16",
        },
    )
    assert response.status_code == 201, response.text
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def publish_trip_with_form(client, agency_headers, **trip_changes):
    trip_response = create_trip(client, agency_headers, **trip_changes)
    assert trip_response.status_code == 201, trip_response.text
    trip_id = trip_response.json()["id"]

    upload_key = str(uuid4())
    authorized = client.post("/api/v1/files/presign-upload", headers=agency_headers, json={
        "original_filename": "cover.jpg", "mime_type": "image/jpeg", "size_bytes": 2048,
        "purpose": "trip_image", "trip_id": trip_id, "idempotency_key": upload_key,
    })
    assert authorized.status_code == 200, authorized.text
    authorization = authorized.json()
    completed = client.post("/api/v1/files/complete-upload", headers=agency_headers, json={
        "public_id": authorization["public_id"], "resource_type": "image",
        "original_filename": "cover.jpg", "mime_type": "image/jpeg", "size_bytes": 2048,
        "purpose": "trip_image", "signature": authorization["signature"],
        "upload_timestamp": authorization["timestamp"], "trip_id": trip_id,
        "idempotency_key": upload_key,
    })
    assert completed.status_code == 200, completed.text

    form_response = client.put(
        f"/api/v1/agency/trips/{trip_id}/registration-form/draft",
        headers=agency_headers,
        json={
            "title": "Traveler information",
            "fields": [
                {
                    "field_key": "identity_name",
                    "label": "Identity name",
                    "field_type": "text",
                    "answer_scope": "participant",
                    "is_required": True,
                }
            ],
        },
    )
    assert form_response.status_code == 200, form_response.text
    publish_form = client.post(
        f"/api/v1/agency/trips/{trip_id}/registration-form/publish",
        headers=agency_headers,
    )
    assert publish_form.status_code == 200, publish_form.text

    publish_trip = client.post(f"/api/v1/agency/trips/{trip_id}/publish", headers=agency_headers)
    assert publish_trip.status_code == 200, publish_trip.text
    return trip_id, publish_form.json()


def reservation_payload(form, *, participants=None, key=None):
    participants = participants or [{"full_name": "Test Traveler"}]
    field_id = form["fields"][0]["id"]
    return {
        "form_version_id": form["id"],
        "participants": participants,
        "participant_answers": [
            {"participant_order": index, "field_id": field_id, "value": item["full_name"]}
            for index, item in enumerate(participants, start=1)
        ],
        "booking_answers": [],
        "idempotency_key": key,
    }


def test_traveler_can_submit_reservation_and_creates_history_and_notification(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency, allow_companions=True, max_participants_per_reservation=2)
    traveler = traveler_token(client)

    response = client.post(
        f"/api/v1/trips/{trip_id}/reservations",
        headers=traveler,
        json=reservation_payload(form),
    )

    assert response.status_code == 201, response.text
    body = response.json()
    assert body["status"] == "pending_review"
    assert body["seat_count"] == 1
    assert body["participants"][0]["is_primary"] is True
    assert body["status_history"][0]["to_status"] == "pending_review"


def test_reservation_idempotency_returns_same_reservation(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)
    key = str(uuid4())
    payload = reservation_payload(form, key=key)

    first = client.post(f"/api/v1/trips/{trip_id}/reservations", headers=traveler, json=payload)
    second = client.post(f"/api/v1/trips/{trip_id}/reservations", headers=traveler, json=payload)

    assert first.status_code == 201, first.text
    assert second.status_code == 201, second.text
    assert first.json()["id"] == second.json()["id"]


def test_pending_reservations_do_not_consume_capacity(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency, capacity=1)
    first = traveler_token(client)
    second = traveler_token(client)

    first_response = client.post(
        f"/api/v1/trips/{trip_id}/reservations",
        headers=first,
        json=reservation_payload(form),
    )
    second_response = client.post(
        f"/api/v1/trips/{trip_id}/reservations",
        headers=second,
        json=reservation_payload(form),
    )

    assert first_response.status_code == 201, first_response.text
    assert second_response.status_code == 201, second_response.text


def test_companions_are_rejected_when_disabled(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency, allow_companions=False)
    traveler = traveler_token(client)

    response = client.post(
        f"/api/v1/trips/{trip_id}/reservations",
        headers=traveler,
        json=reservation_payload(form, participants=[{"full_name": "Primary"}, {"full_name": "Companion"}]),
    )

    assert response.status_code == 403
    assert response.json()["error"]["code"] == "COMPANIONS_NOT_ALLOWED"


def test_non_current_form_version_is_rejected(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)
    stale_form_id = str(uuid4())
    payload = reservation_payload(form)
    payload["form_version_id"] = stale_form_id

    response = client.post(f"/api/v1/trips/{trip_id}/reservations", headers=traveler, json=payload)

    assert response.status_code == 409
    assert response.json()["error"]["code"] == "FORM_VERSION_INVALID"


def test_published_cover_replacement_visible_in_traveler_listing_and_detail(
    client, monkeypatch
):
    owner = agency_token(client)
    trip, _ = publish_trip_with_form(client, owner)
    cover_path = f"/api/v1/agency/trips/{trip}/cover"
    original = client.get(cover_path, headers=owner).json()
    monkeypatch.setattr(
        "app.modules.files.service.cloudinary.uploader.upload",
        lambda *a, **k: {"width": 800, "height": 600, "format": "jpg"},
    )
    replaced = client.post(
        "/api/v1/files/upload-image",
        headers=owner,
        data={
            "purpose": "trip_image",
            "trip_id": trip,
            "is_cover": "true",
            "replace_cover_id": original["file_id"],
        },
        files={"image": ("new.jpg", b"fixture-image", "image/jpeg")},
    )
    assert replaced.status_code == 200, replaced.text
    saved = client.get(cover_path, headers=owner).json()
    assert saved["file_id"] != original["file_id"]
    detail = client.get(f"/api/v1/trips/{trip}").json()["media"]
    assert [entry["url"] for entry in detail if entry["is_cover"]] == [saved["url"]]
    assert (
        client.get("/api/v1/trips").json()["items"][0]["cover_image_url"]
        == saved["url"]
    )
