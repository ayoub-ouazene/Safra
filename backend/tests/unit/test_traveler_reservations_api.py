from uuid import uuid4

from test_reservations_api import (
    agency_token,
    publish_trip_with_form,
    reservation_payload,
    traveler_token,
)
from test_reservations_api import (
    client as client,  # noqa: PLC0414 - expose the shared pytest fixture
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
    assert listed.json()[0]["status"] == "pending_review"
    assert listed.json()[0]["reference_code"] == reservation["reference_code"]
    assert listed.json()[0]["seat_count"] == reservation["seat_count"]

    detail = client.get(f"/api/v1/reservations/{reservation['id']}", headers=traveler)
    assert detail.status_code == 200
    assert detail.json()["id"] == reservation["id"]

    hidden = client.get(f"/api/v1/reservations/{reservation['id']}", headers=other)
    assert hidden.status_code == 404


def test_pending_edit_preserves_form_and_rejects_other_account(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)
    other = traveler_token(client)
    reservation = submit(client, trip_id, form, traveler)
    updated = reservation_payload(form, key=str(uuid4()))
    updated["participants"][0]["full_name"] = "Updated Traveler"
    updated["participant_answers"][0]["value"] = "Updated Traveler"
    denied = client.patch(f"/api/v1/reservations/{reservation['id']}", headers=other, json=updated)
    assert denied.status_code == 404
    response = client.patch(f"/api/v1/reservations/{reservation['id']}", headers=traveler, json=updated)
    assert response.status_code == 200, response.text
    assert response.json()["participants"][0]["full_name"] == "Updated Traveler"
    assert response.json()["answers"][0]["value"] == "Updated Traveler"
    wrong_form = {**updated, "form_version_id": str(uuid4())}
    assert client.patch(f"/api/v1/reservations/{reservation['id']}", headers=traveler, json=wrong_form).status_code == 422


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


def test_companion_seats_remain_occupied_until_owner_approves(client):
    owner, outsider = agency_token(client), agency_token(client)
    trip, form = publish_trip_with_form(
        client,
        owner,
        capacity=2,
        allow_companions=True,
        max_participants_per_reservation=2,
    )
    booker, other = traveler_token(client), traveler_token(client)
    group = reservation_payload(
        form,
        participants=[{"full_name": "Primary"}, {"full_name": "Companion"}],
        key=str(uuid4()),
    )
    booking = client.post(
        f"/api/v1/trips/{trip}/reservations", headers=booker, json=group
    ).json()["id"]
    waiting = submit(client, trip, form, other)["id"]

    def decide(key, action, headers=owner):
        return client.post(
            f"/api/v1/agency/reservations/{key}/decision",
            headers=headers,
            json={"decision": action},
        )

    assert decide(booking, "confirm").status_code == 200
    assert decide(waiting, "waitlist").status_code == 200
    assert (
        client.post(
            f"/api/v1/reservations/{booking}/withdraw", headers=booker, json={}
        ).status_code
        == 200
    )
    assert client.get(f"/api/v1/trips/{trip}").json()["available_seats"] == 0
    pending = client.get(
        f"/api/v1/agency/trips/{trip}/reservations",
        headers=owner,
        params={"reservation_status": "cancellation_requested"},
    )
    assert pending.status_code == 200
    assert [item["id"] for item in pending.json()] == [booking]
    roster_url = f"/api/v1/agency/trips/{trip}/participants"
    assert len(client.get(roster_url, headers=owner).json()) == 2
    assert decide(booking, "approve_cancellation", outsider).status_code == 404
    assert decide(booking, "approve_cancellation", booker).status_code == 403
    assert decide(booking, "reject").status_code == 409
    assert decide(waiting, "confirm").status_code == 409
    assert decide(booking, "approve_cancellation").status_code == 200
    assert decide(booking, "approve_cancellation").status_code == 409
    assert client.get(f"/api/v1/trips/{trip}").json()["available_seats"] == 2
    assert client.get(roster_url, headers=owner).json() == []
    details = client.get(f"/api/v1/reservations/{booking}", headers=booker).json()
    assert details["trip"]["agency_contact_phone_e164"] == "+213555123456"
    assert details["status"] == "cancelled_by_traveler"
    assert details["status_history"][-1]["from_status"] == "cancellation_requested"
    assert (
        client.get(f"/api/v1/reservations/{waiting}", headers=other).json()["status"]
        == "waitlisted"
    )
    assert any(
        n["notification_type"] == "reservation_cancelled_by_traveler"
        for n in client.get("/api/v1/me/notifications", headers=booker).json()
    )
    assert decide(waiting, "confirm").status_code == 200
    assert client.get(f"/api/v1/trips/{trip}").json()["available_seats"] == 1
