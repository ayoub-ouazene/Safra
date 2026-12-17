"""Store email/password registration attempts before account creation."""

import sqlalchemy as sa
from alembic import op

revision = "20261218_0008"
down_revision = "20261217_0007"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "pending_registrations",
        sa.Column("id", sa.Uuid(), primary_key=True),
        sa.Column("email", sa.String(254), nullable=False),
        sa.Column("account_type", sa.String(24), nullable=False),
        sa.Column("password_hash", sa.Text()),
        sa.Column("role_data", sa.JSON(none_as_null=True)),
        sa.Column("continuation_digest", sa.LargeBinary(32), nullable=False),
        sa.Column("locale", sa.String(32), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("completed_at", sa.DateTime(timezone=True)),
        sa.Column("cancelled_at", sa.DateTime(timezone=True)),
        sa.CheckConstraint(
            "account_type IN ('traveler', 'agency_owner')",
            name="pending_registration_role_check",
        ),
        sa.CheckConstraint(
            "expires_at > created_at", name="pending_registration_expiry_check"
        ),
        sa.CheckConstraint(
            "(completed_at IS NULL AND cancelled_at IS NULL AND password_hash IS NOT NULL AND role_data IS NOT NULL)"
            " OR ((completed_at IS NOT NULL) <> (cancelled_at IS NOT NULL)) AND password_hash IS NULL AND role_data IS NULL",
            name="pending_registration_state_check",
        ),
    )
    op.create_index(
        "ix_pending_registrations_expiry", "pending_registrations", ["expires_at"]
    )


def downgrade() -> None:
    op.drop_index("ix_pending_registrations_expiry", table_name="pending_registrations")
    op.drop_table("pending_registrations")
