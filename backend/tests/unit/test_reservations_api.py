import hashlib
import json
from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4
from types import SimpleNamespace

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from sqlalchemy.types import JSON, Text, TypeDecorator

from app.core.config import get_settings
from conftest import install_registration, register_verified
from app.core.dependencies import get_db
from app.db.models import AgencyPlanCheckout, AgencyProfile, Base, Notification, TravelerProfile, User, UserSession
from app.db.models_files import FileAsset
from app.db.models_reservations import (
    TripLocationShare,
    Reservation,
    ReservationAnswer,
    ReservationAnswerFile,
    AgencyReview,
    ReservationParticipant,
    ReservationPass,
    TripCheckinSession,
    ParticipantCheckin,
    CheckinEvent,
    OfflineCheckinReceipt,
    ReservationStatusHistory,
    TripFormField,
    TripFormVersion,
)
from app.db.models_trips import Trip, TripMedia, TripMemories
from app.db.models_announcements import TripAnnouncement
from app.db.models_notifications import PushDelivery, PushDevice
from app.main import app
from app.core.errors import AppError
from app.modules.reservations.service import ReservationService
from app.modules.reservations.checkin import CheckinService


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
        User.__table__, TravelerProfile.__table__, AgencyProfile.__table__, AgencyPlanCheckout.__table__, UserSession.__table__,
        FileAsset.__table__, Trip.__table__, TripMedia.__table__, TripMemories.__table__, TripFormVersion.__table__, TripFormField.__table__,
        Reservation.__table__, AgencyReview.__table__, ReservationParticipant.__table__, ReservationPass.__table__, ReservationAnswer.__table__, ReservationAnswerFile.__table__,
        ReservationStatusHistory.__table__, TripCheckinSession.__table__, ParticipantCheckin.__table__, TripLocationShare.__table__, CheckinEvent.__table__, OfflineCheckinReceipt.__table__, Notification.__table__, TripAnnouncement.__table__, PushDevice.__table__, PushDelivery.__table__,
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
    app.state.test_session_factory = factory
    install_registration(app, factory)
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
    response = register_verified(client, "agency", json={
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
    response = register_verified(
        client, "traveler",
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


def test_trip_locations_require_pro_consent_active_trip_and_checkin(client):
    owner, traveler = agency_token(client), traveler_token(client)
    trip_id, _ = publish_trip_with_form(client, owner, allow_companions=True, max_participants_per_reservation=2)
    base = f"/api/v1/agency/trips/{trip_id}"
    form_path = base + "/registration-form"
    loc = {"field_key": "safra_location_opt_in", "field_type": "single_choice", "answer_scope": "booking",
           "label": "Share", "options_json": ["yes"], "sort_order": 1}
    draft = {"title": "Details", "fields": [{"field_key": "name", "field_type": "text", "label": "Name"}, loc]}
    assert client.put(form_path + "/draft", headers=owner, json=draft).status_code == 403
    assert client.get(base + "/locations", headers=owner).status_code == 403
    now = datetime.now(timezone.utc)
    with app.state.test_session_factory() as db:
        agency = db.scalar(select(AgencyProfile))
        agency.plan_tier, agency.plan_expires_at = "pro", now + timedelta(days=10)
        db.commit()
    loc["is_required"] = True
    assert client.put(form_path + "/draft", headers=owner, json=draft).status_code == 422
    loc["is_required"] = False
    assert client.put(form_path + "/draft", headers=owner, json=draft).status_code == 200
    form = client.post(form_path + "/publish", headers=owner).json()
    registrations = []
    for consent, account in [(True, traveler), (False, traveler_token(client))]:
        data = reservation_payload(form, participants=[{"full_name": "Primary"}, {"full_name": "Guest"}])
        if consent:
            data["booking_answers"] = [{"field_id": form["fields"][1]["id"], "value": "yes"}]
        booked = client.post(f"/api/v1/trips/{trip_id}/reservations", headers=account, json=data)
        assert booked.status_code == 201, booked.text
        rid = booked.json()["id"]
        assert client.post(f"/api/v1/agency/reservations/{rid}/decision", headers=owner,
                           json={"decision": "confirm"}).status_code == 200
        registrations.append(f"/api/v1/reservations/{rid}")
    start = registrations[0] + "/location"
    assert client.post(start, headers=traveler).status_code == 403
    client.post(base + "/check-in/start", headers=owner)
    with app.state.test_session_factory() as db:
        db.get(Trip, UUID(trip_id)).starts_at = now - timedelta(minutes=2)
        db.commit()
    assert client.post(start, headers=traveler).status_code == 403
    for path, headers in zip(registrations, [traveler, account]):
        for ticket in client.get(path + "/passes", headers=headers).json()["participants"]:
            assert client.post(base + "/check-in/scan", headers=owner, json={"code": ticket["code"]}).status_code == 200
    assert client.post(registrations[1] + "/location", headers=account).status_code == 403
    assert client.post(start, headers=account).status_code == 403
    passes = client.get(registrations[0] + "/passes", headers=traveler).json()
    assert passes["can_share_location"]
    channel = "/api/v1/trip-location"
    def grant():
        response = client.post(start, headers=traveler)
        assert response.status_code == 200, response.text
        return {"X-Location-Key": response.json()["key"]}
    key = grant()
    fix = {"latitude": 35, "longitude": 3, "accuracy": 12, "age_seconds": 2}
    def upload():
        return client.put(channel, headers=key, json=fix).status_code
    assert upload() == 204
    def pins():
        response = client.get(base + "/locations", headers=owner)
        assert "no-store" in response.headers["cache-control"]
        assert len(response.json()["items"]) == 4
        return [item["fix"] for item in response.json()["items"] if item["fix"]]
    assert len(pins()) == 1 and pins()[0]["latitude"] == 35
    assert client.get(base + "/locations", headers=traveler).status_code == 403
    other = agency_token(client)
    with app.state.test_session_factory() as db:
        other_profile = db.scalar(select(AgencyProfile).where(AgencyProfile.id != db.get(Trip, UUID(trip_id)).agency_id))
        other_profile.plan_tier = "pro"
        other_profile.plan_expires_at = now + timedelta(days=10)
        db.commit()
    assert client.get(base + "/locations", headers=other).status_code == 403
    assert client.put(channel, headers=key, json={**fix, "latitude": 95}).status_code == 422
    assert client.put(channel, headers=key, json={**fix, "age_seconds": 90}).status_code == 422
    fix["age_seconds"] = 89
    assert upload() == 204
    with app.state.test_session_factory() as db:
        db.scalar(select(TripLocationShare)).updated_at = now - timedelta(minutes=2)
        db.commit()
    assert not pins()
    assert client.delete(channel, headers=key).status_code == 204
    assert upload() == 403
    first_key = key
    key = grant()
    # The old service may finish its DELETE after the new service starts.
    assert client.delete(channel, headers=first_key).status_code == 204
    waiting = client.get(base + "/locations", headers=owner).json()["items"]
    assert sum(p["awaiting_fix"] for p in waiting) == 1
    assert not pins()
    fix["age_seconds"] = 0
    assert upload() == 204
    assert len(pins()) == 1
    assert not any(p["awaiting_fix"] for p in client.get(base + "/locations", headers=owner).json()["items"])
    pid = passes["participants"][0]["participant_id"]
    assert client.post(base + f"/check-in/participants/{pid}/undo", headers=owner, json={}).status_code == 200
    assert upload() == 403
    assert client.post(base + "/check-in/scan", headers=owner, json={"code": passes["participants"][0]["code"]}).status_code == 200
    assert upload() == 403
    key = grant()
    with app.state.test_session_factory() as db:
        db.get(AgencyProfile, db.get(Trip, UUID(trip_id)).agency_id).plan_expires_at = now - timedelta(seconds=1)
        db.commit()
    assert upload() == 403
    assert client.get(base + "/locations", headers=owner).status_code == 403
    with app.state.test_session_factory() as db:
        trip = db.get(Trip, UUID(trip_id))
        db.get(AgencyProfile, trip.agency_id).plan_expires_at = now + timedelta(days=10)
        db.commit()
    key = grant()
    with app.state.test_session_factory() as db:
        trip = db.get(Trip, UUID(trip_id))
        trip.ends_at = now - timedelta(seconds=1)
        db.commit()
    assert upload() == 403
    assert client.post(start, headers=traveler).status_code == 403
    assert client.get(base + "/locations", headers=owner).status_code == 403


def test_agency_checkin_scan_duplicate_undo_and_manual(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency, allow_companions=True, max_participants_per_reservation=2)
    traveler = traveler_token(client)
    other_agency = agency_token(client)
    submitted = client.post(
        f"/api/v1/trips/{trip_id}/reservations", headers=traveler,
        json=reservation_payload(form, participants=[{"full_name": "Primary"}, {"full_name": "Companion"}]),
    )
    assert submitted.status_code == 201, submitted.text
    reservation_id = submitted.json()["id"]
    decision = client.post(
        f"/api/v1/agency/reservations/{reservation_id}/decision", headers=agency, json={"decision": "confirm"},
    )
    assert decision.status_code == 200, decision.text
    tickets = client.get(f"/api/v1/reservations/{reservation_id}/passes", headers=traveler).json()["participants"]
    url = f"/api/v1/agency/trips/{trip_id}/check-in"
    assert client.get(url, headers=agency).json()["state"] == "not_started"
    assert client.post(f"{url}/scan", headers=agency, json={"code": tickets[0]["code"]}).status_code == 409
    assert client.post(f"{url}/start", headers=other_agency).status_code == 404
    assert client.post(f"{url}/start", headers=agency).json()["state"] == "open"
    assert client.post(f"{url}/scan", headers=agency, json={"code": "invalid"}).status_code == 422
    scanned = client.post(f"{url}/scan", headers=agency, json={"code": tickets[0]["code"]})
    assert scanned.status_code == 200, scanned.text
    assert scanned.json()["result"] == "checked_in"
    assert client.post(f"{url}/scan", headers=agency, json={"code": tickets[0]["code"]}).json()["result"] == "already_checked_in"
    assert client.get(f"/api/v1/reservations/{reservation_id}/passes", headers=traveler).json()["participants"][0]["checked_in_at"]
    summary = client.get(url, headers=agency).json()
    assert (summary["total"], summary["checked_in"], summary["not_checked_in"]) == (2, 1, 1)
    assert client.get(f"{url}?attendance=not_checked_in", headers=agency).json()["filtered_total"] == 1
    assert client.get(f"{url}?query=%25", headers=agency).json()["filtered_total"] == 0
    participant_id = tickets[0]["participant_id"]
    assert client.post(f"{url}/participants/{participant_id}/undo", headers=agency, json={"reason": "Correction"}).json()["result"] == "undone"
    assert client.post(f"{url}/participants/{participant_id}", headers=agency).json()["result"] == "checked_in"
    assert client.post(f"{url}/end", headers=agency).json()["state"] == "ended"
    assert client.post(f"{url}/scan", headers=agency, json={"code": tickets[1]["code"]}).status_code == 409
    assert client.post(f"{url}/start", headers=agency).json()["state"] == "open"
    other_trip_id, _ = publish_trip_with_form(client, agency)
    other_url = f"/api/v1/agency/trips/{other_trip_id}/check-in"
    assert client.post(f"{other_url}/start", headers=agency).status_code == 200
    assert client.post(f"{other_url}/scan", headers=agency, json={"code": tickets[0]["code"]}).status_code == 422


def _confirmed_passes(client, trip_id, form, owner, traveler, count=1):
    reservation = client.post(
        f"/api/v1/trips/{trip_id}/reservations",
        headers=traveler,
        json=reservation_payload(
            form, participants=[{"full_name": f"Fixture person {i}"} for i in range(count)]
        ),
    )
    assert reservation.status_code == 201, reservation.text
    reservation_id = reservation.json()["id"]
    url = f"/api/v1/agency/reservations/{reservation_id}/decision"
    assert client.post(url, headers=owner, json={"decision": "confirm"}).status_code == 200
    tickets = client.get(f"/api/v1/reservations/{reservation_id}/passes", headers=traveler)
    return reservation_id, tickets.json()["participants"]


def _offline_operation(roster, ticket):
    snapshot = roster["snapshot"]
    code = ticket["code"]
    return {
        "snapshot": snapshot,
        "operation_id": str(uuid4()),
        "pass_id": code.split(".")[1],
        "proof": hashlib.sha256(f"{snapshot}:{code}".encode()).hexdigest(),
    }


def test_offline_roster_covers_all_pages_and_retry_cannot_reverse_live_undo(client):
    owner, traveler, other = agency_token(client), traveler_token(client), agency_token(client)
    trip, form = publish_trip_with_form(
        client, owner, capacity=60, allow_companions=True, max_participants_per_reservation=60,
    )
    _, tickets = _confirmed_passes(client, trip, form, owner, traveler, 52)
    checkin = f"/api/v1/agency/trips/{trip}/check-in"
    prepare = f"{checkin}/offline-roster"
    synchronize = f"{checkin}/offline-sync"
    assert client.get(prepare, headers=owner).status_code == 409
    assert client.post(f"{checkin}/start", headers=owner).status_code == 200
    assert len(client.get(checkin, headers=owner).json()["items"]) == 50
    assert len(client.get(f"{checkin}?offset=50", headers=owner).json()["items"]) == 2
    assert client.get(prepare, headers=other).status_code == 404
    assert client.get(prepare, headers=traveler).status_code == 403
    loaded = client.get(prepare, headers=owner)
    roster = loaded.json()
    assert loaded.headers["cache-control"] == "no-store"
    assert len(roster["tickets"]) == 52
    assert "Fixture person" not in loaded.text and "SP1." not in loaded.text
    assert {frozenset(item) for item in roster["tickets"]} == {frozenset(("fingerprint", "checked_in"))}
    authenticated = {"Authorization": f"Bearer {roster['snapshot']}"}
    assert client.get(prepare, headers=authenticated).status_code == 401
    operation = _offline_operation(roster, tickets[-1])
    fingerprint = hashlib.sha256(operation["proof"].encode()).hexdigest()
    assert {"fingerprint": fingerprint, "checked_in": False} in roster["tickets"]
    rejected = client.post(synchronize, headers=owner, json={**operation, "proof": fingerprint})
    assert rejected.json()["result"] == "ticket_inactive"
    assert client.post(synchronize, headers=other, json=operation).status_code == 404
    assert client.post(synchronize, headers=owner, json=operation).json()["result"] == "checked_in"
    duplicate = {**operation, "operation_id": str(uuid4())}
    assert client.post(synchronize, headers=owner, json=duplicate).json()["result"] == "already_checked_in"
    participant = tickets[-1]["participant_id"]
    assert client.post(f"{checkin}/participants/{participant}/undo", headers=owner, json={}).status_code == 200
    assert client.post(synchronize, headers=owner, json=operation).json()["result"] == "checked_in"
    assert client.post(synchronize, headers=owner, json={**duplicate, "operation_id": str(uuid4())}).json()["result"] == "attendance_changed"
    assert client.get(checkin, headers=owner).json()["checked_in"] == 0
    with client.app.state.test_session_factory() as session:
        actions = list(session.scalars(
            select(CheckinEvent.action).where(CheckinEvent.participant_id == UUID(participant))
        ))
        assert sorted(actions) == ["checked_in", "undone"]


def test_offline_sync_rechecks_session_and_reservation_state(client, monkeypatch):
    owner, traveler = agency_token(client), traveler_token(client)
    trip, form = publish_trip_with_form(client, owner)
    reservation, tickets = _confirmed_passes(client, trip, form, owner, traveler)
    other_trip, _ = publish_trip_with_form(client, owner)
    path = f"/api/v1/agency/trips/{trip}/check-in"
    other = f"/api/v1/agency/trips/{other_trip}/check-in"
    for target in [path, other]:
        assert client.post(f"{target}/start", headers=owner).status_code == 200
    roster = client.get(f"{path}/offline-roster", headers=owner).json()
    operation = _offline_operation(roster, tickets[0])
    assert client.post(f"{other}/offline-sync", headers=owner, json=operation).json()["result"] == "invalid_snapshot"
    wrong_trip = _offline_operation(client.get(f"{other}/offline-roster", headers=owner).json(), tickets[0])
    assert client.post(f"{other}/offline-sync", headers=owner, json=wrong_trip).json()["result"] == "ticket_inactive"
    assert client.post(f"{path}/end", headers=owner).status_code == 200
    assert client.post(f"{path}/offline-sync", headers=owner, json=operation).json()["result"] == "session_closed"
    assert client.post(f"{path}/start", headers=owner).status_code == 200
    assert client.post(f"{path}/offline-sync", headers=owner, json=operation).json()["result"] == "session_closed"
    refreshed = _offline_operation(client.get(f"{path}/offline-roster", headers=owner).json(), tickets[0])
    assert client.post(f"/api/v1/reservations/{reservation}/withdraw", headers=traveler, json={}).status_code == 200
    assert client.post(f"{path}/offline-sync", headers=owner, json=refreshed).json()["result"] == "ticket_inactive"
    cancel_url = f"/api/v1/agency/reservations/{reservation}/decision"
    assert client.post(cancel_url, headers=owner, json={"decision": "approve_cancellation"}).status_code == 200
    assert client.post(f"{path}/offline-sync", headers=owner, json=refreshed).json()["result"] == "ticket_inactive"
    assert client.get(f"{path}/offline-roster", headers=owner).json()["tickets"] == []
    assert client.post(f"/api/v1/agency/trips/{trip}/cancel", headers=owner).status_code == 200
    assert client.post(f"{path}/offline-sync", headers=owner, json=refreshed).json()["result"] == "session_closed"
    monkeypatch.setenv("ADMIN_DASHBOARD_API_KEY", "local-dashboard-test-key")
    get_settings.cache_clear()
    assert client.post(
        f"/api/v1/admin/trips/{trip}/remove",
        headers={"X-Safra-Admin-Key": "local-dashboard-test-key"},
    ).status_code == 200
    assert client.post(f"{path}/offline-sync", headers=owner, json=refreshed).status_code == 404


def test_checkin_window_expires_at_trip_end_without_a_job():
    now = datetime.now(timezone.utc)
    trip = SimpleNamespace(status="published", ends_at=now - timedelta(seconds=1))
    session = SimpleNamespace(ended_at=None)
    assert CheckinService._state(trip, session, now) == "expired"
    trip.ends_at = now + timedelta(days=7)
    assert CheckinService._state(trip, None, now) == "not_started"
    assert CheckinService._state(trip, session, now) == "open"
    session.ended_at = now
    assert CheckinService._state(trip, session, now) == "ended"


def test_phone_form_answer_accepts_local_number_with_length_rule():
    field = SimpleNamespace(
        field_type="phone", options_json=[], validation_json={"max_length": 10}, label="Phone"
    )
    ReservationService._validate_value(field, "0555123456")
    with pytest.raises(AppError):
        ReservationService._validate_value(field, "055512345")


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
    assert body["trip"]["cover_image_url"].startswith("https://")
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


def test_published_details_replace_cover_and_commit_details_atomically(client, monkeypatch):
    owner, other, traveler = agency_token(client), agency_token(client), traveler_token(client)
    trip, form = publish_trip_with_form(client, owner)
    _confirmed_passes(client, trip, form, owner, traveler)
    path = f"/api/v1/agency/trips/{trip}/published-details"
    original = client.get(path, headers=owner).json()
    calls = []

    def upload(*_, **kwargs):
        calls.append(kwargs)
        if len(calls) == 1:
            raise RuntimeError("Synthetic upload failure")
        return {"width": 800, "height": 600, "format": "jpg"}

    monkeypatch.setattr("app.modules.files.service.cloudinary.uploader.upload", upload)

    def save(headers=owner, base=original, **changes):
        return client.post(
            f"{path}/cover",
            headers=headers,
            data={
                "replace_cover_id": base["cover"]["file_id"],
                "changes": json.dumps({"expected_revision": base["revision"], **changes}),
            },
            files={"image": ("new.jpg", b"fixture-image", "image/jpeg")},
        )

    assert save(headers=other, title="Unauthorized").status_code == 404
    assert save(headers=traveler, title="Unauthorized").status_code == 403
    assert calls == []
    assert save(title="Failed save keeps title").status_code == 502
    assert client.get(path, headers=owner).json() == original

    checkin = f"/api/v1/agency/trips/{trip}/check-in"
    assert client.post(f"{checkin}/start", headers=owner).status_code == 200
    invalid = save(departure_location="New station")
    assert invalid.status_code == 409
    assert invalid.json()["error"]["code"] == "TRIP_CHECKIN_STARTED"
    assert len(calls) == 1
    saved = save(title="Updated expedition")
    assert saved.status_code == 200, saved.text
    changed = saved.json()
    assert changed["operations_locked"]
    assert changed["revision"] != original["revision"]
    assert changed["cover"] != original["cover"]
    assert changed["trip"]["title"] == "Updated expedition"
    assert save(title="Stale title").json()["error"]["code"] == "TRIP_REVISION_CONFLICT"
    assert len(calls) == 2

    cover_only = save(base=changed)
    assert cover_only.status_code == 200, cover_only.text
    cover_url = cover_only.json()["cover"]["url"]
    assert client.get("/api/v1/trips").json()["items"][0]["cover_image_url"] == cover_url
    assert client.get("/api/v1/agency/trips", headers=owner).json()[0]["cover_image_url"] == cover_url
    media = client.get(f"/api/v1/trips/{trip}").json()["media"]
    assert [item["url"] for item in media if item["is_cover"]] == [cover_url]
    with client.app.state.test_session_factory() as session:
        updates = list(session.scalars(
            select(Notification).where(
                Notification.related_trip_id == UUID(trip),
                Notification.notification_type == "trip_updated",
            )
        ))
        assert [notification.data_json["changed_fields"] for notification in updates] == [["title"]]


def test_revised_form_preserves_history_and_protects_documents(client, monkeypatch):
    from io import BytesIO

    agency = agency_token(client)
    traveler = traveler_token(client)
    trip, original = publish_trip_with_form(client, agency)
    bookings = f"/api/v1/trips/{trip}/reservations"
    forms = f"/api/v1/agency/trips/{trip}/registration-form"
    previous = client.post(
        bookings, headers=traveler, json=reservation_payload(original)
    ).json()
    changes = {
        "title": "Updated",
        "expected_revision": original["revision"],
        "fields": [
            {
                "field_key": "document",
                "field_type": "file",
                "label": "Travel document",
                "answer_scope": "booking",
                "is_required": True,
                "allowed_mime_types": ["application/pdf"],
            },
            {
                "field_key": "identity_name",
                "label": "Travel nickname",
                "field_type": "text",
                "sort_order": 1,
            },
            {
                "field_key": "optional_doc",
                "label": "Extra document",
                "field_type": "file",
                "answer_scope": "booking",
                "sort_order": 2,
            },
        ],
    }
    assert (
        client.put(
            forms + "/draft", headers=agency_token(client), json=changes
        ).status_code
        == 404
    )
    saved = client.put(forms + "/draft", headers=agency, json=changes).json()
    assert client.get(forms, headers=agency).json()["fields"] == saved["fields"]
    assert client.put(forms + "/draft", headers=agency, json=changes).status_code == 409
    changes["expected_revision"] = saved["revision"]
    revised = client.put(forms + "/draft", headers=agency, json=changes).json()
    assert revised["fields"][0]["id"] == saved["fields"][0]["id"]
    assert (
        client.post(
            forms + "/publish",
            headers=agency,
            params={"expected_revision": saved["revision"]},
        ).status_code
        == 409
    )
    form = client.post(
        forms + "/publish",
        headers=agency,
        params={"expected_revision": revised["revision"]},
    ).json()
    assert (
        client.get(f"/api/v1/trips/{trip}/registration-form").json()["id"] == form["id"]
    )
    rejected = client.post(
        f"/api/v1/agency/reservations/{previous['id']}/decision",
        headers=agency,
        json={"decision": "reject"},
    )
    assert rejected.status_code == 200, rejected.text
    stale = client.post(bookings, headers=traveler, json=reservation_payload(original))
    assert stale.status_code == 409
    assert stale.json()["error"]["code"] == "FORM_VERSION_INVALID"
    historical = client.get(
        "/api/v1/agency/reservations/" + previous["id"], headers=agency
    ).json()
    assert historical["form"] == previous["form"]
    assert historical["answers"] == previous["answers"]

    field = form["fields"][0]["id"]
    doc = b"%PDF-1.7 mock document"
    upload = {
        "purpose": "reservation_upload",
        "trip_id": trip,
        "field_id": field,
        "mime_type": "application/pdf",
        "size_bytes": len(doc),
        "original_filename": "travel.pdf",
        "idempotency_key": str(uuid4()),
    }
    upload["prevent_overwrite"] = True
    auth = client.post(
        "/api/v1/files/presign-upload", headers=traveler, json=upload
    ).json()
    assert auth["public_id"].endswith(".pdf")
    monkeypatch.setattr(
        "cloudinary.api.resource", lambda *a, **kw: {"asset_id": "stored-document"}
    )
    assert auth["delivery_type"] == "authenticated"
    completion = {
        **upload,
        "public_id": auth["public_id"],
        "resource_type": auth["resource_type"],
        "signature": auth["signature"],
        "upload_timestamp": auth["timestamp"],
    }
    complete = "/api/v1/files/complete-upload"

    def missing(*args, **kwargs):
        raise OSError("missing object")

    monkeypatch.setattr("app.modules.files.service.urlopen", missing)
    assert client.post(complete, headers=traveler, json=completion).status_code == 502
    monkeypatch.setattr(
        "app.modules.files.service.urlopen", lambda *a, **kw: BytesIO(b"wrong")
    )
    assert client.post(complete, headers=traveler, json=completion).status_code == 422
    monkeypatch.setattr(
        "app.modules.files.service.urlopen", lambda *a, **kw: BytesIO(doc)
    )
    file = client.post(complete, headers=traveler, json=completion).json()["file_id"]
    access = f"/api/v1/files/{file}/access"
    assert client.get(access, headers=agency).status_code == 403
    submission = {
        "form_version_id": form["id"],
        "participants": [{"full_name": "Traveler"}],
    }
    assert client.post(bookings, headers=traveler, json=submission).status_code == 422
    submission["booking_answers"] = [
        {"field_id": field, "file_ids": [file]},
        {"field_id": form["fields"][2]["id"], "file_ids": [file]},
    ]
    assert (
        client.post(bookings, headers=traveler, json=submission).json()["error"]["code"]
        == "FILE_FIELD_INVALID"
    )
    submission["booking_answers"].pop()
    assert (
        client.post(
            bookings, headers=traveler_token(client), json=submission
        ).status_code
        == 403
    )
    booked = client.post(bookings, headers=traveler, json=submission)
    assert booked.status_code == 201, booked.text
    detail = client.get(
        "/api/v1/agency/reservations/" + booked.json()["id"], headers=agency
    ).json()
    answer = detail["answers"][0]
    assert answer["field_id"] == field
    assert answer["files"] == [
        {
            "id": file,
            "filename": "travel.pdf",
            "mime_type": "application/pdf",
            "size_bytes": len(doc),
        }
    ]
    for actor in [agency, traveler]:
        response = client.get(access, headers=actor)
        assert response.status_code == 200
        assert "expires_at=" in response.json()["url"]
    assert client.get(access, headers=agency_token(client)).status_code == 403
    # Remove the answered question from the next version only.
    changes["fields"] = changes["fields"][1:]
    changes["expected_revision"] = form["revision"]
    draft = client.put(forms + "/draft", headers=agency, json=changes).json()
    assert (
        client.post(
            forms + "/publish",
            headers=agency,
            params={"expected_revision": draft["revision"]},
        ).status_code
        == 200
    )
    archived = client.get(
        "/api/v1/agency/reservations/" + booked.json()["id"], headers=agency
    ).json()
    assert archived["form"]["fields"][0]["label"] == "Travel document"
    assert archived["answers"] == detail["answers"]
    assert client.get(access, headers=agency).status_code == 200


def test_dashboard_totals_include_older_trips_and_companions(client):
    owner, traveler = agency_token(client), traveler_token(client)
    for i in range(11):
        trip_id, form = publish_trip_with_form(client, owner, allow_companions=True, max_participants_per_reservation=2)
        payload = reservation_payload(form, participants=[{"full_name": "Booker"}, {"full_name": "Companion"}])
        booking = client.post(f"/api/v1/trips/{trip_id}/reservations", headers=traveler, json=payload)
        assert booking.status_code == 201, booking.text
        if i == 0:
            result = client.post(f"/api/v1/agency/reservations/{booking.json()['id']}/decision",
                                 headers=owner, json={"decision": "confirm"})
            assert result.status_code == 200
    activity = client.get("/api/v1/agency/me/reservation-activity", headers=owner)
    assert activity.status_code == 200, activity.text
    assert activity.json()["pending"] == 10
    assert activity.json()["confirmed_seats"] == 2
    assert len(activity.json()["recent"]) == 5
    assert all("booker_user_id" not in item for item in activity.json()["recent"])


def test_finished_published_trip_rejects_reservation_writes_at_boundary(client, monkeypatch):
    owner, traveler = agency_token(client), traveler_token(client)
    trip_id, form = publish_trip_with_form(client, owner)
    payload = reservation_payload(form)
    booking = client.post(f"/api/v1/trips/{trip_id}/reservations", headers=traveler, json=payload)
    rid = booking.json()["id"]
    with app.state.test_session_factory() as db:
        end = db.get(Trip, UUID(trip_id)).ends_at.replace(tzinfo=timezone.utc)

    class Clock(datetime):
        @classmethod
        def now(cls, tz=None):
            return instant

    monkeypatch.setattr("app.modules.reservations.service.datetime", Clock)
    instant = end - timedelta(microseconds=1)
    assert client.patch(f"/api/v1/reservations/{rid}", headers=traveler, json=payload).status_code == 200
    for instant in [end, end + timedelta(seconds=1)]:
        assert client.patch(f"/api/v1/reservations/{rid}", headers=traveler, json=payload).status_code == 409
        assert client.post(f"/api/v1/reservations/{rid}/withdraw", headers=traveler, json={}).status_code == 409
        for decision in ["confirm", "waitlist", "reject", "approve_cancellation"]:
            result = client.post(f"/api/v1/agency/reservations/{rid}/decision", headers=owner, json={"decision": decision})
            assert result.status_code == 409, result.text
    assert client.get(f"/api/v1/reservations/{rid}", headers=traveler).json()["status"] == "pending_review"

def test_paid_checkout_reloads_stale_checkout_and_agency(client):
    from app.modules.billing import service as billing

    agency_token(client)
    factory = app.state.test_session_factory
    with factory() as writer, factory() as reader:
        agency = writer.scalars(select(AgencyProfile)).one()
        attempts = [AgencyPlanCheckout(id=uuid4(), agency_id=agency.id, amount_dzd=1000, period="monthly",
                                       chargily_checkout_id=str(uuid4()), status="pending") for _ in range(2)]
        writer.add_all(attempts)
        writer.commit()
        stale_agency = reader.get(AgencyProfile, agency.id)
        stale_attempts = [reader.get(AgencyPlanCheckout, item.id) for item in attempts]
        payments = [{"id": item.chargily_checkout_id, "livemode": False, "amount": 1000, "currency": "dzd",
                     "status": "paid", "metadata": {"attempt_id": str(item.id)}} for item in attempts]
        assert billing._apply_checkout(writer, attempts[0], payments[0])
        writer.commit()
        first_expiry = agency.plan_expires_at
        assert stale_attempts[0].status == "pending" and stale_agency.plan_tier == "simple"
        assert billing._apply_checkout(reader, stale_attempts[0], payments[0])
        assert billing._apply_checkout(reader, stale_attempts[1], payments[1])
        reader.commit()
        writer.refresh(agency)
        assert billing._utc(agency.plan_expires_at) == billing._add_period(billing._utc(first_expiry), "monthly")
