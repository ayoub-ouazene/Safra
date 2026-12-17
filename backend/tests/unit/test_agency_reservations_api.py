from uuid import uuid4

from test_reservations_api import (
    agency_token,
    publish_trip_with_form,
    reservation_payload,
    traveler_token,
)
from test_reservations_api import client as client  # noqa: PLC0414 - re-export the pytest fixture


def submit(client, trip_id, form, traveler):
    response = client.post(
        f"/api/v1/trips/{trip_id}/reservations",
        headers=traveler,
        json=reservation_payload(form, key=str(uuid4())),
    )
    assert response.status_code == 201, response.text
    return response.json()


def test_agency_lists_and_decides_reservation(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)
    submitted = submit(client, trip_id, form, traveler)

    listed = client.get(f"/api/v1/agency/trips/{trip_id}/reservations", headers=agency)
    assert listed.status_code == 200, listed.text
    assert listed.json()[0]["id"] == submitted["id"]
    assert listed.json()[0]["status"] == "pending_review"
    assert listed.json()[0]["primary_name"] == submitted["participants"][0]["full_name"]
    assert listed.json()[0]["trip_title"] == submitted["trip"]["title"]

    decided = client.post(
        f"/api/v1/agency/reservations/{submitted['id']}/decision",
        headers=agency,
        json={"decision": "confirm"},
    )
    assert decided.status_code == 200, decided.text
    assert decided.json()["status"] == "confirmed"
    traveler_alerts = client.get("/api/v1/me/notifications", headers=traveler).json()
    decision_alert = next(item for item in traveler_alerts if item["notification_type"] == "reservation_confirmed")
    assert submitted["trip"]["agency_name"] in decision_alert["body"]
    assert submitted["reference_code"] not in decision_alert["body"]

    confirmed = client.get(
        f"/api/v1/agency/trips/{trip_id}/reservations?reservation_status=confirmed",
        headers=agency,
    )
    assert confirmed.status_code == 200
    assert len(confirmed.json()) == 1


def test_agency_can_waitlist_and_waitlist_is_fifo(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency, capacity=1)
    first = submit(client, trip_id, form, traveler_token(client))
    second = submit(client, trip_id, form, traveler_token(client))

    for reservation in (first, second):
        decided = client.post(
            f"/api/v1/agency/reservations/{reservation['id']}/decision",
            headers=agency,
            json={"decision": "waitlist"},
        )
        assert decided.status_code == 200, decided.text
        assert decided.json()["status"] == "waitlisted"

    waiting = client.get(f"/api/v1/agency/trips/{trip_id}/waiting-list", headers=agency)
    assert waiting.status_code == 200, waiting.text
    assert [row["id"] for row in waiting.json()] == [first["id"], second["id"]]


def test_agency_cannot_decide_another_agencys_reservation(client):
    agency = agency_token(client)
    other_agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    submitted = submit(client, trip_id, form, traveler_token(client))

    denied = client.post(
        f"/api/v1/agency/reservations/{submitted['id']}/decision",
        headers=other_agency,
        json={"decision": "reject", "reason": "Not our trip"},
    )
    assert denied.status_code == 404


def test_cancelled_trip_preserves_reservations_and_rejects_new_decisions(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    submitted = submit(client, trip_id, form, traveler_token(client))
    cancelled = client.post(f"/api/v1/agency/trips/{trip_id}/cancel", headers=agency)
    assert cancelled.status_code == 200, cancelled.text

    reservation_id = submitted["id"]
    decision = client.post(
        f"/api/v1/agency/reservations/{reservation_id}/decision",
        headers=agency,
        json={"decision": "confirm"},
    )
    assert decision.status_code == 409
    assert decision.json()["error"]["code"] == "TRIP_STATE_CONFLICT"
    reservations = client.get(f"/api/v1/agency/trips/{trip_id}/reservations", headers=agency)
    assert reservations.json()[0]["id"] == reservation_id
    assert reservations.json()[0]["status"] == "pending_review"


def test_confirmation_rechecks_capacity(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency, capacity=1)
    first = submit(client, trip_id, form, traveler_token(client))
    second = submit(client, trip_id, form, traveler_token(client))

    confirmed = client.post(
        f"/api/v1/agency/reservations/{first['id']}/decision",
        headers=agency,
        json={"decision": "confirm"},
    )
    assert confirmed.status_code == 200, confirmed.text

    rejected_by_capacity = client.post(
        f"/api/v1/agency/reservations/{second['id']}/decision",
        headers=agency,
        json={"decision": "confirm"},
    )
    assert rejected_by_capacity.status_code == 409
    assert rejected_by_capacity.json()["error"]["code"] == "INSUFFICIENT_CAPACITY"
