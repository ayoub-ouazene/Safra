import os

import pytest
from sqlalchemy import create_engine, text


def test_database_connection_and_migrated_schema() -> None:
    database_url = os.getenv("DATABASE_URL")
    if not database_url:
        pytest.skip("DATABASE_URL is required for the live PostgreSQL integration check")

    engine = create_engine(database_url, pool_pre_ping=True, connect_args={"connect_timeout": 15})
    try:
        with engine.connect() as connection:
            assert connection.execute(text("select current_database()")).scalar() == "neondb"
            tables = set(
                connection.execute(
                    text("select table_name from information_schema.tables where table_schema='public' and table_name <> 'alembic_version'")
                ).scalars()
            )
            assert len(tables) == 18
            assert "reservations" in tables
            constraint = connection.execute(
                text("select pg_get_constraintdef(oid) from pg_constraint where conname='reservations_status_check'")
            ).scalar_one()
            assert "cancellation_requested" in constraint
    finally:
        engine.dispose()
