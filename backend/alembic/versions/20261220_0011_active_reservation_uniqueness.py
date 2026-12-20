"""Enforce one active reservation per trip and booker."""

import sqlalchemy as sa
from alembic import op

revision = "20261220_0011"
down_revision = "20261219_0010"
branch_labels = None
depends_on = None

INDEX_NAME = "uq_reservations_active_trip_booker"
ACTIVE_PREDICATE = (
    "status IN ('pending_review', 'confirmed', 'waitlisted', 'cancellation_requested')"
)


def upgrade() -> None:
    # Hold the write-blocking lock across both the audit and the index build.
    op.execute("LOCK TABLE public.reservations IN SHARE MODE")
    op.execute(
        f"""
        DO $safra$
        DECLARE
            duplicate_groups bigint;
            duplicate_reservations bigint;
        BEGIN
            SELECT count(*), coalesce(sum(active_count), 0)
            INTO duplicate_groups, duplicate_reservations
            FROM (
                SELECT count(*) AS active_count
                FROM public.reservations
                WHERE {ACTIVE_PREDICATE}
                GROUP BY trip_id, booker_user_id
                HAVING count(*) > 1
            ) AS duplicates;

            IF duplicate_groups > 0 THEN
                RAISE EXCEPTION USING
                    ERRCODE = '23505',
                    MESSAGE = 'Cannot enforce active reservation uniqueness',
                    DETAIL = format('%s duplicate active groups contain %s reservations.',
                                    duplicate_groups, duplicate_reservations),
                    HINT = 'Run database/audit_active_reservation_duplicates.sql and resolve the reported groups before retrying.';
            END IF;
        END $safra$
        """
    )
    op.create_index(
        INDEX_NAME,
        "reservations",
        ["trip_id", "booker_user_id"],
        unique=True,
        schema="public",
        postgresql_where=sa.text(ACTIVE_PREDICATE),
    )


def downgrade() -> None:
    op.drop_index(INDEX_NAME, table_name="reservations", schema="public")
