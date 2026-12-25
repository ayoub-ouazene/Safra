"""Contextual reminders, private controls, preferences and isolated previews."""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import UUID

revision = "20261225_0025"
down_revision = "20261225_0024"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table("reminder_campaigns",
        sa.Column("id", sa.String(40), primary_key=True),
        sa.Column("enabled", sa.Boolean(), nullable=False), sa.Column("push_enabled", sa.Boolean(), nullable=False),
        sa.Column("priority", sa.Integer(), nullable=False), sa.Column("cooldown_days", sa.Integer(), nullable=False),
        sa.Column("max_impressions", sa.Integer(), nullable=False), sa.Column("threshold_days", sa.Integer(), nullable=False),
        sa.Column("threshold_count", sa.Integer(), nullable=False),
        sa.Column("version", sa.Integer(), nullable=False), sa.Column("updated_by", sa.String(254)),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()))
    # Snapshot of defaults; later application catalog edits do not rewrite migration history.
    defaults = [
        ("agency_checkin", True, False, 100, 3, 2, 1), ("traveler_ticket", True, False, 90, 3, 1, 0),
        ("agency_memories", True, False, 80, 3, 2, 1), ("traveler_memories", True, False, 70, 3, 1, 0),
        ("agency_verification", True, False, 60, 14, 2, 0), ("agency_forms", True, False, 45, 3, 1, 0),
        ("agency_sharing", True, False, 35, 3, 1, 0), ("traveler_companions", True, False, 25, 3, 1, 60),
        ("traveler_discover", True, True, 15, 30, 1, 50), ("agency_pro", False, False, 5, 14, 3, 10),
        ("guest_signup", True, False, 20, 14, 2, 0),
    ]
    table = sa.table("reminder_campaigns", sa.column("id"), sa.column("enabled"), sa.column("push_enabled"),
        sa.column("priority"), sa.column("cooldown_days"), sa.column("max_impressions"), sa.column("threshold_days"), sa.column("threshold_count"), sa.column("version"))
    op.bulk_insert(table, [dict(zip(("id", "enabled", "push_enabled", "priority", "cooldown_days", "max_impressions", "threshold_days", "threshold_count", "version"), (*row, 5 if row[0] == "guest_signup" else 2 if row[0] == "traveler_companions" else 0, 1))) for row in defaults])
    op.create_table("reminder_preferences",
        sa.Column("user_id", UUID(as_uuid=True), sa.ForeignKey("users.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("tips_enabled", sa.Boolean(), nullable=False), sa.Column("offers_enabled", sa.Boolean(), nullable=False),
        sa.Column("discovery_push_enabled", sa.Boolean(), nullable=False), sa.Column("locale", sa.String(2), nullable=False),
        sa.Column("disabled_campaigns", sa.Text(), nullable=False), sa.Column("used_features", sa.Text(), nullable=False),
        sa.Column("last_shown_at", sa.DateTime(timezone=True)), sa.Column("reserved_until", sa.DateTime(timezone=True)),
        sa.Column("reserved_delivery_id", UUID(as_uuid=True)), sa.Column("preview_until", sa.DateTime(timezone=True)),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()))
    op.create_table("reminder_deliveries",
        sa.Column("id", UUID(as_uuid=True), primary_key=True),
        sa.Column("user_id", UUID(as_uuid=True), sa.ForeignKey("users.id", ondelete="CASCADE"), nullable=False),
        sa.Column("campaign_id", sa.String(40), sa.ForeignKey("reminder_campaigns.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("scope_key", sa.String(80), nullable=False), sa.Column("action_path", sa.String(300), nullable=False),
        sa.Column("context_label", sa.String(180)), sa.Column("is_test", sa.Boolean(), nullable=False),
        sa.Column("impressions", sa.Integer(), nullable=False), sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("claimed_at", sa.DateTime(timezone=True)), sa.Column("shown_at", sa.DateTime(timezone=True)),
        sa.Column("clicked_at", sa.DateTime(timezone=True)), sa.Column("snoozed_until", sa.DateTime(timezone=True)),
        sa.Column("dismissed", sa.Boolean(), nullable=False), sa.Column("completed", sa.Boolean(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.UniqueConstraint("user_id", "campaign_id", "scope_key", name="uq_reminder_delivery_scope"),
        sa.CheckConstraint("impressions >= 0", name="reminder_impressions_nonnegative"))
    op.create_index("ix_reminder_delivery_user_created", "reminder_deliveries", ["user_id", "created_at"])
    op.create_table("reminder_events",
        sa.Column("id", UUID(as_uuid=True), primary_key=True),
        sa.Column("delivery_id", UUID(as_uuid=True), sa.ForeignKey("reminder_deliveries.id", ondelete="CASCADE"), nullable=False),
        sa.Column("event", sa.String(20), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()))
    op.create_index("ix_reminder_events_delivery_id", "reminder_events", ["delivery_id"])
    op.create_index("ix_reminder_events_created", "reminder_events", ["created_at"])
    op.create_table("reminder_campaign_audit",
        sa.Column("id", UUID(as_uuid=True), primary_key=True),
        sa.Column("campaign_id", sa.String(40), sa.ForeignKey("reminder_campaigns.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("actor", sa.String(254), nullable=False), sa.Column("changes", sa.Text(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()))
    op.create_index("ix_reminder_campaign_audit_campaign_id", "reminder_campaign_audit", ["campaign_id"])


def downgrade():
    for table in ("reminder_campaign_audit", "reminder_events", "reminder_deliveries", "reminder_preferences", "reminder_campaigns"):
        op.drop_table(table)
