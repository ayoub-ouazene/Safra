from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from sqlalchemy.types import TypeDecorator, Text, JSON

from app.core.config import get_settings
from conftest import install_registration, register_verified
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, Base, TravelerProfile, User, UserSession
from app.db.models_files import FileAsset
from app.db.models_reservations import Reservation, TripFormField, TripFormVersion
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
    original_types = [(c, c.type, c.server_default) for c in (Trip.__table__.c.included_services, Trip.__table__.c.excluded_services)]
    for column, _, _ in original_types:
        column.type = StringList()
        column.server_default = None
    for table in (FileAsset.__table__, TripMedia.__table__, TripFormVersion.__table__, TripFormField.__table__, Reservation.__table__):
        table.c.id.server_default = None
        table.c.id.default = None
    TripFormField.__table__.c.options_json.type = JSON()
    TripFormField.__table__.c.options_json.server_default = None
    TripFormField.__table__.c.validation_json.type = JSON()
    TripFormField.__table__.c.validation_json.server_default = None
    TripFormField.__table__.c.allowed_mime_types.type = JSON()
    TripFormField.__table__.c.allowed_mime_types.server_default = None
    Base.metadata.create_all(engine, tables=[
        User.__table__, TravelerProfile.__table__, AgencyProfile.__table__, UserSession.__table__,
        FileAsset.__table__, Trip.__table__, TripMedia.__table__, TripFormVersion.__table__,
        TripFormField.__table__, Reservation.__table__,
    ])
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        with factory() as session:
            yield session

    monkeypatch.setenv("SECRET_KEY", "test-secret-that-is-long-enough-for-unit-tests-123456")
    get_settings.cache_clear()
    app.dependency_overrides[get_db] = override_get_db
    install_registration(app, factory)
    with TestClient(app) as test_client:
        yield test_client, factory
    app.dependency_overrides.clear()
    get_settings.cache_clear()
    for column, column_type, server_default in original_types:
        column.type = column_type
        column.server_default = server_default
    engine.dispose()


def register_agency(client):
    response = register_verified(client, "agency", json={
        "email": f"form-{uuid4().hex[:8]}@example.com", "password": "A-strong-test-password-123!",
        "agency_name": "Form Agency", "contact_phone_e164": "+213555123456",
    })
    assert response.status_code == 201
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def create_draft_trip(client, headers):
    starts = datetime.now(timezone.utc) + timedelta(days=40)
    response = client.post("/api/v1/agency/trips", headers=headers, json={
        "title": "Form test trip", "description": "Description", "category_code": "sahara",
        "departure_wilaya_code": "16", "departure_city": "Algiers", "departure_location": "Station",
        "destination_wilaya_code": "01", "destination_city": "Adrar", "destination_location": "Town",
        "starts_at": starts.isoformat(), "ends_at": (starts + timedelta(days=1)).isoformat(),
        "duration_days": 2, "price_per_person_dzd": "1000", "capacity": 5,
    })
    assert response.status_code == 201, response.text
    return response.json()["id"]


def valid_form_payload():
    return {
        "title": "Registration", "instructions": "Complete all required fields.",
        "fields": [
            {"field_key": "full_name", "label": "Full name", "field_type": "text", "answer_scope": "participant", "is_required": True, "sort_order": 1},
                        {"field_key": "identity_doc", "label": "Identity document", "field_type": "file", "answer_scope": "participant", "is_required": True, "allowed_mime_types": ["application/pdf", "image/jpeg"], "max_file_count": 2, "sort_order": 2},
        ],
    }


def test_agency_saves_versions_and_publishes_immutable_form(client):
    test_client, factory = client
    agency_headers = register_agency(test_client)
    trip_id = create_draft_trip(test_client, agency_headers)
    saved = test_client.put(f"/api/v1/agency/trips/{trip_id}/registration-form/draft", headers=agency_headers, json=valid_form_payload())
    assert saved.status_code == 200, saved.text
    form_v1 = saved.json()
    assert form_v1["version_number"] == 1
    assert form_v1["fields"][1]["max_file_count"] == 2
    assert form_v1["has_published_version"] is False

    published = test_client.post(f"/api/v1/agency/trips/{trip_id}/registration-form/publish", headers=agency_headers)
    assert published.status_code == 200, published.text
    assert published.json()["version_status"] == "published"
    assert published.json()["is_current"] is True
    assert published.json()["has_published_version"] is True

    revised_payload = valid_form_payload()
    revised_payload["title"] = "Revised Registration"
    revised = test_client.put(f"/api/v1/agency/trips/{trip_id}/registration-form/draft", headers=agency_headers, json=revised_payload)
    assert revised.status_code == 200, revised.text
    assert revised.json()["version_number"] == 2
    assert revised.json()["version_status"] == "draft"
    assert revised.json()["has_published_version"] is True
    reopened = test_client.get(f"/api/v1/agency/trips/{trip_id}/registration-form", headers=agency_headers)
    assert reopened.json()["id"] == revised.json()["id"]
    assert reopened.json()["has_published_version"] is True

    with factory() as db:
        old = db.query(TripFormVersion).filter_by(trip_id=UUID(trip_id), version_number=1).one()
        assert old.version_status == "published"
        assert old.is_current is True


def test_form_field_validation_and_non_owner_access(client):
    test_client, _ = client
    agency_headers = register_agency(test_client)
    trip_id = create_draft_trip(test_client, agency_headers)
    invalid = valid_form_payload()
    invalid["fields"][1]["allowed_mime_types"] = ["application/x-executable"]
    response = test_client.put(f"/api/v1/agency/trips/{trip_id}/registration-form/draft", headers=agency_headers, json=invalid)
    assert response.status_code == 422

    duplicate = valid_form_payload()
    duplicate["fields"][1]["field_key"] = "full_name"
    response = test_client.put(f"/api/v1/agency/trips/{trip_id}/registration-form/draft", headers=agency_headers, json=duplicate)
    assert response.status_code == 422

    other_headers = register_agency(test_client)
    denied = test_client.get(f"/api/v1/agency/trips/{trip_id}/registration-form", headers=other_headers)
    assert denied.status_code == 404


def test_public_form_requires_published_trip_and_current_form(client):
    test_client, _ = client
    agency_headers = register_agency(test_client)
    trip_id = create_draft_trip(test_client, agency_headers)
    response = test_client.get(f"/api/v1/trips/{trip_id}/registration-form")
    assert response.status_code == 404


@pytest.mark.parametrize("status", ["cancelled", "completed", "archived"])
def test_terminal_trip_forms_are_read_only(client, status):
    test_client, factory = client
    agency = register_agency(test_client)
    trip_id = create_draft_trip(test_client, agency)
    path = f"/api/v1/agency/trips/{trip_id}/registration-form"
    initial = test_client.get(path, headers=agency)
    assert initial.json()["has_published_version"] is False
    assert test_client.put(f"{path}/draft", headers=agency, json=valid_form_payload()).status_code == 200
    with factory() as db:
        db.get(Trip, UUID(trip_id)).status = status
        db.commit()

    assert test_client.get(path, headers=agency).status_code == 200
    assert test_client.put(f"{path}/draft", headers=agency, json=valid_form_payload()).status_code == 409
    assert test_client.post(f"{path}/publish", headers=agency).status_code == 409






