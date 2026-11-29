from datetime import datetime, timedelta, timezone
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from sqlalchemy.types import TypeDecorator, Text

from app.core.config import get_settings
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, Base, TravelerProfile, User, UserSession
from app.db.models_files import FileAsset
from app.db.models_reservations import Reservation, TripFormVersion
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
    Base.metadata.create_all(engine, tables=[
        User.__table__, TravelerProfile.__table__, AgencyProfile.__table__, UserSession.__table__,
        FileAsset.__table__, Trip.__table__, TripMedia.__table__, TripFormVersion.__table__, Reservation.__table__,
    ])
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
    for column, original_type, original_default in original_types:
        column.type = original_type
        column.server_default = original_default
    engine.dispose()


def agency_token(client, email="agency@example.com"):
    response = client.post("/api/v1/auth/register/agency", json={
        "email": email, "password": "A-strong-test-password-123!", "agency_name": "Agency",
        "contact_phone_e164": "+213555123456",
    })
    assert response.status_code == 201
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


def test_agency_can_create_same_day_trip(client):
    agency = agency_token(client)
    starts = datetime.now(timezone.utc) + timedelta(days=30)
    created = create_trip(
        client,
        agency,
        starts_at=starts.isoformat(),
        ends_at=starts.isoformat(),
        duration_days=1,
    )
    assert created.status_code == 201, created.text
    assert created.json()["starts_at"] == created.json()["ends_at"]


def test_agency_can_create_update_and_list_own_drafts(client):
    agency = agency_token(client)
    created = create_trip(client, agency)
    assert created.status_code == 201, created.text
    trip_id = created.json()["id"]
    assert created.json()["status"] == "draft"
    update = client.patch(f"/api/v1/agency/trips/{trip_id}", headers=agency, json={"title": "Changed title"})
    assert update.status_code == 200
    assert update.json()["title"] == "Changed title"
    listed = client.get("/api/v1/agency/trips", headers=agency)
    assert listed.status_code == 200
    assert len(listed.json()) == 1


def test_trip_draft_enforces_ownership_and_role(client):
    first_agency = agency_token(client, "first@example.com")
    second_agency = agency_token(client, "second@example.com")
    trip = create_trip(client, first_agency).json()
    forbidden = client.patch(f"/api/v1/agency/trips/{trip['id']}", headers=second_agency, json={"title": "Nope"})
    assert forbidden.status_code == 404
    traveler = client.post("/api/v1/auth/register/traveler", json={
        "email": "traveler@example.com", "password": "A-strong-test-password-123!", "full_name": "Traveler",
    }).json()
    traveler_headers = {"Authorization": f"Bearer {traveler['access_token']}"}
    assert create_trip(client, traveler_headers).status_code == 403


def test_public_endpoints_never_return_drafts(client):
    agency = agency_token(client)
    trip = create_trip(client, agency).json()
    assert client.get("/api/v1/trips").json() == []
    assert client.get(f"/api/v1/trips/{trip['id']}").status_code == 404


def test_trip_draft_rejects_invalid_catalog_and_inconsistent_companion_limits(client):
    agency = agency_token(client)
    assert create_trip(client, agency, category_code="invalid").status_code == 422
    assert create_trip(client, agency, departure_wilaya_code="99").status_code == 422
    assert create_trip(client, agency, allow_companions=False, max_participants_per_reservation=3).status_code == 422


def test_publish_requires_cover_and_published_form(client):
    agency = agency_token(client)
    trip_id = create_trip(client, agency).json()["id"]
    response = client.post(f"/api/v1/agency/trips/{trip_id}/publish", headers=agency)
    assert response.status_code == 409
    assert response.json()["error"]["code"] == "TRIP_PUBLICATION_INCOMPLETE"


def test_trip_cancellation_and_terminal_state(client):
    agency = agency_token(client)
    trip_id = create_trip(client, agency).json()["id"]
    cancelled = client.post(f"/api/v1/agency/trips/{trip_id}/cancel", headers=agency)
    assert cancelled.status_code == 200
    assert cancelled.json()["status"] == "cancelled"
    assert client.post(f"/api/v1/agency/trips/{trip_id}/cancel", headers=agency).status_code == 409




