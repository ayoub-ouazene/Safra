from datetime import datetime, timedelta, timezone

from test_reservations_api import agency_token, publish_trip_with_form, reservation_payload, traveler_token
from test_reservations_api import client as client  # noqa: PLC0414

from app.modules.reservations.passes import validate_pass_code
from app.db.session import get_db


def test_each_confirmed_participant_has_a_stable_pass_and_cancellation_suspends_it(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency, allow_companions=True, max_participants_per_reservation=2)
    traveler = traveler_token(client)
    submitted = client.post(
        f"/api/v1/trips/{trip_id}/reservations",
        headers=traveler,
        json=reservation_payload(form, participants=[{"full_name": "Primary"}, {"full_name": "Companion"}]),
    ).json()
    path = f"/api/v1/reservations/{submitted['id']}/passes"
    assert client.get(path, headers=traveler).json()["state"] == "inactive"

    response = client.post(f"/api/v1/agency/reservations/{submitted['id']}/decision", headers=agency, json={"decision": "confirm"})
    assert response.status_code == 200, response.text
    first = client.get(path, headers=traveler)
    assert first.status_code == 200, first.text
    body = first.json()
    assert body["state"] == "active"
    codes = [person["code"] for person in body["participants"]]
    assert len(codes) == 2 and len(set(codes)) == 2
    assert all(code.startswith("SP1.") for code in codes)
    assert client.get(path, headers=traveler).json()["participants"] == body["participants"]
    assert client.get(path, headers=agency).status_code == 403
    assert client.get(path, headers=traveler_token(client)).status_code == 404

    withdrawn = client.post(f"/api/v1/reservations/{submitted['id']}/withdraw", headers=traveler, json={})
    assert withdrawn.status_code == 200, withdrawn.text
    suspended = client.get(path, headers=traveler).json()
    assert suspended["state"] == "suspended"
    assert all(person["code"] is None for person in suspended["participants"])
    session_generator = client.app.dependency_overrides[get_db]()
    try:
        assert validate_pass_code(next(session_generator), codes[0]) is None
    finally:
        session_generator.close()


def test_pass_signature_rejects_forgery_and_trip_end_expires_pass(client):
    agency = agency_token(client)
    trip_id, form = publish_trip_with_form(client, agency)
    traveler = traveler_token(client)
    submitted = client.post(f"/api/v1/trips/{trip_id}/reservations", headers=traveler, json=reservation_payload(form)).json()
    assert client.post(f"/api/v1/agency/reservations/{submitted['id']}/decision", headers=agency, json={"decision": "confirm"}).status_code == 200
    code = client.get(f"/api/v1/reservations/{submitted['id']}/passes", headers=traveler).json()["participants"][0]["code"]
    session_generator = client.app.dependency_overrides[get_db]()
    try:
        db = next(session_generator)
        assert validate_pass_code(db, code) is not None
        assert validate_pass_code(db, code[:-1] + ("a" if code[-1] != "a" else "b")) is None
        assert validate_pass_code(db, code, now=datetime.now(timezone.utc) + timedelta(days=3650)) is None
    finally:
        session_generator.close()

    cancelled = client.post(f"/api/v1/agency/trips/{trip_id}/cancel", headers=agency, json={"reason": "Weather"})
    assert cancelled.status_code == 200, cancelled.text
    assert client.get(f"/api/v1/reservations/{submitted['id']}/passes", headers=traveler).json()["state"] == "inactive"
    session_generator = client.app.dependency_overrides[get_db]()
    try:
        assert validate_pass_code(next(session_generator), code) is None
    finally:
        session_generator.close()
