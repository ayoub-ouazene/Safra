from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta
from threading import Barrier
from uuid import UUID, uuid4

import pytest
from app.db.models import Notification, User
from app.db.models_notifications import PushDelivery, PushDevice
from app.db.models_reservations import ReservationParticipant
from app.db.models_trips import Trip
from app.modules.notifications import push_delivery
from app.modules.trips import published_updates
from sqlalchemy import insert, select, update
from sqlalchemy.orm import Session, sessionmaker
from test_reservation_uniqueness_postgres import (
    API,
    active_conflict,
    created,
    decide,
    error,
    headers,
    seed_agency_profile,
    seed_booking,
    submit,
    withdraw,
)

pytest_plugins = ("test_reservation_uniqueness_postgres",)


def path(trip):
    return f"{API}/agency/trips/{trip}/published-details"


def details(client, trip, owner):
    response = client.get(path(trip), headers=headers(owner))
    assert response.status_code == 200, response.text
    return response.json()


def edit(client, trip, owner, revision, **changes):
    return client.patch(
        path(trip),
        headers=headers(owner),
        json={"expected_revision": revision, **changes},
    )


def notices(db, trip):
    return list(
        db.scalars(
            select(Notification).where(
                Notification.related_trip_id == trip,
                Notification.notification_type == "trip_updated",
            )
        )
    )


def users(connection, count, *, role="traveler", verified=True, status="active"):
    ids = [uuid4() for _ in range(count)]
    connection.execute(
        insert(User),
        [
            {
                "id": value,
                "account_type": role,
                "account_status": status,
                "email": f"{value}@example.com",
                "email_verified_at": datetime.now(UTC) if verified else None,
            }
            for value in ids
        ],
    )
    return ids


def test_authorization_and_draft_editing(client, engine, booking, accounts):
    _, (owner, traveler, _) = accounts
    initial = details(client, booking.trip, owner)
    with engine.begin() as connection:
        (other,) = users(connection, 1, role="agency_owner")
        seed_agency_profile(connection, other)
    assert client.get(path(booking.trip)).status_code == 401
    assert (
        client.patch(
            path(booking.trip), json={"expected_revision": initial["revision"]}
        ).status_code
        == 401
    )
    assert client.get(path(booking.trip), headers=headers(traveler)).status_code == 403
    assert (
        edit(
            client, booking.trip, traveler, initial["revision"], title="Traveler"
        ).status_code
        == 403
    )
    error(client.get(path(booking.trip), headers=headers(other)), "TRIP_NOT_FOUND", 404)
    error(
        edit(client, booking.trip, other, initial["revision"], title="Other owner"),
        "TRIP_NOT_FOUND",
        404,
    )
    draft_path = f"{API}/agency/trips/{booking.trip}"
    assert (
        client.patch(
            draft_path, headers=headers(owner), json={"title": "Old path"}
        ).status_code
        == 409
    )
    with engine.begin() as connection:
        connection.execute(
            update(Trip).where(Trip.id == booking.trip).values(status="draft")
        )
    error(
        edit(client, booking.trip, owner, initial["revision"], title="Wrong path"),
        "TRIP_STATE_CONFLICT",
    )
    result = client.patch(
        draft_path, headers=headers(owner), json={"title": "Draft edit"}
    )
    assert result.status_code == 200, result.text
    assert result.json()["title"] == "Draft edit"


@pytest.mark.parametrize("status", ["cancelled", "completed", "archived", "started"])
def test_ineligible_trips(client, engine, booking, accounts, status):
    _, (owner, _, _) = accounts
    initial = details(client, booking.trip, owner)
    with engine.begin() as connection:
        values = (
            {"starts_at": datetime.now(UTC) - timedelta(days=1)}
            if status == "started"
            else {"status": status}
        )
        connection.execute(update(Trip).where(Trip.id == booking.trip).values(**values))
    error(client.get(path(booking.trip), headers=headers(owner)), "TRIP_STATE_CONFLICT")
    error(
        edit(client, booking.trip, owner, initial["revision"], title="Too late"),
        "TRIP_STATE_CONFLICT",
    )


def test_allowlist_and_schedule_validation(client, engine, booking, accounts):
    _, (owner, _, _) = accounts
    initial = details(client, booking.trip, owner)
    revision = initial["revision"]
    for field in (
        "price_per_person_dzd",
        "currency",
        "capacity",
        "allow_companions",
        "max_participants_per_reservation",
        "agency_id",
        "status",
        "form_version_id",
        "reservation_status",
        "participants",
        "answers",
        "duration_days",
        "created_by_user_id",
    ):
        error(
            edit(client, booking.trip, owner, revision, **{field: 1}),
            "REQUEST_VALIDATION_FAILED",
            422,
        )
    for changes in (
        {"title": None},
        {"departure_location": " "},
        {"departure_wilaya_code": "99"},
        {"starts_at": "2030-01-01T12:30:00"},
    ):
        error(
            edit(client, booking.trip, owner, revision, **changes),
            "REQUEST_VALIDATION_FAILED",
            422,
        )
    now = datetime.now(UTC)
    error(
        edit(client, booking.trip, owner, revision, starts_at=now.isoformat()),
        "TRIP_DATE_INVALID",
        422,
    )
    error(
        edit(client, booking.trip, owner, revision, ends_at=now.isoformat()),
        "TRIP_DATE_INVALID",
        422,
    )
    error(
        edit(
            client,
            booking.trip,
            owner,
            revision,
            ends_at=(now + timedelta(days=500)).isoformat(),
        ),
        "TRIP_DATE_INVALID",
        422,
    )
    assert details(client, booking.trip, owner) == initial
    day = (now + timedelta(days=40)).date()
    following = day + timedelta(days=1)
    changes = {
        "title": " Updated tour ",
        "description": "New description",
        "starts_at": f"{day}T23:45:00+01:00",
        "ends_at": f"{following}T00:15:00+01:00",
        "departure_wilaya_code": "31",
        "departure_city": "Oran",
        "departure_location": "New pickup",
        "destination_wilaya_code": "33",
        "destination_city": "Djanet",
        "destination_location": "New stop",
    }
    result = edit(client, booking.trip, owner, revision, **changes)
    assert result.status_code == 200, result.text
    trip = result.json()["trip"]
    assert trip["duration_days"] == 2
    for field, value in changes.items():
        if field in {"starts_at", "ends_at"}:
            assert datetime.fromisoformat(trip[field]) == datetime.fromisoformat(value)
            assert datetime.fromisoformat(trip[field]).utcoffset() == timedelta(0)
        else:
            assert trip[field] == value.strip()
    for field in (
        "price_per_person_dzd",
        "capacity",
        "allow_companions",
        "published_at",
        "status",
    ):
        assert trip[field] == initial["trip"][field]
    with Session(engine) as db:
        assert notices(db, booking.trip) == []


def test_recipient_deduplication_and_reservation_and_pass_preservation(
    client, engine, accounts
):
    agency, (owner, confirmed, pending) = accounts
    with engine.begin() as connection:
        booking = seed_booking(connection, agency, owner, capacity=10)
        (
            waitlisted,
            cancellation,
            rejected,
            cancelled,
            linked,
            unrelated,
        ) = users(connection, 6)
        (unverified,) = users(connection, 1, verified=False)
        (inactive,) = users(connection, 1, status="suspended")
    confirmed_id = created(
        submit(client, booking, confirmed, names=("Primary", "Companion"))
    )["id"]
    assert decide(client, confirmed_id, owner, "confirm") == "confirmed"
    pending_id = created(submit(client, booking, pending, names=("Pending", "Linked")))[
        "id"
    ]
    wait_id = created(
        submit(client, booking, waitlisted, names=("Waiting", "Unverified"))
    )["id"]
    assert decide(client, wait_id, owner, "waitlist") == "waitlisted"
    cancellation_id = created(
        submit(client, booking, cancellation, names=("Cancel request", "Inactive"))
    )["id"]
    assert decide(client, cancellation_id, owner, "confirm") == "confirmed"
    assert withdraw(client, cancellation_id, cancellation) == "cancellation_requested"
    rejected_id = created(submit(client, booking, rejected))["id"]
    assert decide(client, rejected_id, owner, "reject") == "rejected"
    cancelled_id = created(submit(client, booking, cancelled))["id"]
    assert withdraw(client, cancelled_id, cancelled) == "cancelled_by_traveler"
    with engine.begin() as connection:
        for reservation, account in (
            (confirmed_id, pending),
            (pending_id, linked),
            (wait_id, unverified),
            (cancellation_id, inactive),
        ):
            connection.execute(
                update(ReservationParticipant)
                .where(
                    ReservationParticipant.reservation_id == UUID(reservation),
                    ReservationParticipant.is_primary.is_(False),
                )
                .values(linked_user_id=account)
            )

    reservation_path = f"{API}/reservations/{confirmed_id}"
    before = client.get(reservation_path, headers=headers(confirmed)).json()
    passes = client.get(f"{reservation_path}/passes", headers=headers(confirmed)).json()
    initial = details(client, booking.trip, owner)
    change = {"title": "Djanet update", "departure_location": "Gate 4"}
    edited = edit(client, booking.trip, owner, initial["revision"], **change)
    assert edited.status_code == 200, edited.text
    assert edited.json()["revision"] != initial["revision"]
    repeated = edit(client, booking.trip, owner, initial["revision"], **change)
    assert repeated.json() == edited.json()
    assert (
        edit(client, booking.trip, owner, edited.json()["revision"]).json()
        == edited.json()
    )

    after = client.get(reservation_path, headers=headers(confirmed)).json()
    assert after["trip"]["title"] == "Djanet update"
    assert after["trip"]["departure_location"] == "Gate 4"
    assert {k: v for k, v in after.items() if k != "trip"} == {
        k: v for k, v in before.items() if k != "trip"
    }
    after_passes = client.get(
        f"{reservation_path}/passes", headers=headers(confirmed)
    ).json()
    assert after_passes["state"] == passes["state"] == "active"
    assert after_passes["participants"] == passes["participants"]
    active_conflict(submit(client, booking, confirmed), confirmed_id, "confirmed")
    with Session(engine) as db:
        rows = notices(db, booking.trip)
        assert len(rows) == 5
        assert {
            row.recipient_user_id: str(row.related_reservation_id)
            if row.related_reservation_id
            else None
            for row in rows
        } == {
            confirmed: confirmed_id,
            pending: pending_id,
            waitlisted: wait_id,
            cancellation: cancellation_id,
            linked: None,
        }
        assert unrelated not in {row.recipient_user_id for row in rows}
        for row in rows:
            assert row.data_json == {
                "trip_title": "Djanet update",
                "changed_fields": ["title", "departure_location"],
            }
            assert row.read_at is None
            assert "Companion" not in row.body


def test_checkin_locks_operations_even_after_closing(client, booking, accounts):
    _, (owner, _, _) = accounts
    initial = details(client, booking.trip, owner)
    checkin = f"{API}/agency/trips/{booking.trip}/check-in"
    for operation in ("start", "end"):
        result = client.post(f"{checkin}/{operation}", headers=headers(owner))
        assert result.status_code == 200, result.text
        assert details(client, booking.trip, owner)["operations_locked"]
        error(
            edit(
                client,
                booking.trip,
                owner,
                initial["revision"],
                departure_location="New gate",
            ),
            "TRIP_CHECKIN_STARTED",
        )
    result = edit(
        client, booking.trip, owner, initial["revision"], description="Bring water"
    )
    assert result.status_code == 200, result.text


def test_precise_locations_follow_published_edit_rules(
    client, engine, booking, accounts
):
    _, (owner, traveler, _) = accounts
    created(submit(client, booking, traveler))
    revision = details(client, booking.trip, owner)["revision"]
    points = {
        "departure_latitude": 36.75,
        "departure_longitude": 3.06,
        "destination_latitude": 27.87,
        "destination_longitude": -0.29,
    }
    assert edit(client, booking.trip, traveler, revision, **points).status_code == 403
    result = edit(client, booking.trip, owner, revision, **points)
    assert result.status_code == 200, result.text
    error(
        edit(
            client,
            booking.trip,
            owner,
            revision,
            departure_latitude=0,
            departure_longitude=0,
        ),
        "TRIP_REVISION_CONFLICT",
    )

    public = client.get(f"{API}/trips/{booking.trip}")
    assert public.status_code == 200, public.text
    assert {key: public.json()["trip"][key] for key in points} == points
    search = client.get(f"{API}/trips", params={"query": "Desert tour", "limit": 100})
    item = next(
        row["trip"]
        for row in search.json()["items"]
        if row["trip"]["id"] == str(booking.trip)
    )
    assert {key: item[key] for key in points} == points
    agency = client.get(f"{API}/agency/trips", headers=headers(owner))
    item = next(row for row in agency.json() if row["id"] == str(booking.trip))
    assert {key: item[key] for key in points} == points
    with Session(engine) as db:
        (notice,) = notices(db, booking.trip)
        assert set(notice.data_json["changed_fields"]) == points.keys()
        assert notice.body.count("precise departure location") == 1

    revision = result.json()["revision"]
    unrelated = edit(
        client, booking.trip, owner, revision, departure_location="New gate"
    )
    assert unrelated.status_code == 200, unrelated.text
    assert {key: unrelated.json()["trip"][key] for key in points} == points
    revision = unrelated.json()["revision"]
    clear = {"departure_latitude": None, "departure_longitude": None}
    removed = edit(client, booking.trip, owner, revision, **clear)
    assert removed.status_code == 200, removed.text
    assert {key: removed.json()["trip"][key] for key in points} == points | clear
    assert removed.json()["trip"]["departure_location"] == "New gate"

    checkin = client.post(
        f"{API}/agency/trips/{booking.trip}/check-in/start", headers=headers(owner)
    )
    assert checkin.status_code == 200, checkin.text
    error(
        edit(client, booking.trip, owner, removed.json()["revision"], **points),
        "TRIP_CHECKIN_STARTED",
    )


def test_competing_edits_have_one_winner(client, engine, booking, accounts):
    _, (owner, traveler, _) = accounts
    created(submit(client, booking, traveler))
    revision = details(client, booking.trip, owner)["revision"]
    simultaneous = Barrier(2, timeout=10)

    def change(title):
        simultaneous.wait()
        return edit(client, booking.trip, owner, revision, title=title)

    with ThreadPoolExecutor(max_workers=2) as executor:
        results = list(executor.map(change, ("First", "Second")))
    assert sorted(result.status_code for result in results) == [200, 409]
    error(
        next(result for result in results if result.status_code == 409),
        "TRIP_REVISION_CONFLICT",
    )
    winner = next(result for result in results if result.status_code == 200).json()[
        "trip"
    ]["title"]
    assert details(client, booking.trip, owner)["trip"]["title"] == winner
    with Session(engine) as db:
        assert [
            notice.data_json["trip_title"] for notice in notices(db, booking.trip)
        ] == [winner]


def test_concurrent_booking_reads_consistent_trip(client, engine, booking, accounts):
    _, (owner, traveler, _) = accounts
    revision = details(client, booking.trip, owner)["revision"]
    simultaneous = Barrier(2, timeout=10)

    def book():
        simultaneous.wait()
        return created(submit(client, booking, traveler))

    with ThreadPoolExecutor(max_workers=1) as executor:
        future = executor.submit(book)
        simultaneous.wait()
        result = edit(
            client, booking.trip, owner, revision, departure_location="New transit stop"
        )
        assert result.status_code == 200, result.text
        reservation = future.result(timeout=15)
    fresh = client.get(
        f"{API}/reservations/{reservation['id']}", headers=headers(traveler)
    ).json()
    assert fresh["trip"]["departure_location"] == "New transit stop"
    with Session(engine) as db:
        assert len(notices(db, booking.trip)) == int(
            reservation["trip"]["departure_location"] == "Station"
        )


def test_edit_and_cancellation_serialize(client, engine, booking, accounts):
    _, (owner, traveler, _) = accounts
    created(submit(client, booking, traveler))
    revision = details(client, booking.trip, owner)["revision"]
    simultaneous = Barrier(2, timeout=10)

    def cancel():
        simultaneous.wait()
        return client.post(
            f"{API}/agency/trips/{booking.trip}/cancel", headers=headers(owner)
        )

    with ThreadPoolExecutor(max_workers=1) as executor:
        future = executor.submit(cancel)
        simultaneous.wait()
        edited = edit(client, booking.trip, owner, revision, title="New trip title")
        cancelled = future.result(timeout=15)
    assert cancelled.status_code == 200, cancelled.text
    if edited.status_code != 200:
        error(edited, "TRIP_STATE_CONFLICT")
    with Session(engine) as db:
        assert db.get(Trip, booking.trip).status == "cancelled"
        assert len(notices(db, booking.trip)) == int(edited.status_code == 200)


def test_failed_transaction_rolls_back_trip_and_notices(
    client, engine, booking, accounts, monkeypatch
):
    _, (owner, traveler, _) = accounts
    created(submit(client, booking, traveler))
    initial = details(client, booking.trip, owner)
    original = published_updates.add_notification

    def fail_after_flush(db, notification):
        original(db, notification)
        db.flush()
        raise RuntimeError("simulated write failure")

    monkeypatch.setattr(published_updates, "add_notification", fail_after_flush)
    with pytest.raises(RuntimeError, match="simulated write failure"):
        edit(client, booking.trip, owner, initial["revision"], title="Rollback")
    assert details(client, booking.trip, owner) == initial
    with Session(engine) as db:
        assert notices(db, booking.trip) == []


def test_push_failure_and_retry_leave_one_inbox_notification(
    client, engine, booking, accounts, monkeypatch
):
    _, (owner, traveler, _) = accounts
    reservation = created(submit(client, booking, traveler))
    with engine.begin() as connection:
        connection.execute(
            insert(PushDevice).values(
                user_id=traveler, fcm_token=f"fake-{uuid4()}", platform="android"
            )
        )
    initial = details(client, booking.trip, owner)
    result = edit(
        client, booking.trip, owner, initial["revision"], title="New trip title"
    )
    assert result.status_code == 200, result.text
    sessions = sessionmaker(bind=engine)
    monkeypatch.setattr(push_delivery, "SessionLocal", sessions)
    sends = []

    def fake_send(message, *, app):
        sends.append(message.data)
        if len(sends) == 1:
            raise RuntimeError("temporary Firebase failure")

    monkeypatch.setattr(push_delivery.messaging, "send", fake_send)
    for attempt in (1, 2):
        # Claim only this fixture's delivery. Other tests may have queued jobs.
        with sessions.begin() as db:
            (notice,) = notices(db, booking.trip)
            delivery = db.scalar(
                select(PushDelivery).where(PushDelivery.notification_id == notice.id)
            )
            assert delivery.status == ("queued" if attempt == 1 else "failed")
            delivery.status = "sending"
            delivery.attempts = attempt
            delivery_id = delivery.id
        push_delivery._deliver(delivery_id, object())
        assert details(client, booking.trip, owner)["trip"]["title"] == "New trip title"
    with sessions() as db:
        (notice,) = notices(db, booking.trip)
        assert notice.push_status == "sent"
        assert notice.push_attempts == 2
        assert (
            sends[0]
            == sends[1]
            == {
                "notification_id": str(notice.id),
                "recipient_user_id": str(traveler),
                "type": "trip_updated",
                "trip_id": str(booking.trip),
                "reservation_id": reservation["id"],
            }
        )
