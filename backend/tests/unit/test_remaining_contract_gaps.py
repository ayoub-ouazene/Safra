from uuid import uuid4

from test_reservations_api import agency_token, client, publish_trip_with_form, reservation_payload, traveler_token


def submit(client, trip_id, form, traveler):
    response = client.post(f"/api/v1/trips/{trip_id}/reservations", headers=traveler, json=reservation_payload(form, key=str(uuid4())))
    assert response.status_code == 201, response.text
    return response.json()


def test_agency_can_update_profile(client):
    agency = agency_token(client)
    updated = client.patch("/api/v1/agency/me", headers=agency, json={
        "agency_name": "Updated Agency", "city": "Oran", "description": "Updated description",
    })
    assert updated.status_code == 200, updated.text
    assert updated.json()["agency_name"] == "Updated Agency"
    assert updated.json()["city"] == "Oran"
    read_back = client.get("/api/v1/agency/me", headers=agency)
    assert read_back.json()["description"] == "Updated description"


def test_agency_reads_confirmed_participant_roster(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency, allow_companions=True, max_participants_per_reservation=2)
    traveler = traveler_token(client)
    reservation = submit(client, trip_id, form, traveler)
    assert client.post(f"/api/v1/agency/reservations/{reservation['id']}/decision", headers=agency, json={"decision": "confirm"}).status_code == 200

    roster = client.get(f"/api/v1/agency/trips/{trip_id}/participants", headers=agency)
    assert roster.status_code == 200, roster.text
    assert len(roster.json()) == 1
    assert roster.json()[0]["reservation_id"] == reservation["id"]


def test_trip_cancellation_notifies_active_reservation_booker(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)
    reservation = submit(client, trip_id, form, traveler)
    assert client.post(f"/api/v1/agency/reservations/{reservation['id']}/decision", headers=agency, json={"decision": "confirm"}).status_code == 200

    cancelled = client.post(f"/api/v1/agency/trips/{trip_id}/cancel", headers=agency)
    assert cancelled.status_code == 200
    notifications = client.get("/api/v1/me/notifications", headers=traveler)
    assert notifications.status_code == 200
    assert any(item["notification_type"] == "trip_cancelled" for item in notifications.json())
