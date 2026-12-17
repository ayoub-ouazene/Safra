"""Persist email OTP challenges and rate-limit buckets."""

import sqlalchemy as sa
from alembic import op

revision = "20261217_0007"
down_revision = "20261207_0006"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "email_otp_challenges",
        sa.Column("id", sa.Uuid(), primary_key=True),
        sa.Column("root_id", sa.Uuid(), nullable=False),
        sa.Column("scope_key", sa.LargeBinary(32), nullable=False),
        sa.Column("email", sa.String(254), nullable=False),
        sa.Column("purpose", sa.String(16), nullable=False),
        sa.Column("context_kind", sa.String(16)),
        sa.Column("context_id", sa.Uuid()),
        sa.Column("digest", sa.LargeBinary(32), nullable=False),
        sa.Column("key_tag", sa.LargeBinary(16), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("resend_after", sa.DateTime(timezone=True), nullable=False),
        sa.Column("failed_attempts", sa.Integer(), nullable=False),
        sa.Column("max_attempts", sa.Integer(), nullable=False),
        sa.Column("consumed_at", sa.DateTime(timezone=True)),
        sa.Column("superseded_at", sa.DateTime(timezone=True)),
        sa.Column("delivery_state", sa.String(12), nullable=False),
        sa.CheckConstraint(
            "delivery_state IN ('pending', 'accepted', 'failed', 'uncertain')",
            name="email_otp_delivery_state_check",
        ),
        sa.CheckConstraint(
            "purpose IN ('registration', 'email_change') AND ("
            "(purpose = 'registration' AND (context_kind IS NULL OR context_kind = 'registration')) OR "
            "(purpose = 'email_change' AND context_kind IS NOT NULL AND context_kind = 'account'))",
            name="email_otp_purpose_check",
        ),
        sa.CheckConstraint(
            "(context_kind IS NULL AND context_id IS NULL) OR "
            "(context_kind IS NOT NULL AND context_id IS NOT NULL)",
            name="email_otp_context_check",
        ),
        sa.CheckConstraint(
            "max_attempts > 0 AND failed_attempts BETWEEN 0 AND max_attempts",
            name="email_otp_attempts_check",
        ),
        sa.CheckConstraint(
            "expires_at > created_at AND resend_after > created_at",
            name="email_otp_timestamps_check",
        ),
    )
    op.create_index(
        "uq_email_otp_current_scope",
        "email_otp_challenges",
        ["scope_key"],
        unique=True,
        postgresql_where=sa.text("superseded_at IS NULL"),
        sqlite_where=sa.text("superseded_at IS NULL"),
    )
    op.create_index("ix_email_otp_lineage", "email_otp_challenges", ["root_id"])
    op.create_index("ix_email_otp_expiry", "email_otp_challenges", ["expires_at"])
    op.create_table(
        "email_otp_rate_buckets",
        sa.Column("key", sa.LargeBinary(32), primary_key=True),
        sa.Column("window_ends_at", sa.DateTime(timezone=True), primary_key=True),
        sa.Column("hits", sa.Integer(), nullable=False),
        sa.CheckConstraint("hits >= 0", name="email_otp_rate_hits_check"),
    )
    op.create_index(
        "ix_email_otp_rate_expiry", "email_otp_rate_buckets", ["window_ends_at"]
    )


def downgrade() -> None:
    op.drop_index("ix_email_otp_rate_expiry", table_name="email_otp_rate_buckets")
    op.drop_table("email_otp_rate_buckets")
    op.drop_index("ix_email_otp_expiry", table_name="email_otp_challenges")
    op.drop_index("ix_email_otp_lineage", table_name="email_otp_challenges")
    op.drop_index("uq_email_otp_current_scope", table_name="email_otp_challenges")
    op.drop_table("email_otp_challenges")
