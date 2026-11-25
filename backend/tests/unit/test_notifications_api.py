from uuid import uuid4

from test_reservations_api import client, traveler_token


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
