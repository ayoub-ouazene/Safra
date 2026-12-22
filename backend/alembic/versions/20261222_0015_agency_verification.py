"""Private agency verification documents and review submissions."""

import sqlalchemy as sa
from alembic import op

revision = "20261222_0015"
down_revision = "20261222_0014"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "agency_profiles",
        sa.Column("verification_reminders_dismissed", sa.Boolean(), nullable=False, server_default=sa.text("false")),
    )
    op.drop_constraint("file_assets_purpose_check", "file_assets", type_="check")
    op.create_check_constraint(
        "file_assets_purpose_check",
        "file_assets",
        "purpose IN ('traveler_avatar', 'agency_logo', 'trip_image', 'reservation_upload', 'agency_verification')",
    )
    op.create_table(
        "agency_verification_submissions",
        sa.Column("id", sa.UUID(), primary_key=True, server_default=sa.text("gen_random_uuid()")),
        sa.Column("agency_id", sa.UUID(), sa.ForeignKey("agency_profiles.id", ondelete="CASCADE"), nullable=False),
        sa.Column("status", sa.String(16), nullable=False, server_default="under_review"),
        sa.Column("submitted_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("reviewed_at", sa.DateTime(timezone=True)),
        sa.Column("review_note", sa.Text()),
    )
    op.create_index("ix_agency_verification_submissions_agency", "agency_verification_submissions", ["agency_id", "submitted_at"])
    op.create_table(
        "agency_verification_documents",
        sa.Column("id", sa.UUID(), primary_key=True, server_default=sa.text("gen_random_uuid()")),
        sa.Column("submission_id", sa.UUID(), sa.ForeignKey("agency_verification_submissions.id", ondelete="CASCADE"), nullable=False),
        sa.Column("file_asset_id", sa.UUID(), sa.ForeignKey("file_assets.id", ondelete="RESTRICT"), nullable=False),
        sa.Column("kind", sa.String(40), nullable=False),
        sa.UniqueConstraint("submission_id", "file_asset_id"),
    )


def downgrade() -> None:
    op.drop_table("agency_verification_documents")
    op.drop_index("ix_agency_verification_submissions_agency", table_name="agency_verification_submissions")
    op.drop_table("agency_verification_submissions")
    op.drop_constraint("file_assets_purpose_check", "file_assets", type_="check")
    op.create_check_constraint(
        "file_assets_purpose_check",
        "file_assets",
        "purpose IN ('traveler_avatar', 'agency_logo', 'trip_image', 'reservation_upload')",
    )
    op.drop_column("agency_profiles", "verification_reminders_dismissed")
