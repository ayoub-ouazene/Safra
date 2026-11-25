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


def test_traveler_lists_and_reads_only_own_reservations(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)
    other = traveler_token(client)
    reservation = submit(client, trip_id, form, traveler)

    listed = client.get("/api/v1/me/reservations", headers=traveler)
    assert listed.status_code == 200, listed.text
    assert [item["id"] for item in listed.json()] == [reservation["id"]]

    detail = client.get(f"/api/v1/reservations/{reservation['id']}", headers=traveler)
    assert detail.status_code == 200
    assert detail.json()["id"] == reservation["id"]

    hidden = client.get(f"/api/v1/reservations/{reservation['id']}", headers=other)
    assert hidden.status_code == 404


def test_pending_withdrawal_is_immediate_and_terminal(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)
    reservation = submit(client, trip_id, form, traveler)

    withdrawn = client.post(
        f"/api/v1/reservations/{reservation['id']}/withdraw",
        headers=traveler,
        json={"reason": "Plans changed"},
    )
    assert withdrawn.status_code == 200, withdrawn.text
    assert withdrawn.json()["status"] == "cancelled_by_traveler"

    again = client.post(
        f"/api/v1/reservations/{reservation['id']}/withdraw",
        headers=traveler,
        json={},
    )
    assert again.status_code == 409


def test_confirmed_withdrawal_requires_agency_approval(client):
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

    requested = client.post(
        f"/api/v1/reservations/{reservation['id']}/withdraw",
        headers=traveler,
        json={"reason": "Medical issue"},
    )
    assert requested.status_code == 200, requested.text
    assert requested.json()["status"] == "cancellation_requested"

    approved = client.post(
        f"/api/v1/agency/reservations/{reservation['id']}/decision",
        headers=agency,
        json={"decision": "approve_cancellation"},
    )
    assert approved.status_code == 200
    assert approved.json()["status"] == "cancelled_by_traveler"
