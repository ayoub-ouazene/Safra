import os
from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta, timezone
from threading import Barrier
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker

from app.core.config import get_settings
from conftest import install_registration, register_verified
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, User
from app.db.models_files import FileAsset
from app.db.models_reservations import TripFormVersion
from app.db.models_trips import Trip, TripMedia
from app.main import app


@pytest.fixture
def postgres_client(monkeypatch):
    database_url = os.getenv("DATABASE_URL")
    if not database_url:
        pytest.skip("DATABASE_URL is required for the Neon trip integration test")
    if "pooler" in database_url:
        pytest.skip("Use MIGRATION_DATABASE_URL for direct Neon integration tests")
    engine = create_engine(database_url, pool_pre_ping=True, connect_args={"connect_timeout": 15})
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        with factory() as session:
            yield session

    monkeypatch.setenv("SECRET_KEY", os.environ.get("SECRET_KEY", "test-only-secret-should-not-be-used"))
    get_settings.cache_clear()
    app.dependency_overrides[get_db] = override_get_db
    install_registration(app, factory)
    with TestClient(app) as test_client:
        yield test_client, factory
    app.dependency_overrides.clear()
    get_settings.cache_clear()
    engine.dispose()


def register_agency(client, email: str) -> tuple[dict[str, str], str]:
    response = register_verified(client, "agency", json={
        "email": email,
        "password": "A-strong-test-password-123!",
        "agency_name": "Safra Test Agency",
        "contact_phone_e164": "+213555123456",
    })
    assert response.status_code == 201, response.text
    payload = response.json()
    return {"Authorization": f"Bearer {payload['access_token']}"}, payload["access_token"]


def trip_request_payload(**overrides):
    starts_at = datetime.now(timezone.utc) + timedelta(days=50)
    payload = {
        "title": "Postgres Integration Desert Trip",
        "description": "Integration fixture, automatically archived after use.",
        "category_code": "sahara",
        "departure_wilaya_code": "16",
        "departure_city": "Algiers",
        "departure_location": "Test station",
        "destination_wilaya_code": "01",
        "destination_city": "Adrar",
        "destination_location": "Test destination",
        "starts_at": starts_at.isoformat(),
        "ends_at": (starts_at + timedelta(days=2)).isoformat(),
        "duration_days": 3,
        "price_per_person_dzd": "12000.00",
        "capacity": 6,
    }
    return {**payload, **overrides}


def test_neon_same_day_trip_is_accepted(postgres_client):
    client, _ = postgres_client
    suffix = uuid4().hex[:12]
    agency_headers, _ = register_agency(client, f"same-day-{suffix}@example.com")
    starts_at = datetime.now(timezone.utc) + timedelta(days=50)
    created = client.post(
        "/api/v1/agency/trips",
        headers=agency_headers,
        json=trip_request_payload(
            starts_at=starts_at.isoformat(),
            ends_at=starts_at.isoformat(),
            duration_days=1,
        ),
    )
    assert created.status_code == 201, created.text
    assert created.json()["starts_at"] == created.json()["ends_at"]


def test_neon_trip_draft_lifecycle_and_public_visibility(postgres_client):
    client, factory = postgres_client
    suffix = uuid4().hex[:12]
    agency_headers, _ = register_agency(client, f"trip-{suffix}@example.com")
    other_headers, _ = register_agency(client, f"other-{suffix}@example.com")

    created = client.post("/api/v1/agency/trips", headers=agency_headers, json=trip_request_payload())
    assert created.status_code == 201, created.text
    trip = created.json()
    trip_id = trip["id"]
    assert trip["status"] == "draft"
    assert client.get("/api/v1/trips").status_code == 200
    assert all(item.get("trip", {}).get("id") != trip_id for item in client.get("/api/v1/trips").json()["items"])

    unauthorized_update = client.patch(f"/api/v1/agency/trips/{trip_id}", headers=other_headers, json={"title": "Not ours"})
    assert unauthorized_update.status_code == 404

    changed = client.patch(f"/api/v1/agency/trips/{trip_id}", headers=agency_headers, json={"title": "Revised title"})
    assert changed.status_code == 200
    assert changed.json()["title"] == "Revised title"

    with factory() as session:
        agency = session.scalar(select(AgencyProfile).where(AgencyProfile.owner_user_id == session.scalar(select(User.id).where(User.email == f"trip-{suffix}@example.com"))))
        file_asset = FileAsset(
            id=uuid4(),
            uploaded_by_user_id=agency.owner_user_id,
            storage_provider="cloudinary",
            bucket_name="safra-test-public",
            object_key=f"integration-tests/{suffix}/cover",
            original_filename="cover.jpg",
            mime_type="image/jpeg",
            size_bytes=1024,
            purpose="trip_image",
            visibility="public",
            asset_status="active",
        )
        session.add(file_asset)
        session.flush()
        session.add(TripMedia(id=uuid4(), trip_id=trip_id, file_asset_id=file_asset.id, is_cover=True, sort_order=0))
        form = TripFormVersion(
            id=uuid4(),
            trip_id=trip_id,
            version_number=1,
            title="Registration form",
            version_status="published",
            is_current=True,
            created_by_user_id=agency.owner_user_id,
            published_at=datetime.now(timezone.utc),
        )
        session.add(form)
        session.commit()

    published = client.post(f"/api/v1/agency/trips/{trip_id}/publish", headers=agency_headers)
    assert published.status_code == 200, published.text
    assert published.json()["status"] == "published"

    public_list = client.get("/api/v1/trips", params={"departure_wilaya_code": "16", "category_code": "sahara"})
    assert public_list.status_code == 200
    trip_rows = [row["trip"] for row in public_list.json()["items"]]
    assert any(row["id"] == trip_id for row in trip_rows)

    public_detail = client.get(f"/api/v1/trips/{trip_id}")
    assert public_detail.status_code == 200
    assert public_detail.json()["trip"]["id"] == trip_id
    assert public_detail.json()["agency"]["verification_status"] == "unverified"

    cancelled = client.post(f"/api/v1/agency/trips/{trip_id}/cancel", headers=agency_headers)
    assert cancelled.status_code == 200
    assert cancelled.json()["status"] == "cancelled"
    assert client.get(f"/api/v1/trips/{trip_id}").status_code == 404


@pytest.mark.skipif(os.getenv("SAFRA_LOCAL_FORM_TEST") != "1", reason="Requires a disposable PostgreSQL database")
def test_parallel_form_edits_and_submission(postgres_client):
    client, factory = postgres_client
    agency, _ = register_agency(client, f"form-race-{uuid4()}@example.com")
    trip = client.post(
        "/api/v1/agency/trips", headers=agency, json=trip_request_payload()
    ).json()["id"]
    forms = f"/api/v1/agency/trips/{trip}/registration-form"
    field = {
        "field_key": "name",
        "label": "Name",
        "field_type": "text",
        "answer_scope": "booking",
    }
    barrier = Barrier(2)

    def save(title):
        barrier.wait(timeout=10)
        return client.put(
            forms + "/draft",
            headers=agency,
            json={
                "title": title,
                "expected_revision": "0",
                "fields": [field],
            },
        )

    with ThreadPoolExecutor(max_workers=2) as pool:
        edits = list(pool.map(save, ["First editor", "Second editor"]))
    assert sorted(r.status_code for r in edits) == [200, 409]
    old = client.post(forms + "/publish", headers=agency).json()
    with factory() as session:
        fixture_trip = session.get(Trip, trip)
        fixture_trip.status = "published"
        fixture_trip.published_at = datetime.now(UTC)
        session.commit()

    traveler = register_verified(
        client, "traveler",
        json={
            "email": f"form-traveler-{uuid4()}@example.com",
            "password": "A-strong-test-password-123!",
            "first_name": "Test",
            "last_name": "Traveler",
            "date_of_birth": "1995-03-09",
            "home_wilaya_code": "16",
            "phone_e164": f"+2135{uuid4().int % 100000000:08d}",
        },
    ).json()
    headers = {"Authorization": f"Bearer {traveler['access_token']}"}
    revised = client.put(
        forms + "/draft",
        headers=agency,
        json={
            "title": "Revised",
            "expected_revision": old["revision"],
            "fields": [dict(field, label="Updated name", is_required=True)],
        },
    ).json()
    submission = {
        "form_version_id": old["id"],
        "participants": [{"full_name": "Test Traveler"}],
        "booking_answers": [{"field_id": old["fields"][0]["id"], "value": "Original"}],
    }

    def publish():
        barrier.wait(timeout=10)
        return client.post(
            forms + "/publish",
            headers=agency,
            params={"expected_revision": revised["revision"]},
        )

    def submit():
        barrier.wait(timeout=10)
        return client.post(
            f"/api/v1/trips/{trip}/reservations", headers=headers, json=submission
        )

    with ThreadPoolExecutor(max_workers=2) as pool:
        published, booked = pool.submit(publish), pool.submit(submit)
        assert published.result(timeout=15).status_code == 200
        result = booked.result(timeout=15)
    if result.status_code == 201:
        historical = client.get(
            "/api/v1/agency/reservations/" + result.json()["id"], headers=agency
        ).json()
        assert historical["form"]["fields"][0]["label"] == "Name"
        assert historical["answers"][0]["value"] == "Original"
    else:
        assert result.status_code == 409
        assert result.json()["error"]["code"] == "FORM_VERSION_INVALID"
    assert (
        client.get(f"/api/v1/trips/{trip}/registration-form").json()["id"]
        == revised["id"]
    )
