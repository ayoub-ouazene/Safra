import os
from pathlib import Path

import pytest
from alembic.script import ScriptDirectory
from sqlalchemy import create_engine, text
from sqlalchemy.engine import make_url

EXPECTED_PUBLIC_TABLES = {
    # Initial MVP, 20261124_0001.
    "agency_profiles",
    "file_assets",
    "notifications",
    "password_reset_tokens",
    "push_devices",
    "reservation_answer_files",
    "reservation_answers",
    "reservation_participants",
    "reservation_status_history",
    "reservations",
    "traveler_profiles",
    "trip_announcements",
    "trip_form_fields",
    "trip_form_versions",
    "trip_media",
    "trips",
    "user_sessions",
    "users",
    # FCM delivery, 20261207_0006.
    "push_deliveries",
    # Google identity, 20261215_0007.
    "auth_identities",
    # Email OTP, 20261217_0007.
    "email_otp_challenges",
    "email_otp_rate_buckets",
    # Pending registration, 20261218_0008.
    "pending_registrations",
}


def test_database_connection_and_migrated_schema() -> None:
    database_url = os.getenv("DATABASE_URL")
    if not database_url:
        pytest.skip("DATABASE_URL is required for the PostgreSQL schema smoke test")

    expected_database = make_url(database_url).database
    assert expected_database, "DATABASE_URL must name the database being checked"
    migrations = Path(__file__).resolve().parents[2] / "alembic"
    expected_heads = set(ScriptDirectory(str(migrations)).get_heads())
    engine = create_engine(
        database_url, pool_pre_ping=True, connect_args={"connect_timeout": 15}
    )
    try:
        with engine.connect() as connection:
            assert (
                connection.execute(text("SELECT current_database()")).scalar_one()
                == expected_database
            )
            actual_heads = set(
                connection.execute(
                    text("SELECT version_num FROM public.alembic_version")
                ).scalars()
            )
            assert actual_heads == expected_heads
            public_objects = dict(
                connection.execute(
                    text("""
                        SELECT table_name, table_type
                        FROM information_schema.tables
                        WHERE table_schema = 'public'
                          AND table_name <> 'alembic_version'
                    """)
                ).all()
            )
            assert public_objects == {
                name: "BASE TABLE" for name in EXPECTED_PUBLIC_TABLES
            }
            constraint = connection.execute(
                text("""
                    SELECT pg_get_constraintdef(oid)
                    FROM pg_constraint
                    WHERE conrelid = 'public.reservations'::regclass
                      AND conname = 'reservations_status_check'
                      AND contype = 'c'
                      AND convalidated
                """)
            ).scalar_one()
            assert "cancellation_requested" in constraint
    finally:
        engine.dispose()
