import os
from datetime import datetime, timedelta, timezone
from uuid import uuid4

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, select, text
from sqlalchemy.dialects.postgresql import ARRAY
from sqlalchemy.orm import Session, sessionmaker
from sqlalchemy import Text

from app.core.config import get_settings
from conftest import install_registration, register_verified
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, Base, User
from app.db.models_files import FileAsset
from app.db.models_trips import TripMedia
from app.db.models_reservations import TripFormField
from app.main import app


@pytest.fixture
def neon_client(monkeypatch):
    database_url = os.getenv("DATABASE_URL")
    if not database_url:
        pytest.skip("DATABASE_URL is required for Neon integration tests")
    if "pooler" in database_url:
        pytest.skip("Use the direct Neon connection for integration tests")

    engine = create_engine(database_url, pool_pre_ping=True, connect_args={"connect_timeout": 15})
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        with factory() as session:
            yield session

    monkeypatch.setenv("SECRET_KEY", os.environ.get("SECRET_KEY", "integration-test-secret"))
    get_settings.cache_clear()
    app.dependency_overrides[get_db] = override_get_db
    install_registration(app, factory)
    original_allowed_mime_types = TripFormField.__table__.c.allowed_mime_types.type
    TripFormField.__table__.c.allowed_mime_types.type = ARRAY(Text())
    with TestClient(app) as client:
        yield client, factory
    TripFormField.__table__.c.allowed_mime_types.type = original_allowed_mime_types
    app.dependency_overrides.clear()
    get_settings.cache_clear()
    engine.dispose()


def test_neon_mvp_reservation_announcement_notification_workflow(neon_client):
    client, factory = neon_client
    suffix = uuid4().hex[:12]
    agency_email = f"agency-{suffix}@example.com"
    traveler_email = f"traveler-{suffix}@example.com"
    other_email = f"other-{suffix}@example.com"
    trip_id = None
    user_ids: list[str] = []

    try:
        phone_suffix = f"{uuid4().int % 10000000:07d}"
        agency_response = register_verified(client, "agency", json={
            "email": agency_email,
            "password": "A-strong-test-password-123!",
            "agency_name": "Neon Integration Agency",
            "contact_phone_e164": f"+21355{phone_suffix}",
        })
        assert agency_response.status_code == 201, agency_response.text
        agency_token = agency_response.json()["access_token"]
        agency_headers = {"Authorization": f"Bearer {agency_token}"}

        traveler_response = register_verified(
            client, "traveler",
            json={
                "email": traveler_email,
                "password": "A-strong-test-password-123!",
                "first_name": "Neon Integration",
                "last_name": "Traveler",
                "phone_e164": f"+2135{uuid4().int % 100000000:08d}",
                "date_of_birth": "1998-03-12",
                "home_wilaya_code": "16",
            },
        )
        assert traveler_response.status_code == 201, traveler_response.text
        traveler_headers = {"Authorization": f"Bearer {traveler_response.json()['access_token']}"}

        other_response = register_verified(
            client, "traveler",
            json={
                "email": other_email,
                "password": "A-strong-test-password-123!",
                "first_name": "Other",
                "last_name": "Traveler",
                "phone_e164": f"+2135{uuid4().int % 100000000:08d}",
                "date_of_birth": "1998-03-12",
                "home_wilaya_code": "16",
            },
        )
        assert other_response.status_code == 201, other_response.text
        other_headers = {"Authorization": f"Bearer {other_response.json()['access_token']}"}

        starts = datetime.now(timezone.utc) + timedelta(days=60)
        trip_response = client.post("/api/v1/agency/trips", headers=agency_headers, json={
            "title": "Neon Integration Sahara Trip",
            "description": "End-to-end integration fixture.",
            "category_code": "sahara",
            "departure_wilaya_code": "16",
            "departure_city": "Algiers",
            "departure_location": "Test station",
            "destination_wilaya_code": "01",
            "destination_city": "Adrar",
            "destination_location": "Test destination",
            "starts_at": starts.isoformat(),
            "ends_at": (starts + timedelta(days=2)).isoformat(),
            "duration_days": 3,
            "price_per_person_dzd": "12000.00",
            "capacity": 2,
            "allow_companions": True,
            "max_participants_per_reservation": 2,
        })
        assert trip_response.status_code == 201, trip_response.text
        trip_id = trip_response.json()["id"]

        form_response = client.put(f"/api/v1/agency/trips/{trip_id}/registration-form/draft", headers=agency_headers, json={
            "title": "Traveler information",
            "fields": [{
                "field_key": "identity_name",
                "label": "Identity name",
                "field_type": "text",
                "answer_scope": "participant",
                "is_required": True,
            }],
        })
        assert form_response.status_code == 200, form_response.text
        form = form_response.json()
        form_publish = client.post(f"/api/v1/agency/trips/{trip_id}/registration-form/publish", headers=agency_headers)
        assert form_publish.status_code == 200, form_publish.text

        with factory() as session:
            agency_user = session.scalar(select(User).where(User.email == agency_email))
            assert agency_user is not None
            asset = FileAsset(
                id=uuid4(), uploaded_by_user_id=agency_user.id,
                storage_provider="cloudinary", bucket_name="safra-test",
                object_key=f"integration/{suffix}/cover", original_filename="cover.jpg",
                mime_type="image/jpeg", size_bytes=2048, purpose="trip_image",
                visibility="public", asset_status="active",
            )
            session.add(asset)
            session.flush()
            session.add(TripMedia(id=uuid4(), trip_id=trip_id, file_asset_id=asset.id, is_cover=True, sort_order=0))
            session.commit()
            user_ids.append(str(agency_user.id))

        published = client.post(f"/api/v1/agency/trips/{trip_id}/publish", headers=agency_headers)
        assert published.status_code == 200, published.text

        field_id = form["fields"][0]["id"]
        reservation_payload = {
            "form_version_id": form["id"],
            "participants": [{"full_name": "Neon Integration Traveler"}],
            "participant_answers": [{"participant_order": 1, "field_id": field_id, "value": "Neon Integration Traveler"}],
            "booking_answers": [],
            "idempotency_key": str(uuid4()),
        }
        submitted = client.post(f"/api/v1/trips/{trip_id}/reservations", headers=traveler_headers, json=reservation_payload)
        assert submitted.status_code == 201, submitted.text
        reservation = submitted.json()
        assert reservation["status"] == "pending_review"

        own_list = client.get("/api/v1/me/reservations", headers=traveler_headers)
        assert own_list.status_code == 200
        assert any(item["id"] == reservation["id"] for item in own_list.json())
        assert client.get(f"/api/v1/reservations/{reservation['id']}", headers=other_headers).status_code == 404

        agency_list = client.get(f"/api/v1/agency/trips/{trip_id}/reservations", headers=agency_headers)
        assert agency_list.status_code == 200
        assert agency_list.json()[0]["status"] == "pending_review"

        confirmed = client.post(f"/api/v1/agency/reservations/{reservation['id']}/decision", headers=agency_headers, json={"decision": "confirm"})
        assert confirmed.status_code == 200, confirmed.text
        assert confirmed.json()["status"] == "confirmed"

        announcement = client.post(f"/api/v1/agency/trips/{trip_id}/announcements", headers=agency_headers, json={
            "title": "Integration departure update", "body": "Meet at the test station.", "is_urgent": True,
        })
        assert announcement.status_code == 201, announcement.text
        announcements = client.get(f"/api/v1/trips/{trip_id}/announcements", headers=traveler_headers)
        assert announcements.status_code == 200
        assert announcements.json()[0]["title"] == "Integration departure update"

        notifications = client.get("/api/v1/me/notifications", headers=traveler_headers)
        assert notifications.status_code == 200
        assert any(item["related_trip_id"] == trip_id for item in notifications.json())
        notification_id = notifications.json()[0]["id"]
        assert client.patch(f"/api/v1/me/notifications/{notification_id}/read", headers=traveler_headers).status_code == 200

        device_token = f"integration-fcm-{suffix}"
        device = client.put("/api/v1/me/push-devices", headers=traveler_headers, json={
            "fcm_token": device_token, "platform": "android", "device_label": "Integration device",
        })
        assert device.status_code == 200, device.text
        assert client.delete(f"/api/v1/me/push-devices/{device.json()['id']}", headers=traveler_headers).status_code == 204

        cancellation = client.post(f"/api/v1/reservations/{reservation['id']}/withdraw", headers=traveler_headers, json={"reason": "Integration cleanup"})
        assert cancellation.status_code == 200
        assert cancellation.json()["status"] == "cancellation_requested"
        approved = client.post(f"/api/v1/agency/reservations/{reservation['id']}/decision", headers=agency_headers, json={"decision": "approve_cancellation"})
        assert approved.status_code == 200, approved.text
        assert approved.json()["status"] == "cancelled_by_traveler"
    finally:
        with factory() as session:
            agency_user = session.scalar(select(User).where(User.email == agency_email))
            if agency_user is not None:
                params = {"user_id": agency_user.id}
                session.execute(text("DELETE FROM notifications WHERE related_trip_id IN (SELECT id FROM trips WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id))"), params)
                session.execute(text("DELETE FROM reservation_status_history WHERE reservation_id IN (SELECT id FROM reservations WHERE trip_id IN (SELECT id FROM trips WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id)))"), params)
                session.execute(text("DELETE FROM reservation_answer_files WHERE answer_id IN (SELECT id FROM reservation_answers WHERE reservation_id IN (SELECT id FROM reservations WHERE trip_id IN (SELECT id FROM trips WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id))))"), params)
                session.execute(text("DELETE FROM reservation_answers WHERE reservation_id IN (SELECT id FROM reservations WHERE trip_id IN (SELECT id FROM trips WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id)))"), params)
                session.execute(text("DELETE FROM reservation_participants WHERE reservation_id IN (SELECT id FROM reservations WHERE trip_id IN (SELECT id FROM trips WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id)))"), params)
                session.execute(text("DELETE FROM reservations WHERE trip_id IN (SELECT id FROM trips WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id))"), params)
                session.execute(text("DELETE FROM trip_announcements WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id)"), params)
                session.execute(text("DELETE FROM trip_media WHERE trip_id IN (SELECT id FROM trips WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id))"), params)
                session.execute(text("DELETE FROM trip_form_fields WHERE form_version_id IN (SELECT id FROM trip_form_versions WHERE trip_id IN (SELECT id FROM trips WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id)))"), params)
                session.execute(text("DELETE FROM trip_form_versions WHERE trip_id IN (SELECT id FROM trips WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id))"), params)
                session.execute(text("DELETE FROM trips WHERE agency_id IN (SELECT id FROM agency_profiles WHERE owner_user_id = :user_id)"), params)
                session.execute(text("DELETE FROM agency_profiles WHERE owner_user_id = :user_id"), params)
                session.execute(text("DELETE FROM users WHERE id = :user_id"), params)
            for email in (traveler_email, other_email):
                session.execute(text("DELETE FROM notifications WHERE recipient_user_id IN (SELECT id FROM users WHERE email = :email)"), {"email": email})
                session.execute(text("DELETE FROM push_devices WHERE user_id IN (SELECT id FROM users WHERE email = :email)"), {"email": email})
                session.execute(text("DELETE FROM user_sessions WHERE user_id IN (SELECT id FROM users WHERE email = :email)"), {"email": email})
                session.execute(text("DELETE FROM users WHERE email = :email"), {"email": email})
            session.commit()
