"""Private traveler reports and the admin review history."""
import sqlalchemy as sa
from sqlalchemy.dialects import postgresql
from alembic import op

revision = "20261225_0024"
down_revision = "20261225_0023"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "agency_reports",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("reporter_user_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("users.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("agency_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("agency_profiles.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("idempotency_key", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("category", sa.String(32), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.Column("status", sa.String(16), nullable=False, server_default="open"),
        sa.Column("internal_note", sa.Text(), nullable=False, server_default=""),
        sa.Column("version", sa.Integer(), nullable=False, server_default="1"),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.CheckConstraint("status IN ('open', 'reviewing', 'resolved', 'dismissed')", name="agency_reports_status_check"),
        sa.CheckConstraint("category IN ('safety', 'misleading_listing', 'payment', 'conduct', 'other')", name="agency_reports_category_check"),
        sa.CheckConstraint("version > 0", name="agency_reports_version_check"),
        sa.UniqueConstraint("reporter_user_id", "idempotency_key", name="agency_reports_idempotency_key"),
    )
    op.create_index("ix_agency_reports_agency_id", "agency_reports", ["agency_id"])
    op.create_index("ix_agency_reports_status_created", "agency_reports", ["status", "created_at"])
    op.create_index("ix_agency_reports_reporter_created", "agency_reports", ["reporter_user_id", "created_at"])
    op.create_table(
        "agency_report_reviews",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("report_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("agency_reports.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("previous_status", sa.String(16), nullable=False),
        sa.Column("status", sa.String(16), nullable=False),
        sa.Column("note", sa.Text(), nullable=False),
        sa.Column("reviewer", sa.String(254), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.create_index("ix_agency_report_reviews_report_id", "agency_report_reviews", ["report_id"])


def downgrade() -> None:
    op.drop_table("agency_report_reviews")
    op.drop_table("agency_reports")
