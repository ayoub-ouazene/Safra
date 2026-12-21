"""Agency-controlled, participant-level trip check-in."""

import sqlalchemy as sa
from alembic import op

revision = "20261221_0013"
down_revision = "20261221_0012"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "trip_checkin_sessions",
        sa.Column("trip_id", sa.UUID(), sa.ForeignKey("trips.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("started_by_user_id", sa.UUID(), sa.ForeignKey("users.id"), nullable=False),
        sa.Column("ended_at", sa.DateTime(timezone=True)),
        sa.Column("ended_by_user_id", sa.UUID(), sa.ForeignKey("users.id")),
    )
    op.create_table(
        "participant_checkins",
        sa.Column("participant_id", sa.UUID(), sa.ForeignKey("reservation_participants.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("trip_id", sa.UUID(), sa.ForeignKey("trips.id", ondelete="CASCADE"), nullable=False),
        sa.Column("checked_in_at", sa.DateTime(timezone=True)),
        sa.Column("checked_in_by_user_id", sa.UUID(), sa.ForeignKey("users.id")),
        sa.Column("method", sa.String(12)),
    )
    op.create_index("ix_participant_checkins_trip", "participant_checkins", ["trip_id"])
    op.create_table(
        "checkin_events",
        sa.Column("id", sa.UUID(), primary_key=True, server_default=sa.text("gen_random_uuid()")),
        sa.Column("trip_id", sa.UUID(), sa.ForeignKey("trips.id", ondelete="CASCADE"), nullable=False),
        sa.Column("participant_id", sa.UUID(), sa.ForeignKey("reservation_participants.id", ondelete="SET NULL")),
        sa.Column("actor_user_id", sa.UUID(), sa.ForeignKey("users.id"), nullable=False),
        sa.Column("action", sa.String(20), nullable=False),
        sa.Column("reason", sa.String(500)),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index("ix_checkin_events_trip_created", "checkin_events", ["trip_id", "created_at"])


def downgrade() -> None:
    op.drop_index("ix_checkin_events_trip_created", table_name="checkin_events")
    op.drop_table("checkin_events")
    op.drop_index("ix_participant_checkins_trip", table_name="participant_checkins")
    op.drop_table("participant_checkins")
    op.drop_table("trip_checkin_sessions")
