from uuid import uuid4

from test_reservations_api import (
    agency_token,
    client,
    publish_trip_with_form,
    reservation_payload,
    traveler_token,
)


def submit(client, trip_id, form, traveler):
    response = client.post(
        f"/api/v1/trips/{trip_id}/reservations",
        headers=traveler,
        json=reservation_payload(form, key=str(uuid4())),
    )
    assert response.status_code == 201, response.text
    return response.json()


def test_only_confirmed_traveler_can_read_announcements(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)
    reservation = submit(client, trip_id, form, traveler)

    created = client.post(
        f"/api/v1/agency/trips/{trip_id}/announcements",
        headers=agency,
        json={"title": "Departure update", "body": "Meet at 05:00", "is_urgent": True},
    )
    assert created.status_code == 201, created.text

    denied = client.get(f"/api/v1/trips/{trip_id}/announcements", headers=traveler)
    assert denied.status_code == 403

    confirmed = client.post(
        f"/api/v1/agency/reservations/{reservation['id']}/decision",
        headers=agency,
        json={"decision": "confirm"},
    )
    assert confirmed.status_code == 200

    visible = client.get(f"/api/v1/trips/{trip_id}/announcements", headers=traveler)
    assert visible.status_code == 200, visible.text
    assert visible.json()[0]["title"] == "Departure update"


def test_publishing_announcement_notifies_confirmed_bookers(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)
    reservation = submit(client, trip_id, form, traveler)
    confirmed = client.post(
        f"/api/v1/agency/reservations/{reservation['id']}/decision",
        headers=agency,
        json={"decision": "confirm"},
    )
    assert confirmed.status_code == 200

    created = client.post(
        f"/api/v1/agency/trips/{trip_id}/announcements",
        headers=agency,
        json={"title": "Bus update", "body": "The bus leaves from Gate 2"},
    )
    assert created.status_code == 201, created.text
    alerts = client.get("/api/v1/me/notifications", headers=traveler).json()
    announcement_alert = next(item for item in alerts if item["notification_type"] == "trip_announcement")
    assert confirmed.json()["trip"]["agency_name"] in announcement_alert["title"]
    assert announcement_alert["body"] == "The bus leaves from Gate 2"


def test_other_agency_cannot_publish_for_trip(client):
    agency = agency_token(client)
    other = agency_token(client)
    trip_id, _ = publish_trip_with_form(client, agency)

    response = client.post(
        f"/api/v1/agency/trips/{trip_id}/announcements",
        headers=other,
        json={"title": "No access", "body": "Not allowed"},
    )
    assert response.status_code == 404
