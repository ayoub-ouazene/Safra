from datetime import UTC, datetime
from uuid import uuid4

import pytest
from alembic import command
from alembic.config import Config
from app.db.models import User
from app.db.models_reservations import (
    OfflineCheckinReceipt,
    ParticipantCheckin,
    Reservation,
    ReservationParticipant,
    TripCheckinSession,
)
from sqlalchemy import insert, text
from sqlalchemy.exc import IntegrityError
from test_reservation_uniqueness_postgres import (
    ROOT,
    local_engine,
    seed_agency_profile,
    seed_booking,
)

PREVIOUS = "20261224_0021"
REVISION = "20261224_0022"


def test_coordinate_migration_preserves_existing_rows(monkeypatch):
    engine = local_engine("SAFRA_TRIP_MAPS_MIGRATION_URL", "safra48_migration")
    with engine.connect() as conn:
        assert (
            conn.scalar(text("SELECT to_regclass('public.alembic_version')")) is None
        ), "Use an empty database for the trip-coordinate migration test"
    monkeypatch.setenv(
        "MIGRATION_DATABASE_URL", engine.url.render_as_string(hide_password=False)
    )
    config = Config(str(ROOT / "backend" / "alembic.ini"))
    command.upgrade(config, PREVIOUS)
    owner, traveler, reservation, participant = (uuid4() for _ in range(4))
    now = datetime.now(UTC)

    with engine.begin() as conn:
        conn.execute(
            insert(User.__table__),
            [
                {
                    "id": owner,
                    "email": "maps-owner@example.test",
                    "account_type": "agency_owner",
                },
                {
                    "id": traveler,
                    "email": "maps-traveler@example.test",
                    "account_type": "traveler",
                },
            ],
        )
        booking = seed_booking(conn, seed_agency_profile(conn, owner), owner)
        conn.execute(
            insert(Reservation.__table__).values(
                id=reservation,
                reference_code="MAPS-MIGRATION",
                trip_id=booking.trip,
                booker_user_id=traveler,
                form_version_id=booking.form,
                idempotency_key=uuid4(),
                status="confirmed",
                seat_count=1,
            )
        )
        conn.execute(
            insert(ReservationParticipant.__table__).values(
                id=participant,
                reservation_id=reservation,
                participant_order=1,
                is_primary=True,
                full_name="Amel Maps",
                linked_user_id=traveler,
            )
        )
        conn.execute(
            insert(TripCheckinSession.__table__).values(
                trip_id=booking.trip,
                started_at=now,
                started_by_user_id=owner,
            )
        )
        conn.execute(
            insert(ParticipantCheckin.__table__).values(
                trip_id=booking.trip,
                participant_id=participant,
                checked_in_at=now,
                checked_in_by_user_id=owner,
                method="manual",
            )
        )
        conn.execute(
            insert(OfflineCheckinReceipt.__table__).values(
                trip_id=booking.trip,
                operation_id=uuid4(),
                actor_user_id=owner,
                request_digest="0" * 64,
                result="accepted",
            )
        )

    def snapshot():
        with engine.connect() as conn:
            return {
                table: conn.scalars(
                    text(f"SELECT to_jsonb(t)::text FROM {table} t ORDER BY 1")
                ).all()
                for table in (
                    "users",
                    "agency_profiles",
                    "reservations",
                    "reservation_participants",
                    "trip_checkin_sessions",
                    "participant_checkins",
                    "offline_checkin_receipts",
                )
            } | {
                "trips": conn.scalars(
                    text("""
                    SELECT (to_jsonb(t) - ARRAY['departure_latitude', 'departure_longitude',
                        'destination_latitude', 'destination_longitude'])::text
                    FROM trips t ORDER BY 1
                """)
                ).all()
            }

    before = snapshot()
    command.upgrade(config, REVISION)
    assert snapshot() == before
    with engine.begin() as conn:
        assert conn.execute(
            text("SELECT departure_latitude, destination_longitude FROM trips")
        ).one() == (None, None)
        conn.execute(
            text("UPDATE trips SET departure_latitude = 0, departure_longitude = 180")
        )
    for values in (
        "departure_latitude = NULL",
        "departure_longitude = 'NaN'",
        "departure_latitude = 'Infinity'",
        "destination_latitude = 0, destination_longitude = 181",
    ):
        with pytest.raises(IntegrityError), engine.begin() as conn:
            conn.execute(text(f"UPDATE trips SET {values}"))
    command.downgrade(config, PREVIOUS)
    assert snapshot() == before
    with engine.connect() as conn:
        assert not conn.scalar(
            text("""
            SELECT count(*) FROM information_schema.columns WHERE table_name = 'trips'
            AND column_name IN ('departure_latitude', 'departure_longitude',
                'destination_latitude', 'destination_longitude')
        """)
        )
    command.upgrade(config, REVISION)
    assert snapshot() == before
    with engine.connect() as conn:
        assert conn.execute(
            text("SELECT departure_latitude, departure_longitude FROM trips")
        ).one() == (None, None)
    engine.dispose()
