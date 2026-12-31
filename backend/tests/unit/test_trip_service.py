from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from sqlalchemy.types import TypeDecorator, Text

from app.core.config import get_settings
from conftest import install_registration, register_verified
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, AuthIdentity, Base, TravelerProfile, User, UserSession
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
        User.__table__, TravelerProfile.__table__, AgencyProfile.__table__, UserSession.__table__, AuthIdentity.__table__,
        FileAsset.__table__, Trip.__table__, TripMedia.__table__, TripFormVersion.__table__, Reservation.__table__,
    ])
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        with factory() as session:
            yield session

    monkeypatch.setenv("SECRET_KEY", "test-secret-that-is-long-enough-for-unit-tests-123456")
    get_settings.cache_clear()
    app.dependency_overrides[get_db] = override_get_db
    install_registration(app, factory)
    app.state.test_session_factory = factory
    with TestClient(app) as test_client:
        yield test_client
    app.dependency_overrides.clear()
    get_settings.cache_clear()
    for column, original_type, original_default in original_types:
        column.type = original_type
        column.server_default = original_default
    engine.dispose()


def agency_token(client, email="agency@example.com"):
    response = register_verified(client, "agency", json={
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


@pytest.mark.parametrize(
    "points",
    [
        {},
        {"departure_latitude": 0, "departure_longitude": -180},
        {"destination_latitude": 90, "destination_longitude": 0},
        {
            "departure_latitude": -90,
            "departure_longitude": 180,
            "destination_latitude": 36.75,
            "destination_longitude": 3.06,
        },
    ],
)
def test_trip_coordinates_round_trip_and_can_be_cleared_independently(client, points):
    agency = agency_token(client)
    created = create_trip(client, agency, **points)
    assert created.status_code == 201, created.text
    keys = (
        "departure_latitude",
        "departure_longitude",
        "destination_latitude",
        "destination_longitude",
    )
    expected = {key: points.get(key) for key in keys}
    assert {key: created.json()[key] for key in keys} == expected
    path = f"/api/v1/agency/trips/{created.json()['id']}"

    unrelated = client.patch(path, headers=agency, json={"departure_location": "New description"})
    assert unrelated.status_code == 200, unrelated.text
    assert {key: unrelated.json()[key] for key in keys} == expected
    assert client.patch(path, headers=agency, json={"departure_longitude": None}).status_code == 422

    removed = client.patch(
        path,
        headers=agency,
        json={"departure_latitude": None, "departure_longitude": None},
    )
    assert removed.status_code == 200, removed.text
    assert removed.json()["departure_location"] == "New description"
    assert {key: removed.json()[key] for key in keys} == {
        **expected,
        "departure_latitude": None,
        "departure_longitude": None,
    }


def test_agency_trip_price_round_trips_and_rejects_invalid_prices(client):
    agency = agency_token(client)
    created = create_trip(client, agency, price_per_person_dzd="1500.50")
    assert created.status_code == 201, created.text
    assert created.json()["price_per_person_dzd"] == "1500.50"
    path = f"/api/v1/agency/trips/{created.json()['id']}"

    for value in ("0.00", "9999999999.99", "1500.50"):
        updated = client.patch(path, headers=agency, json={"price_per_person_dzd": value})
        assert updated.status_code == 200, updated.text
        assert updated.json()["price_per_person_dzd"] == value

    for value in (None, "1500,50", "1500.501", "-0.01", "10000000000.00", "NaN", "Infinity"):
        assert create_trip(client, agency, price_per_person_dzd=value).status_code == 422
        invalid_update = client.patch(path, headers=agency, json={"price_per_person_dzd": value})
        assert invalid_update.status_code == 422, invalid_update.text

    updated = client.patch(path, headers=agency, json={"title": "Updated desert trek"})
    assert updated.status_code == 200, updated.text
    assert updated.json()["price_per_person_dzd"] == "1500.50"


def test_company_signup_and_login_open_the_same_private_portal(client):
    email = "company@example.com"
    registered = agency_token(client, email)
    login = client.post("/api/v1/auth/login", json={
        "email": email, "password": "A-strong-test-password-123!",
    })
    assert login.status_code == 200
    assert login.json()["account_type"] == "agency_owner"
    assert login.json()["refresh_token"]
    signed_in = {"Authorization": f"Bearer {login.json()['access_token']}"}
    other = agency_token(client, "second@example.com")
    assert create_trip(client, other).status_code == 201

    for headers in (registered, signed_in):
        session = client.get("/api/v1/auth/session", headers=headers)
        profile = client.get("/api/v1/agency/me", headers=headers)
        trips = client.get("/api/v1/agency/trips", headers=headers)
        assert (session.status_code, profile.status_code, trips.status_code) == (200, 200, 200)
        assert session.json()["account_type"] == "agency_owner"
        assert session.json()["account_status"] == "active"
        with app.state.test_session_factory() as db:
            agency = db.get(AgencyProfile, UUID(profile.json()["agency_id"]))
            assert agency.owner_user_id == UUID(session.json()["user_id"])
        assert profile.json()["verification_status"] == "unverified"
        assert trips.json() == []


def test_public_agency_profile_shows_only_completed_published_trips(client, monkeypatch):
    headers = agency_token(client)
    agency_id = client.get("/api/v1/agency/me", headers=headers).json()["agency_id"]
    updated = client.patch("/api/v1/agency/me", headers=headers, json={
        "description": "Guided journeys in Algeria",
        "facebook_url": "https://www.facebook.com/safra.test",
        "instagram_url": "https://www.instagram.com/safra.test/",
    })
    assert updated.status_code == 200, updated.text
    for field, link in (
        ("facebook_url", "https://evil.example/safra"),
        ("instagram_url", "http://www.instagram.com/safra"),
    ):
        assert client.patch("/api/v1/agency/me", headers=headers, json={field: link}).status_code == 422

    old_ids = [create_trip(client, headers).json()["id"] for _ in range(2)]
    future_id = create_trip(client, headers).json()["id"]
    other_future_id = create_trip(client, headers).json()["id"]
    cancelled_id = create_trip(client, headers).json()["id"]
    now = datetime.now(timezone.utc)
    monkeypatch.setenv("CLOUDINARY_CLOUD_NAME", "test-cloud")
    monkeypatch.setenv("CLOUDINARY_API_SECRET", "test-signing-secret")
    get_settings.cache_clear()
    with app.state.test_session_factory() as db:
        profile = db.get(AgencyProfile, UUID(agency_id))
        logo_id = uuid4()
        db.add(FileAsset(
            id=logo_id, uploaded_by_user_id=profile.owner_user_id,
            storage_provider="cloudinary", bucket_name="test-cloud",
            object_key="agency_logo/test/avatar", original_filename="avatar.jpg",
            mime_type="image/jpeg", size_bytes=1024, purpose="agency_logo",
            visibility="private", asset_status="active",
        ))
        profile.logo_asset_id = logo_id
        for index, trip_id in enumerate(old_ids):
            trip = db.get(Trip, UUID(trip_id))
            trip.status = "published" if index == 0 else "completed"
            trip.starts_at = now - timedelta(days=5 + index)
            trip.ends_at = now - timedelta(days=3 + index)
            trip.published_at = now - timedelta(days=8)
        future = db.get(Trip, UUID(future_id))
        future.status = "published"
        future.published_at = now
        other_future = db.get(Trip, UUID(other_future_id))
        other_future.status = "published"
        other_future.published_at = now
        cancelled = db.get(Trip, UUID(cancelled_id))
        cancelled.status = "cancelled"
        cancelled.starts_at = now - timedelta(days=4)
        cancelled.ends_at = now - timedelta(days=2)
        db.commit()

    first = client.get(f"/api/v1/agencies/{agency_id}/profile", params={
        "limit": 1, "source_trip_id": future_id,
    })
    assert first.status_code == 200, first.text
    body = first.json()
    assert body["agency_name"] == "Agency"
    assert body["description"] == "Guided journeys in Algeria"
    assert body["facebook_url"].startswith("https://www.facebook.com/")
    assert "/image/authenticated/" in body["logo_url"]
    assert body["previous_trips_total"] == 2
    assert body["previous_trips_has_more"] is True
    assert body["previous_trips"][0]["id"] in old_ids
    assert body["previous_trips"][0]["departure_location"] == "Station"
    assert body["previous_trips"][0]["destination_location"] == "Town"
    assert body["previous_trips"][0]["capacity"] == 12
    assert body["previous_trips"][0]["price_per_person_dzd"] == "10000.00"
    assert body["current_trips_total"] == 1
    assert [trip["id"] for trip in body["current_trips"]] == [other_future_id]
    trip_detail = client.get(f"/api/v1/trips/{other_future_id}")
    assert trip_detail.status_code == 200
    assert "/image/authenticated/" in trip_detail.json()["agency"]["logo_url"]
    assert not {"contact_phone_e164", "contact_email", "owner_date_of_birth", "logo_asset_id"} & body.keys()
    second = client.get(f"/api/v1/agencies/{agency_id}/profile", params={
        "limit": 1, "offset": 1, "source_trip_id": future_id,
    })
    assert second.status_code == 200
    assert second.json()["previous_trips"][0]["id"] != body["previous_trips"][0]["id"]
    assert second.json()["previous_trips_has_more"] is False
    assert client.get(f"/api/v1/agencies/{uuid4()}/profile").status_code == 404
    with app.state.test_session_factory() as db:
        profile = db.get(AgencyProfile, UUID(agency_id))
        profile.removed_at = now
        db.commit()
    assert client.get(f"/api/v1/agencies/{agency_id}/profile").status_code == 404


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


def test_explore_excludes_only_travelers_joined_trips_before_pagination(client):
    headers = agency_token(client)
    traveler = register_verified(client, "traveler", json={
        "email": "explorer@example.com", "password": "A-strong-test-password-123!",
        "first_name": "Test", "last_name": "Explorer", "phone_e164": "0555123457",
        "date_of_birth": "1998-03-12", "home_wilaya_code": "16",
    })
    assert traveler.status_code == 201, traveler.text
    traveler_headers = {"Authorization": f"Bearer {traveler.json()['access_token']}"}
    traveler_id = UUID(client.get("/api/v1/me", headers=traveler_headers).json()["user_id"])
    owner_id = UUID(client.get("/api/v1/me", headers=headers).json()["user_id"])
    statuses = ["confirmed", "cancellation_requested", "pending_review", "waitlisted", "cancelled_by_traveler"]
    trip_ids = [UUID(create_trip(client, headers).json()["id"]) for _ in statuses]
    with app.state.test_session_factory() as db:
        for trip_id, status in zip(trip_ids, statuses):
            trip = db.get(Trip, trip_id)
            trip.status = "published"
            trip.published_at = datetime.now(timezone.utc)
            form_id = uuid4()
            db.add(TripFormVersion(
                id=form_id, trip_id=trip_id, version_number=1,
                title="Registration", version_status="draft", is_current=False,
                created_by_user_id=owner_id,
            ))
            db.add(Reservation(
                id=uuid4(), reference_code=f"EXP-{status}", trip_id=trip_id,
                booker_user_id=traveler_id, form_version_id=form_id,
                seat_count=1, status=status,
                waitlisted_at=datetime.now(timezone.utc) if status == "waitlisted" else None,
                cancelled_at=datetime.now(timezone.utc) if status == "cancelled_by_traveler" else None,
            ))
        db.commit()
    assert client.get("/api/v1/trips").json()["total"] == 5
    assert client.get("/api/v1/trips?exclude_joined=true").status_code == 401
    assert client.get("/api/v1/trips?exclude_joined=true", headers=headers).status_code == 403
    visible = []
    for offset in range(3):
        response = client.get("/api/v1/trips", headers=traveler_headers, params={
            "exclude_joined": True, "limit": 1, "offset": offset,
        })
        assert response.status_code == 200, response.text
        body = response.json()
        assert body["total"] == 3
        assert body["has_more"] == (offset < 2)
        visible.extend(UUID(item["trip"]["id"]) for item in body["items"])
    assert set(visible) == set(trip_ids[2:])
    assert client.get("/api/v1/trips", headers=traveler_headers).json()["total"] == 5


def test_schedule_patch_recalculates_and_persists_inclusive_algerian_dates(client):
    headers = agency_token(client)
    schedule = {
        "starts_at": "2030-12-29T23:30:00Z",  # Dec 30 in Algeria
        "ends_at": "2031-01-02T20:00:00+01:00", "duration_days": 4,
    }
    assert create_trip(client, headers, **{**schedule, "duration_days": 5}).status_code == 422
    created = create_trip(client, headers, **schedule)
    assert created.status_code == 201
    path = f"/api/v1/agency/trips/{created.json()['id']}"
    for dates, expected in [
        ({"starts_at": "2030-12-31T23:00:00Z"}, 2),
        ({"ends_at": "2031-01-01T12:00:00+01:00"}, 1),
        ({"ends_at": "2031-01-06T01:00:00+01:00", "duration_days": 6}, 6),
    ]:
        updated = client.patch(path, headers=headers, json=dates)
        assert updated.status_code == 200
        assert updated.json()["duration_days"] == expected
    for invalid in [
        {"duration_days": 4}, {"duration_days": None}, {"ends_at": None},
        {"starts_at": "2031-01-07T00:00:00Z"}, {"starts_at": "2031-01-01"},
        {"ends_at": "2032-01-06T00:00:00Z"},
    ]:
        assert client.patch(path, headers=headers, json=invalid).status_code == 422
    persisted = client.get("/api/v1/agency/trips", headers=headers).json()[0]
    assert persisted["duration_days"] == 6
    with app.state.test_session_factory() as db:
        trip = db.get(Trip, UUID(created.json()["id"]))
        trip.status = "published"
        trip.published_at = datetime.now(timezone.utc)
        db.commit()
    public = client.get("/api/v1/trips", params={"duration_days": 6})
    assert public.status_code == 200
    assert public.json()["items"][0]["trip"]["duration_days"] == 6


def test_trip_draft_enforces_ownership_and_role(client):
    first_agency = agency_token(client, "first@example.com")
    second_agency = agency_token(client, "second@example.com")
    trip = create_trip(client, first_agency).json()
    forbidden = client.patch(f"/api/v1/agency/trips/{trip['id']}", headers=second_agency, json={"title": "Nope"})
    assert forbidden.status_code == 404
    traveler = register_verified(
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
    ).json()
    traveler_headers = {"Authorization": f"Bearer {traveler['access_token']}"}
    assert create_trip(client, traveler_headers).status_code == 403


def test_public_endpoints_never_return_drafts(client):
    agency = agency_token(client)
    trip = create_trip(client, agency).json()
    response = client.get("/api/v1/trips")
    assert response.json()["items"] == []
    assert response.json()["total"] == 0
    assert client.get(f"/api/v1/trips/{trip['id']}").status_code == 404


def test_public_search_excludes_departed_trips_from_results_and_facets(client):
    agency = agency_token(client)
    departed = create_trip(client, agency, title="Departed trip", price_per_person_dzd="1000").json()
    upcoming = create_trip(client, agency, title="Upcoming trip", price_per_person_dzd="2000").json()
    with app.state.test_session_factory() as db:
        old = db.get(Trip, UUID(departed["id"]))
        old.status = "published"
        old.published_at = datetime.now(timezone.utc)
        old.starts_at = datetime.now(timezone.utc) - timedelta(days=2)
        old.ends_at = datetime.now(timezone.utc) - timedelta(days=1)
        future = db.get(Trip, UUID(upcoming["id"]))
        future.status = "published"
        future.published_at = datetime.now(timezone.utc)
        db.commit()

    response = client.get("/api/v1/trips", params={"limit": 1})
    assert response.status_code == 200, response.text
    result = response.json()
    assert result["total"] == 1
    assert result["has_more"] is False
    assert [item["trip"]["id"] for item in result["items"]] == [upcoming["id"]]
    assert result["min_price_dzd"] == "2000.00"
    assert result["max_price_dzd"] == "2000.00"
    # Historical details remain available to existing bookings and agency records.
    trip_detail = client.get(f"/api/v1/trips/{departed['id']}")
    assert trip_detail.status_code == 200
    assert trip_detail.json()["agency"]["contact_phone_e164"] == "+213555123456"
    assert trip_detail.json()["agency"]["id"] == client.get("/api/v1/agency/me", headers=agency).json()["agency_id"]
    assert len(client.get("/api/v1/agency/trips", headers=agency).json()) == 2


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


def test_public_list_exposes_only_active_public_cover(client):
    agency = agency_token(client)
    trip_id = create_trip(client, agency).json()["id"]
    owner_id = None
    with app.state.test_session_factory() as session:
        trip = session.get(Trip, UUID(trip_id))
        owner_id = trip.created_by_user_id
        trip.status = "published"
        trip.published_at = datetime.now(timezone.utc)
        file = FileAsset(
            id=uuid4(), uploaded_by_user_id=owner_id, storage_provider="cloudinary",
            bucket_name="safra-cover-test", object_key="test/cover", original_filename="cover.jpg",
            mime_type="image/jpeg", size_bytes=123, purpose="trip_image", visibility="public",
            asset_status="active", created_at=datetime.now(timezone.utc),
        )
        session.add(file)
        session.add(TripMedia(
            id=uuid4(), trip_id=trip.id, file_asset_id=file.id, sort_order=0,
            is_cover=True, created_at=datetime.now(timezone.utc),
        ))
        session.commit()
    response = client.get("/api/v1/trips")
    assert response.status_code == 200, response.text
    assert response.json()["items"][0]["cover_image_url"].startswith("https://res.cloudinary.com/")
    with app.state.test_session_factory() as session:
        file = session.get(FileAsset, file.id)
        file.visibility = "private"
        session.commit()
    response = client.get("/api/v1/trips")
    assert response.status_code == 200, response.text
    assert response.json()["items"][0]["cover_image_url"] is None


def test_public_trip_search_query_sort_facets_and_pagination(client):
    agency = agency_token(client)
    trip_one = create_trip(client, agency, title="Algerian Sahara Adventure", price_per_person_dzd="12000.00").json()
    trip_two = create_trip(client, agency, title="Coastal Trip", category_code="beach", price_per_person_dzd="8000.00").json()
    with app.state.test_session_factory() as session:
        for trip_id in (trip_one["id"], trip_two["id"]):
            trip_row = session.get(Trip, UUID(trip_id))
            trip_row.status = "published"
            trip_row.published_at = datetime.now(timezone.utc)
        session.commit()

    result = client.get("/api/v1/trips", params={"query": "sahara", "limit": 1})
    assert result.status_code == 200, result.text
    payload = result.json()
    assert payload["total"] == 1
    assert payload["limit"] == 1
    assert payload["offset"] == 0
    assert payload["has_more"] is False
    assert payload["items"][0]["trip"]["title"] == "Algerian Sahara Adventure"
    assert payload["min_price_dzd"] == "12000.00"
    assert payload["max_price_dzd"] == "12000.00"

    all_results = client.get("/api/v1/trips", params={"sort_by": "price_low_to_high"}).json()
    assert all_results["items"][0]["trip"]["price_per_person_dzd"] == "8000.00"
    page = client.get("/api/v1/trips", params={"limit": 1, "offset": 1}).json()
    assert page["total"] == 2
    assert page["has_more"] is False


def test_nearby_orders_departures_before_pagination(client):
    agency = agency_token(client)
    starts = datetime.now(timezone.utc) + timedelta(days=30)
    ids = []
    for title, lon in [("Missing", None), ("East", 1), ("Near A", 0), ("Near B", 0), ("Filtered", 0)]:
        created = create_trip(client, agency, title=title, departure_latitude=0 if lon is not None else None,
                              departure_longitude=lon, destination_latitude=0, destination_longitude=0,
                              category_code="beach" if title == "Filtered" else "sahara",
                              starts_at=starts.isoformat(), ends_at=(starts + timedelta(days=2)).isoformat())
        assert created.status_code == 201, created.text
        ids.append(created.json()["id"])
    with app.state.test_session_factory() as session:
        for identifier in ids:
            trip = session.get(Trip, UUID(identifier))
            trip.status = "published"
            trip.published_at = datetime.now(timezone.utc)
        session.commit()

    options = dict(reference_latitude=0, reference_longitude=0, category_code="sahara", limit=2)
    def page(offset):
        response = client.post("/api/v1/trips/nearby", json={**options, "offset": offset})
        assert response.status_code == 200, response.text
        return response.json()

    first, second = page(0), page(2)
    assert first["total"] == 4 and first["has_more"] and not second["has_more"]
    assert [item["trip"]["id"] for item in first["items"]] == sorted(ids[2:4])
    assert [item["distance_km"] for item in first["items"]] == [0, 0]
    assert [item["trip"]["id"] for item in second["items"]] == [ids[1], ids[0]]
    assert second["items"][0]["distance_km"] == pytest.approx(111.195, abs=.001)
    assert second["items"][1]["distance_km"] is None
    legacy = client.get("/api/v1/trips", params={"sort_by": "starts_soon"}).json()
    assert legacy["total"] == 5 and "distance_km" not in legacy["items"][0]
    for invalid in [{"reference_latitude": 91}, {"reference_longitude": -181}, {"reference_longitude": None}]:
        assert client.post("/api/v1/trips/nearby", json={**options, **invalid}).status_code == 422
