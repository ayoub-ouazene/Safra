"""Store agency plan and Chargily Pay checkout attempts."""

import sqlalchemy as sa
from sqlalchemy.dialects import postgresql
from alembic import op

revision = "20261222_0019"
down_revision = "20261222_0018"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("agency_profiles", sa.Column("plan_tier", sa.String(16), nullable=False, server_default="simple"))
    op.add_column("agency_profiles", sa.Column("plan_expires_at", sa.DateTime(timezone=True)))
    op.create_check_constraint("agency_profiles_plan_tier_check", "agency_profiles", "plan_tier IN ('simple', 'pro')")
    op.create_table(
        "agency_plan_checkouts",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("agency_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("agency_profiles.id", ondelete="CASCADE"), nullable=False),
        sa.Column("chargily_checkout_id", sa.String(80), unique=True),
        sa.Column("checkout_url", sa.Text()),
        sa.Column("amount_dzd", sa.Integer(), nullable=False),
        sa.Column("period", sa.String(16), nullable=False),
        sa.Column("status", sa.String(16), nullable=False, server_default="pending"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("paid_at", sa.DateTime(timezone=True)),
        sa.CheckConstraint("status IN ('pending', 'paid', 'failed')", name="agency_plan_checkouts_status_check"),
        sa.CheckConstraint("amount_dzd > 0", name="agency_plan_checkouts_amount_check"),
        sa.CheckConstraint("period IN ('monthly', 'yearly')", name="agency_plan_checkouts_period_check"),
    )
    op.create_index("ix_agency_plan_checkouts_agency_id", "agency_plan_checkouts", ["agency_id"])


def downgrade() -> None:
    op.drop_index("ix_agency_plan_checkouts_agency_id", table_name="agency_plan_checkouts")
    op.drop_table("agency_plan_checkouts")
    op.drop_constraint("agency_profiles_plan_tier_check", "agency_profiles", type_="check")
    op.drop_column("agency_profiles", "plan_tier")
    op.drop_column("agency_profiles", "plan_expires_at")
