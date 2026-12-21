import os
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from pathlib import Path
from threading import Barrier, Event
from uuid import UUID, uuid4

import pytest
from alembic import command
from alembic.config import Config
from app.core.security import create_access_token
from app.db.models import AgencyProfile, User
from app.db.models_notifications import PushDevice
from app.db.models_reservations import Reservation, TripFormField, TripFormVersion
from app.db.models_trips import Trip
from app.db.session import get_db
from app.main import app
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, event, insert, text
from sqlalchemy.engine import make_url
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import sessionmaker

ROOT = Path(__file__).resolve().parents[3]
ACTIVE_INDEX = "uq_reservations_active_trip_booker"
KEY_INDEX = "uq_reservation_idempotency"
OLD_HEAD = "20261219_0010"
REVISION = "20261220_0011"
API = "/api/v1"
AUTHORS = ("agency_owner", "traveler", "traveler")


def local_engine(variable, name_prefix):
    value = os.getenv(variable)
    if not value:
        pytest.skip(f"Set {variable} to a disposable local PostgreSQL database")
    url = make_url(value)
    if (
        url.drivername != "postgresql+psycopg"
        or url.host not in {"127.0.0.1", "::1"}
        or not (url.database or "").startswith(name_prefix)
        or url.query
    ):
        pytest.fail(f"Use a loopback psycopg URL and a database named {name_prefix}*")
    return create_engine(url, connect_args={"connect_timeout": 5}, hide_parameters=True)


@pytest.fixture(scope="module")
def engine():
    instance = local_engine(
        "SAFRA_RESERVATION_TEST_POSTGRES_URL", "safra_reservation_test_api_"
    )
    try:
        yield instance
    finally:
        instance.dispose()


@pytest.fixture
def client(engine, monkeypatch):
    sessions = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_db():
        with sessions() as db:
            yield db

    monkeypatch.setitem(app.dependency_overrides, get_db, override_db)
    with TestClient(app) as client:
        yield client


@pytest.fixture(scope="module")
def accounts(engine):
    account_ids = tuple(uuid4() for _ in AUTHORS)
    agency, _, _ = account_ids
    with engine.begin() as conn:
        conn.execute(
            insert(User.__table__),
            [
                {"id": account, "account_type": role, "email": f"{account}@example.com"}
                for account, role in zip(account_ids, AUTHORS, strict=True)
            ],
        )
        agency_profile = seed_agency_profile(conn, agency)
        conn.execute(
            insert(PushDevice.__table__).values(
                user_id=agency, fcm_token=f"local-test-{uuid4()}", platform="android"
            )
        )
    return agency_profile, account_ids


def seed_agency_profile(conn, owner_id):
    agency = uuid4()
    conn.execute(
        insert(AgencyProfile.__table__).values(
            id=agency,
            owner_user_id=owner_id,
            agency_name="Safra Test Agency",
            contact_phone_e164="+213555123456",
        )
    )
    return agency


@dataclass(frozen=True)
class Booking:
    trip: UUID
    form: UUID
    field: UUID

    def payload(self, key=None, names=("Primary",)):
        data = {
            "form_version_id": str(self.form),
            "participants": [{"full_name": name} for name in names],
            "participant_answers": [
                {"participant_order": order, "field_id": str(self.field), "value": name}
                for order, name in enumerate(names, start=1)
            ],
        }
        if key is not None:
            data["idempotency_key"] = str(key)
        return data


def seed_booking(conn, agency, owner, *, capacity=4, allow_companions=True):
    booking = Booking(uuid4(), uuid4(), uuid4())
    now = datetime.now(UTC)
    conn.execute(
        insert(Trip.__table__).values(
            id=booking.trip,
            agency_id=agency,
            created_by_user_id=owner,
            title="Desert tour",
            description="Synthetic test trip",
            category_code="sahara",
            departure_wilaya_code="16",
            departure_city="Algiers",
            departure_location="Station",
            destination_wilaya_code="01",
            destination_city="Adrar",
            destination_location="Town",
            starts_at=now + timedelta(days=30),
            ends_at=now + timedelta(days=32),
            duration_days=3,
            price_per_person_dzd=1200,
            capacity=capacity,
            status="published",
            published_at=now,
            allow_companions=allow_companions,
            max_participants_per_reservation=2 if allow_companions else 1,
        )
    )
    conn.execute(
        insert(TripFormVersion.__table__).values(
            id=booking.form,
            trip_id=booking.trip,
            version_number=1,
            title="Booking form",
            version_status="published",
            is_current=True,
            created_by_user_id=owner,
            published_at=now,
        )
    )
    conn.execute(
        insert(TripFormField.__table__).values(
            id=booking.field,
            form_version_id=booking.form,
            field_key="name",
            label="Name",
            field_type="text",
            answer_scope="participant",
            is_required=True,
        )
    )
    return booking


@pytest.fixture
def booking(engine, accounts):
    agency, (owner, _, _) = accounts
    with engine.begin() as conn:
        return seed_booking(conn, agency, owner)


def headers(user):
    return {"Authorization": f"Bearer {create_access_token(user)}"}


def submit(client, booking, booker, key=None, *, names=("Primary",), **values):
    return client.post(
        f"{API}/trips/{booking.trip}/reservations",
        headers=headers(booker),
        json=booking.payload(key, names) | values,
    )


def created(response):
    assert response.status_code == 201, response.text
    return response.json()


def error(response, code, status=409):
    assert response.status_code == status, response.text
    data = response.json()["error"]
    assert data["code"] == code, data
    return data["details"]


def active_conflict(response, reservation_id, status):
    assert error(response, "ACTIVE_RESERVATION_EXISTS") == {
        "reservation_id": reservation_id,
        "status": status,
    }


def decide(client, reservation, agency, decision):
    response = client.post(
        f"{API}/agency/reservations/{reservation}/decision",
        headers=headers(agency),
        json={"decision": decision},
    )
    assert response.status_code == 200, response.text
    return response.json()["status"]


def withdraw(client, reservation, traveler):
    response = client.post(
        f"{API}/reservations/{reservation}/withdraw",
        headers=headers(traveler),
        json={},
    )
    assert response.status_code == 200, response.text
    return response.json()["status"]


def submission_counts(engine, trip):
    with engine.connect() as conn:
        return tuple(
            conn.execute(
                text("""
            WITH booking_rows AS (SELECT id FROM reservations WHERE trip_id = :trip),
                 notices AS (SELECT id FROM notifications WHERE related_trip_id = :trip
                             AND notification_type = 'reservation_submitted')
            SELECT
                (SELECT count(*) FROM booking_rows),
                (SELECT count(*) FROM reservation_participants WHERE reservation_id IN (SELECT id FROM booking_rows)),
                (SELECT count(*) FROM reservation_answers WHERE reservation_id IN (SELECT id FROM booking_rows)),
                (SELECT count(*) FROM reservation_status_history WHERE reservation_id IN (SELECT id FROM booking_rows)),
                (SELECT count(*) FROM notices),
                (SELECT count(*) FROM push_deliveries WHERE notification_id IN (SELECT id FROM notices) AND status = 'queued')
        """),
                {"trip": trip},
            ).one()
        )


def test_replay_preserves_current_reservation(client, engine, booking, accounts):
    _, (owner, traveler, _) = accounts
    key = uuid4()
    first = created(submit(client, booking, traveler, key))
    replay = created(submit(client, booking, traveler, key, names=("Changed",)))
    assert replay == first
    assert submission_counts(engine, booking.trip) == (1, 1, 1, 1, 1, 1)
    cancelled = client.post(
        f"{API}/agency/trips/{booking.trip}/cancel", headers=headers(owner)
    )
    assert cancelled.status_code == 200, cancelled.text
    assert created(submit(client, booking, traveler, key))["id"] == first["id"]
    error(submit(client, booking, traveler, uuid4()), "TRIP_CANCELLED")


@pytest.mark.parametrize(
    "status", ["pending_review", "confirmed", "waitlisted", "cancellation_requested"]
)
def test_active_status_rejects_fresh_and_omitted_keys(
    client, booking, accounts, status
):
    _, (owner, traveler, _) = accounts
    key = uuid4()
    original = created(submit(client, booking, traveler, key))["id"]
    if status in {"confirmed", "cancellation_requested"}:
        assert decide(client, original, owner, "confirm") == "confirmed"
    if status == "waitlisted":
        assert decide(client, original, owner, "waitlist") == status
    if status == "cancellation_requested":
        assert withdraw(client, original, traveler) == status
    for new_key in (uuid4(), None):
        active_conflict(submit(client, booking, traveler, new_key), original, status)
    active_conflict(
        submit(client, booking, traveler, uuid4(), form_version_id=str(uuid4())),
        original,
        status,
    )
    replay = created(submit(client, booking, traveler, key))
    assert (replay["id"], replay["status"]) == (original, status)


@pytest.mark.parametrize(
    "method",
    ["reject", "withdraw_pending", "withdraw_waitlisted", "approve", "agency_terminal"],
)
def test_rebook_after_terminal(client, engine, booking, accounts, method):
    _, (owner, traveler, _) = accounts
    key = uuid4()
    original = created(submit(client, booking, traveler, key))["id"]
    if method == "reject":
        terminal = decide(client, original, owner, "reject")
        assert terminal == "rejected"
    elif method == "agency_terminal":
        terminal = "cancelled_by_agency"
        with engine.begin() as conn:
            conn.execute(
                text("""
                UPDATE reservations SET status = 'cancelled_by_agency', cancelled_at = now()
                WHERE id = :id
            """),
                {"id": original},
            )
    else:
        if method == "withdraw_waitlisted":
            assert decide(client, original, owner, "waitlist") == "waitlisted"
        if method == "approve":
            assert decide(client, original, owner, "confirm") == "confirmed"
            assert withdraw(client, original, traveler) == "cancellation_requested"
            active_conflict(
                submit(client, booking, traveler, uuid4()),
                original,
                "cancellation_requested",
            )
            terminal = decide(client, original, owner, "approve_cancellation")
        else:
            terminal = withdraw(client, original, traveler)
        assert terminal == "cancelled_by_traveler"
    error(
        submit(client, booking, traveler, uuid4(), form_version_id=str(uuid4())),
        "FORM_VERSION_INVALID",
    )
    error(
        submit(client, booking, traveler, uuid4(), participant_answers=[]),
        "REQUIRED_ANSWER_MISSING",
        status=422,
    )
    fresh = created(submit(client, booking, traveler, uuid4()))
    assert fresh["id"] != original and fresh["status"] == "pending_review"
    replay = created(submit(client, booking, traveler, key))
    assert (replay["id"], replay["status"]) == (original, terminal)


def test_primary_and_companions_and_distinct_travelers(
    client, engine, booking, accounts
):
    _, (_, traveler, other) = accounts
    key = uuid4()
    group = created(
        submit(client, booking, traveler, key, names=("Primary", "Companion"))
    )
    assert group["seat_count"] == 2
    assert [item["is_primary"] for item in group["participants"]] == [True, False]
    assert created(submit(client, booking, other, key))["id"] != group["id"]
    assert submission_counts(engine, booking.trip) == (2, 3, 3, 2, 2, 2)


def test_rebooking_preserves_companion_limit_and_capacity(client, engine, accounts):
    agency, (owner, traveler, other) = accounts
    with engine.begin() as conn:
        limited = seed_booking(conn, agency, owner, capacity=1, allow_companions=False)
        group_trip = seed_booking(conn, agency, owner)
    for trip, names, code, status in (
        (limited, ("Primary", "Companion"), "COMPANIONS_NOT_ALLOWED", 403),
        (
            group_trip,
            ("Primary", "Companion", "Extra"),
            "PARTICIPANT_LIMIT_EXCEEDED",
            409,
        ),
    ):
        original = created(submit(client, trip, traveler, uuid4()))["id"]
        assert decide(client, original, owner, "reject") == "rejected"
        error(submit(client, trip, traveler, uuid4(), names=names), code, status)
    occupied = created(submit(client, limited, other))["id"]
    assert decide(client, occupied, owner, "confirm") == "confirmed"
    assert withdraw(client, occupied, other) == "cancellation_requested"
    error(submit(client, limited, traveler, uuid4()), "INSUFFICIENT_CAPACITY")
    active_conflict(
        submit(client, limited, other, uuid4()), occupied, "cancellation_requested"
    )
    assert (
        decide(client, occupied, owner, "approve_cancellation")
        == "cancelled_by_traveler"
    )
    created(submit(client, limited, traveler, uuid4()))


def concurrent_calls(engine, sql_matches, send, calls):
    barrier = Barrier(2)
    pids = set()

    def sync_requests(conn, cursor, statement, parameters, context, executemany):
        if sql_matches(statement):
            pids.add(conn.connection.driver_connection.info.backend_pid)
            barrier.wait(timeout=10)

    event.listen(engine, "before_cursor_execute", sync_requests)
    try:
        with ThreadPoolExecutor(max_workers=2) as pool:
            results = list(pool.map(send, calls))
    finally:
        event.remove(engine, "before_cursor_execute", sync_requests)
    assert len(pids) == 2
    return results


@pytest.mark.parametrize("kind", ["same_key", "different_keys", "omitted_keys"])
def test_concurrent_submissions(client, engine, booking, accounts, kind):
    _, (_, traveler, _) = accounts
    key = uuid4()
    keys = {
        "same_key": (key, key),
        "different_keys": (key, uuid4()),
        "omitted_keys": (None, None),
    }[kind]
    responses = concurrent_calls(
        engine,
        lambda sql: "FROM trips" in sql and "FOR UPDATE" in sql,
        lambda key: submit(client, booking, traveler, key),
        keys,
    )
    statuses = sorted(response.status_code for response in responses)
    assert statuses == ([201, 201] if kind == "same_key" else [201, 409])
    winner = next(
        created(response) for response in responses if response.status_code == 201
    )
    for response in responses:
        if response.status_code == 201:
            assert created(response)["id"] == winner["id"]
        else:
            active_conflict(response, winner["id"], "pending_review")
    assert submission_counts(engine, booking.trip) == (1, 1, 1, 1, 1, 1)


def test_concurrent_and_sequential_cross_trip_key_conflicts(
    client, engine, booking, accounts
):
    agency, (owner, traveler, _) = accounts
    with engine.begin() as conn:
        other_trip = seed_booking(conn, agency, owner)
    key = uuid4()
    trips = (booking, other_trip)
    responses = concurrent_calls(
        engine,
        lambda sql: sql.startswith("INSERT INTO reservations "),
        lambda trip: submit(client, trip, traveler, key),
        trips,
    )
    assert sorted(response.status_code for response in responses) == [201, 409]
    for trip, response in zip(trips, responses, strict=True):
        if response.status_code == 201:
            assert submission_counts(engine, trip.trip) == (1, 1, 1, 1, 1, 1)
        else:
            assert error(response, "IDEMPOTENCY_KEY_CONFLICT") == {}
            assert (
                error(submit(client, trip, traveler, key), "IDEMPOTENCY_KEY_CONFLICT")
                == {}
            )
            assert submission_counts(engine, trip.trip) == (0, 0, 0, 0, 0, 0)
            created(submit(client, trip, traveler, uuid4()))


@pytest.mark.parametrize("booking_first", [True, False])
def test_cancellation_approval_and_rebooking_order(
    client, engine, booking, accounts, booking_first
):
    _, (owner, traveler, _) = accounts
    original = created(submit(client, booking, traveler, uuid4()))["id"]
    assert decide(client, original, owner, "confirm") == "confirmed"
    assert withdraw(client, original, traveler) == "cancellation_requested"

    first_locked = Event()
    second_arrived = Event()
    bookings_sql = "FROM trips"
    approvals_sql = "FROM reservations JOIN trips"
    first_sql, second_sql = (
        (bookings_sql, approvals_sql)
        if booking_first
        else (approvals_sql, bookings_sql)
    )

    def wait_for_second(conn, cursor, statement, parameters, context, executemany):
        if first_sql in statement and "FOR UPDATE" in statement:
            first_locked.set()
            assert second_arrived.wait(timeout=10)

    def signal_second(conn, cursor, statement, parameters, context, executemany):
        if second_sql in statement and "FOR UPDATE" in statement:
            second_arrived.set()

    def rebook():
        return submit(client, booking, traveler, uuid4())

    def approve():
        return decide(client, original, owner, "approve_cancellation")

    event.listen(engine, "after_cursor_execute", wait_for_second)
    event.listen(engine, "before_cursor_execute", signal_second)
    try:
        with ThreadPoolExecutor(max_workers=2) as pool:
            first = pool.submit(rebook if booking_first else approve)
            assert first_locked.wait(timeout=10)
            second = pool.submit(approve if booking_first else rebook)
            first_result, second_result = first.result(), second.result()
    finally:
        event.remove(engine, "after_cursor_execute", wait_for_second)
        event.remove(engine, "before_cursor_execute", signal_second)

    if booking_first:
        active_conflict(first_result, original, "cancellation_requested")
        assert second_result == "cancelled_by_traveler"
        assert created(rebook())["id"] != original
    else:
        assert first_result == "cancelled_by_traveler"
        assert created(second_result)["id"] != original


def insert_reservation(conn, booking, traveler, status="pending_review"):
    identifier = uuid4()
    conn.execute(
        insert(Reservation.__table__).values(
            id=identifier,
            reference_code=identifier.hex,
            trip_id=booking.trip,
            booker_user_id=traveler,
            form_version_id=booking.form,
            seat_count=1,
            status=status,
        )
    )
    return identifier


def test_database_rejects_direct_insert_and_terminal_promotion(
    client, engine, booking, accounts
):
    _, (_, traveler, _) = accounts
    active = created(submit(client, booking, traveler))["id"]
    with engine.begin() as conn:
        terminal = insert_reservation(conn, booking, traveler, "rejected")
    with pytest.raises(IntegrityError) as caught, engine.begin() as conn:
        insert_reservation(conn, booking, traveler)
    assert caught.value.orig.diag.constraint_name == ACTIVE_INDEX

    with pytest.raises(IntegrityError) as caught, engine.begin() as conn:
        conn.execute(
            text("UPDATE reservations SET status = 'confirmed' WHERE id = :id"),
            {"id": terminal},
        )
    assert caught.value.orig.diag.constraint_name == ACTIVE_INDEX

    with engine.connect() as conn:
        assert dict(
            conn.execute(
                text("SELECT id, status FROM reservations WHERE trip_id = :trip"),
                {"trip": booking.trip},
            ).all()
        ) == {
            UUID(active): "pending_review",
            terminal: "rejected",
        }


@pytest.mark.parametrize("index_conflict", ["active", "same_key"])
def test_resolves_database_winner_after_rollback(
    client, engine, booking, accounts, index_conflict
):
    _, (owner, traveler, _) = accounts
    original = created(submit(client, booking, traveler))["id"]
    assert decide(client, original, owner, "reject") == "rejected"
    key = uuid4()

    def commit_competing_update(
        conn, cursor, statement, parameters, context, executemany
    ):
        if statement.startswith("INSERT INTO reservations "):
            # An independent writer updates the historical row after the API checks.
            with engine.begin() as writer:
                if index_conflict == "active":
                    writer.execute(
                        text(
                            "UPDATE reservations SET status = 'pending_review' WHERE id = :id"
                        ),
                        {"id": original},
                    )
                else:
                    writer.execute(
                        text(
                            "UPDATE reservations SET idempotency_key = :key WHERE id = :id"
                        ),
                        {"id": original, "key": key},
                    )

    event.listen(engine, "before_cursor_execute", commit_competing_update)
    try:
        response = submit(client, booking, traveler, key)
    finally:
        event.remove(engine, "before_cursor_execute", commit_competing_update)
    if index_conflict == "active":
        active_conflict(response, original, "pending_review")
    else:
        winner = created(response)
        assert (winner["id"], winner["status"]) == (original, "rejected")
    assert submission_counts(engine, booking.trip) == (1, 1, 1, 2, 1, 1)


def test_unrelated_integrity_error_keeps_normal_handling(
    client, engine, booking, accounts, monkeypatch
):
    _, (_, traveler, other) = accounts
    original = created(submit(client, booking, traveler))
    monkeypatch.setattr(
        "app.modules.reservations.service.ReservationService._reference_code",
        lambda self: original["reference_code"],
    )
    with pytest.raises(IntegrityError) as caught:
        submit(client, booking, other, uuid4())
    assert caught.value.orig.diag.constraint_name == "reservations_reference_code_key"
    with TestClient(app, raise_server_exceptions=False) as http:
        response = submit(http, booking, other, uuid4())
    assert response.status_code == 500
    assert response.text == "Internal Server Error"
    assert submission_counts(engine, booking.trip) == (1, 1, 1, 1, 1, 1)


def test_migration_is_atomic_and_reversible(monkeypatch):
    engine = local_engine(
        "SAFRA_RESERVATION_MIGRATION_TEST_POSTGRES_URL",
        "safra_reservation_test_migration_",
    )
    monkeypatch.setenv(
        "MIGRATION_DATABASE_URL", engine.url.render_as_string(hide_password=False)
    )
    config = Config(str(ROOT / "backend" / "alembic.ini"))
    audit = text(
        (ROOT / "database" / "audit_active_reservation_duplicates.sql").read_text()
    )

    def state():
        with engine.connect() as conn:
            revision = conn.scalar(text("SELECT version_num FROM alembic_version"))
            indexes = dict(
                conn.execute(
                    text("""
                SELECT indexname, indexdef FROM pg_indexes
                WHERE schemaname = 'public' AND tablename = 'reservations'
            """)
                ).all()
            )
            return revision, indexes

    try:
        command.upgrade(config, "head")
        revision, indexes = state()
        assert revision == REVISION
        assert "CREATE UNIQUE INDEX" in indexes[ACTIVE_INDEX]
        with engine.connect() as conn:
            assert conn.scalar(
                text("""
                SELECT indisvalid FROM pg_index WHERE indexrelid = to_regclass(:index)
            """),
                {"index": f"public.{ACTIVE_INDEX}"},
            )
        active_index_ddl = indexes.pop(ACTIVE_INDEX)
        assert KEY_INDEX in indexes

        command.downgrade(config, OLD_HEAD)
        assert state() == (OLD_HEAD, indexes)

        owner, traveler = uuid4(), uuid4()
        with engine.begin() as conn:
            conn.execute(
                insert(User.__table__),
                [
                    {
                        "id": owner,
                        "account_type": "agency_owner",
                        "email": f"{owner}@example.com",
                    },
                    {
                        "id": traveler,
                        "account_type": "traveler",
                        "email": f"{traveler}@example.com",
                    },
                ],
            )
            agency = seed_agency_profile(conn, owner)
            booking = seed_booking(conn, agency, owner)
            first = insert_reservation(conn, booking, traveler)
            second = insert_reservation(conn, booking, traveler, "confirmed")
            conn.execute(
                text("UPDATE trips SET status = 'cancelled' WHERE id = :id"),
                {"id": booking.trip},
            )

        def snapshot():
            with engine.connect() as conn:
                conn.exec_driver_sql("SET TRANSACTION READ ONLY")
                rows = (
                    conn.execute(
                        text("""
                    SELECT to_jsonb(r) FROM reservations r WHERE trip_id = :trip ORDER BY id
                """),
                        {"trip": booking.trip},
                    )
                    .scalars()
                    .all()
                )
                groups = conn.execute(audit).mappings().all()
                return rows, groups

        before = snapshot()
        matching = [group for group in before[1] if group["trip_id"] == booking.trip]
        assert len(matching) == 1 and matching[0]["active_count"] == 2
        assert {item["id"] for item in matching[0]["reservations"]} == {
            str(first),
            str(second),
        }
        with pytest.raises(IntegrityError) as caught:
            command.upgrade(config, "head")
        assert (
            caught.value.orig.diag.message_primary
            == "Cannot enforce active reservation uniqueness"
        )
        assert (
            "1 duplicate active groups contain 2 reservations"
            in caught.value.orig.diag.message_detail
        )
        assert (
            "audit_active_reservation_duplicates.sql"
            in caught.value.orig.diag.message_hint
        )
        assert snapshot() == before
        assert state() == (OLD_HEAD, indexes)

        # Only the disposable fixture is updated here. The revision performs no reconciliation.
        with engine.begin() as conn:
            conn.execute(
                text("UPDATE reservations SET status = 'rejected' WHERE id = :id"),
                {"id": first},
            )
        resolved = snapshot()
        assert resolved[1] == []
        assert len(resolved[0]) == 2
        command.upgrade(config, "head")
        assert state() == (REVISION, indexes | {ACTIVE_INDEX: active_index_ddl})
        assert snapshot() == resolved
    finally:
        engine.dispose()
