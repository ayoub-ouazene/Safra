from uuid import uuid4

from sqlalchemy import select
from sqlalchemy.orm import sessionmaker

from app.core.config import get_settings
from app.core.dependencies import get_db
from app.db.models import Notification
from app.db.models_notifications import PushDelivery, PushDevice
from app.main import app
from app.modules.notifications.enqueue import add_notification
from app.modules.notifications import push_delivery
from app.modules.notifications import router as notifications_router

from test_reservations_api import agency_token, client, publish_trip_with_form, reservation_payload, traveler_token


def test_notification_inbox_read_and_read_all(client):
    traveler = traveler_token(client)
    unread = client.get("/api/v1/me/notifications?unread_only=true", headers=traveler)
    assert unread.status_code == 200
    assert unread.json() == []

    all_read = client.post("/api/v1/me/notifications/read-all", headers=traveler)
    assert all_read.status_code == 200
    assert all_read.json()["updated_count"] == 0


def test_push_device_registration_update_and_revoke(client):
    traveler = traveler_token(client)
    token = f"fcm-{uuid4()}"
    registered = client.put("/api/v1/me/push-devices", headers=traveler, json={
        "fcm_token": token, "platform": "android", "device_label": "Pixel",
    })
    assert registered.status_code == 200, registered.text
    device = registered.json()
    assert device["platform"] == "android"
    assert device["fcm_token"] == token
    assert device["revoked_at"] is None

    updated = client.put("/api/v1/me/push-devices", headers=traveler, json={
        "fcm_token": token, "platform": "ios", "device_label": "iPhone",
    })
    assert updated.status_code == 200
    assert updated.json()["id"] == device["id"]
    assert updated.json()["platform"] == "ios"

    revoked = client.delete(f"/api/v1/me/push-devices/{device['id']}", headers=traveler)
    assert revoked.status_code == 204


def test_push_token_cannot_be_claimed_by_another_user(client):
    first = traveler_token(client)
    second = traveler_token(client)
    token = f"fcm-{uuid4()}"
    assert client.put("/api/v1/me/push-devices", headers=first, json={"fcm_token": token, "platform": "android"}).status_code == 200

    conflict = client.put("/api/v1/me/push-devices", headers=second, json={"fcm_token": token, "platform": "android"})
    assert conflict.status_code == 409

    device_id = client.put("/api/v1/me/push-devices", headers=first, json={"fcm_token": token, "platform": "android"}).json()["id"]
    assert client.delete(f"/api/v1/me/push-devices/{device_id}", headers=first).status_code == 204
    reclaimed = client.put("/api/v1/me/push-devices", headers=second, json={"fcm_token": token, "platform": "android"})
    assert reclaimed.status_code == 200


def test_push_outbox_dispatches_to_registered_token(client, monkeypatch):
    traveler = traveler_token(client)
    token = f"fcm-{uuid4()}"
    response = client.put("/api/v1/me/push-devices", headers=traveler, json={
        "fcm_token": token, "platform": "android",
    })
    assert response.status_code == 200

    generator = app.dependency_overrides[get_db]()
    db = next(generator)
    try:
        device = db.scalar(select(PushDevice).where(PushDevice.fcm_token == token))
        notification = Notification(
            id=uuid4(), recipient_user_id=device.user_id, notification_type="reservation_status",
            title="Reservation confirmed", body="Your reservation is confirmed.", data_json={},
        )
        add_notification(db, notification)
        db.commit()
        notification_id = notification.id
        factory = sessionmaker(bind=db.get_bind(), autoflush=False, expire_on_commit=False)
    finally:
        generator.close()

    sent = []
    monkeypatch.setattr(push_delivery, "SessionLocal", factory)
    monkeypatch.setattr(push_delivery, "_firebase_app", lambda: object())
    monkeypatch.setattr(push_delivery.messaging, "send", lambda message, app: sent.append(message))

    assert push_delivery.dispatch_pending_notifications() == 1
    assert len(sent) == 1
    assert sent[0].token == token
    assert sent[0].data["notification_id"] == str(notification_id)
    assert sent[0].data["recipient_user_id"] == str(device.user_id)
    assert sent[0].android.notification.icon == "safra_notification_icon"
    assert sent[0].android.notification.color == "#147D6B"
    with factory() as verify:
        delivery = verify.scalar(select(PushDelivery).where(PushDelivery.notification_id == notification_id))
        assert delivery.status == "sent"
        assert delivery.attempts == 1
        assert verify.get(Notification, notification_id).push_status == "sent"


def test_push_preview_keeps_large_multibyte_announcement_deliverable():
    title = "إعلان مهم " * 40
    body = "تفاصيل الرحلة الطويلة " * 1000
    notification = Notification(
        id=uuid4(), recipient_user_id=uuid4(), notification_type="trip_announcement",
        title=title, body=body, data_json={},
    )
    device = PushDevice(id=uuid4(), user_id=notification.recipient_user_id, fcm_token="test-token", platform="android")

    message = push_delivery._message(notification, device)

    assert len(message.notification.title.encode("utf-8")) <= 256
    assert len(message.notification.body.encode("utf-8")) <= 1024
    assert message.notification.body.endswith("…")
    assert notification.title == title
    assert notification.body == body


def test_reservation_event_sends_push_without_changing_reservation_result(client, monkeypatch):
    agency = agency_token(client)
    token = f"fcm-{uuid4()}"
    registered = client.put("/api/v1/me/push-devices", headers=agency, json={
        "fcm_token": token, "platform": "android",
    })
    assert registered.status_code == 200
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)

    generator = app.dependency_overrides[get_db]()
    db = next(generator)
    try:
        factory = sessionmaker(bind=db.get_bind(), autoflush=False, expire_on_commit=False)
    finally:
        generator.close()
    sent = []
    monkeypatch.setattr(push_delivery, "SessionLocal", factory)
    monkeypatch.setattr(push_delivery, "_firebase_app", lambda: object())
    monkeypatch.setattr(push_delivery.messaging, "send", lambda message, app: sent.append(message))

    response = client.post(
        f"/api/v1/trips/{trip_id}/reservations", headers=traveler,
        json=reservation_payload(form),
    )
    assert response.status_code == 201, response.text
    assert response.json()["status"] == "pending_review"
    assert len(sent) == 1
    assert sent[0].token == token
    assert sent[0].data["reservation_id"] == response.json()["id"]
    assert "Test Traveler" in sent[0].notification.body
    assert response.json()["reference_code"] not in sent[0].notification.body


def test_push_dispatch_endpoint_requires_cron_secret(client, monkeypatch):
    path = "/api/v1/internal/push-dispatch"
    assert client.get(path).status_code == 401
    monkeypatch.setenv("CRON_SECRET", "test-cron-secret")
    get_settings.cache_clear()
    monkeypatch.setattr(notifications_router, "dispatch_pending_notifications", lambda limit: 2)
    assert client.get(path, headers={"Authorization": "Bearer wrong"}).status_code == 401
    response = client.get(path, headers={"Authorization": "Bearer test-cron-secret"})
    assert response.status_code == 200
    assert response.json() == {"processed": 2}
