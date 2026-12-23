from datetime import date
from uuid import UUID, uuid4

from app.db.models import TravelerProfile
from app.db.models_files import FileAsset
from app.db.models_reservations import (
    Reservation, ReservationAnswer, ReservationParticipant, TripFormField, TripFormVersion,
)
from app.main import app

from test_reservations_api import (
    agency_token,
    create_trip,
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


def test_agency_sees_booker_photo_only_for_its_reservation(client):
    agency = agency_token(client)
    other_agency = agency_token(client)
    traveler = traveler_token(client)
    other_traveler = traveler_token(client)
    trip = create_trip(client, agency).json()
    agency_user_id = UUID(client.get('/api/v1/me', headers=agency).json()['user_id'])
    traveler_user_id = UUID(client.get('/api/v1/me', headers=traveler).json()['user_id'])
    avatar_id, form_id, reservation_id = uuid4(), uuid4(), uuid4()

    with app.state.test_session_factory() as db:
        db.add(FileAsset(
            id=avatar_id, uploaded_by_user_id=traveler_user_id,
            storage_provider='cloudinary', bucket_name='safra-test',
            object_key=f'avatar/{avatar_id}', original_filename='avatar.jpg',
            mime_type='image/jpeg', size_bytes=1024, purpose='traveler_avatar',
            visibility='private', asset_status='active',
        ))
        db.get(TravelerProfile, traveler_user_id).avatar_asset_id = avatar_id
        db.add(TripFormVersion(
            id=form_id, trip_id=UUID(trip['id']), version_number=1,
            title='Registration', version_status='draft', is_current=False,
            created_by_user_id=agency_user_id,
        ))
        db.add(Reservation(
            id=reservation_id, reference_code='PHOTO-TEST', trip_id=UUID(trip['id']),
            booker_user_id=traveler_user_id, form_version_id=form_id,
            seat_count=1, status='confirmed',
        ))
        db.add(ReservationParticipant(
            id=uuid4(), reservation_id=reservation_id, participant_order=1,
            is_primary=True, full_name='Test Traveler',
        ))
        db.commit()

    detail = client.get(f'/api/v1/agency/reservations/{reservation_id}', headers=agency)
    assert detail.status_code == 200, detail.text
    assert detail.json()['primary_avatar_asset_id'] == str(avatar_id)
    roster = client.get(f"/api/v1/agency/trips/{trip['id']}/participants", headers=agency)
    assert roster.status_code == 200, roster.text
    assert roster.json()[0]['avatar_asset_id'] == str(avatar_id)

    access_url = f'/api/v1/files/{avatar_id}/access'
    assert client.get(access_url, headers=agency).status_code == 200
    assert client.get(access_url, headers=other_agency).status_code == 403
    assert client.get(access_url, headers=other_traveler).status_code == 403


def test_agency_registration_details_include_only_form_answers_and_age(client):
    agency = agency_token(client)
    traveler = traveler_token(client)
    second_traveler = traveler_token(client)
    trip = create_trip(client, agency).json()
    agency_user_id = UUID(client.get('/api/v1/me', headers=agency).json()['user_id'])
    traveler_user_id = UUID(client.get('/api/v1/me', headers=traveler).json()['user_id'])
    second_traveler_user_id = UUID(client.get('/api/v1/me', headers=second_traveler).json()['user_id'])
    form_without_age, form_with_age = uuid4(), uuid4()
    first_reservation, second_reservation = uuid4(), uuid4()
    birth_field, second_person = uuid4(), uuid4()
    with app.state.test_session_factory() as db:
        for form_id, version in ((form_without_age, 1), (form_with_age, 2)):
            db.add(TripFormVersion(
                id=form_id, trip_id=UUID(trip['id']), version_number=version,
                title='Registration', version_status='draft', is_current=False,
                created_by_user_id=agency_user_id,
            ))
        db.add(TripFormField(
            id=birth_field, form_version_id=form_with_age, field_key='birth_date',
            label='Date of birth', field_type='date', answer_scope='participant',
            options_json=[], validation_json={}, allowed_mime_types=[], sort_order=0,
            is_active=True, is_required=True,
        ))
        for reservation_id, form_id, booker_user_id in (
            (first_reservation, form_without_age, traveler_user_id),
            (second_reservation, form_with_age, second_traveler_user_id),
        ):
            db.add(Reservation(
                id=reservation_id, reference_code=f'PRIV-{form_id.hex[:4]}',
                trip_id=UUID(trip['id']), booker_user_id=booker_user_id,
                form_version_id=form_id, seat_count=1, status='confirmed',
            ))
        db.add(ReservationParticipant(
            id=uuid4(), reservation_id=first_reservation, participant_order=1,
            is_primary=True, full_name='Requested Traveler', phone_e164='+213555123456',
            email='private@example.com', date_of_birth=date(2000, 7, 2),
        ))
        db.add(ReservationParticipant(
            id=second_person, reservation_id=second_reservation, participant_order=1,
            is_primary=True, full_name='Requested Traveler', phone_e164='+213555123456',
            email='private@example.com', date_of_birth=date(2000, 7, 2),
        ))
        db.add(ReservationAnswer(
            id=uuid4(), reservation_id=second_reservation, form_version_id=form_with_age,
            form_field_id=birth_field, participant_id=second_person,
            answer_value='2000-07-02',
        ))
        db.commit()

    detail = client.get(f'/api/v1/agency/reservations/{first_reservation}', headers=agency)
    assert detail.status_code == 200, detail.text
    participant = detail.json()["participants"][0]
    assert participant["full_name"] == "Requested Traveler"
    assert participant["phone_e164"] == "+213555123456"
    assert participant["email"] is None
    assert participant["date_of_birth"] is None
    assert not any(field["display_as_age"] for field in detail.json()["form"]["fields"])

    agency_detail = client.get(f'/api/v1/agency/reservations/{second_reservation}', headers=agency)
    assert agency_detail.status_code == 200, agency_detail.text
    assert next(
        field for field in agency_detail.json()["form"]["fields"] if field["id"] == str(birth_field)
    )["display_as_age"] is True
    expected_age = date.today().year - 2000 - ((date.today().month, date.today().day) < (7, 2))
    assert next(
        answer for answer in agency_detail.json()["answers"] if answer["field_id"] == str(birth_field)
    )["value"] == expected_age
    assert "2000-07-02" not in agency_detail.text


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
