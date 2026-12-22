from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4

from app.db.models import Notification, User
from app.db.models_reservations import Reservation
from app.db.models_trips import Trip
from app.main import app
from app.modules.memories import service as memories_service
from app.modules.memories import router as memories_router
from test_reservations_api import agency_token, client, publish_trip_with_form, traveler_token


def test_post_trip_memories_flow_and_access(client, monkeypatch):
    agency = agency_token(client)
    other_agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler_email = f"memories-{uuid4().hex[:8]}@example.com"
    traveler = traveler_token(client, email=traveler_email)
    outsider = traveler_token(client)
    url = "https://drive.google.com/drive/folders/abcdefghij123456"
    monkeypatch.setattr(memories_service, "check_public_access", lambda *args: "restricted_or_missing")
    monkeypatch.setattr(memories_router, "check_public_access", lambda *args: "restricted_or_missing")

    too_early = client.put(
        f"/api/v1/agency/trips/{trip_id}/memories",
        headers=agency, json={"folder_url": url},
    )
    assert too_early.status_code == 409

    with app.state.test_session_factory() as db:
        trip = db.get(Trip, UUID(trip_id))
        now = datetime.now(timezone.utc)
        trip.starts_at = now - timedelta(days=3)
        trip.ends_at = now - timedelta(days=1)
        booker = db.query(User).filter(User.email == traveler_email).one()
        db.add(Reservation(
            id=uuid4(), reference_code=f"MEM-{uuid4().hex[:12]}",
            trip_id=UUID(trip_id), booker_user_id=booker.id,
            form_version_id=UUID(form["id"]), seat_count=1,
            status="confirmed", submitted_at=now - timedelta(days=4),
        ))
        db.commit()

    denied = client.get(f"/api/v1/trips/{trip_id}/memories", headers=other_agency)
    assert denied.status_code == 403
    not_owned = client.put(
        f"/api/v1/agency/trips/{trip_id}/memories", headers=other_agency,
        json={"folder_url": url},
    )
    assert not_owned.status_code == 404

    checked = client.post(
        f"/api/v1/agency/trips/{trip_id}/memories/check-link",
        headers=agency, json={"folder_url": url},
    )
    assert checked.status_code == 200
    assert checked.json()["access_status"] == "restricted_or_missing"

    published = client.put(
        f"/api/v1/agency/trips/{trip_id}/memories",
        headers=agency, json={"folder_url": url, "message": "Our best moments"},
    )
    assert published.status_code == 200, published.text
    assert published.json()["trip_title"] == "Desert tour"
    assert published.json()["access_status"] == "restricted_or_missing"
    assert client.get(f"/api/v1/trips/{trip_id}/memories", headers=outsider).status_code == 403
    assert client.get(f"/api/v1/trips/{trip_id}/memories/photos", headers=outsider).status_code == 403
    assert client.get(f"/api/v1/trips/{trip_id}/memories/photos/photo123456/image", headers=outsider).status_code == 403
    assert client.get(f"/api/v1/trips/{trip_id}/memories", headers=traveler).json()["message"] == "Our best moments"
    assert client.get(f"/api/v1/trips/{trip_id}/memories/photos", headers=traveler).json()["gallery_available"] is False
    monkeypatch.setattr(memories_service.MemoriesService, "open_photo", lambda *args: ("image/jpeg", iter([b"full", b"size"])))
    original = client.get(f"/api/v1/trips/{trip_id}/memories/photos/photo123456/image", headers=traveler)
    assert original.status_code == 200
    assert original.content == b"fullsize"
    assert original.headers["content-type"].startswith("image/jpeg")

    edited = client.put(
        f"/api/v1/agency/trips/{trip_id}/memories", headers=agency,
        json={"folder_url": url, "message": "More photos added"},
    )
    assert edited.status_code == 200
    with app.state.test_session_factory() as db:
        notifications = db.query(Notification).filter(Notification.notification_type == "trip_memories").all()
        assert len(notifications) == 1
        assert notifications[0].recipient_user_id == booker.id
        assert "drive.google.com" not in str(notifications[0].data_json)

    removed = client.delete(f"/api/v1/agency/trips/{trip_id}/memories", headers=agency)
    assert removed.status_code == 204
    assert client.get(f"/api/v1/trips/{trip_id}/memories", headers=traveler).status_code == 404
