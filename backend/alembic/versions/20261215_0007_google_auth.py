"""Link Firebase Google identities to Safra accounts."""

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision = "20261215_0007"
down_revision = "20261207_0006"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.alter_column("users", "password_hash", existing_type=sa.Text(), nullable=True)
    op.create_table(
        "auth_identities",
        sa.Column(
            "id",
            postgresql.UUID(as_uuid=True),
            primary_key=True,
            server_default=sa.text("gen_random_uuid()"),
        ),
        sa.Column(
            "user_id",
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("provider", sa.String(32), nullable=False),
        sa.Column("subject", sa.String(128), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.UniqueConstraint(
            "provider", "subject", name="auth_identities_provider_subject_key"
        ),
        sa.UniqueConstraint(
            "user_id", "provider", name="auth_identities_user_provider_key"
        ),
    )
    op.create_index("auth_identities_user_id_idx", "auth_identities", ["user_id"])


def downgrade() -> None:
    # PostgreSQL enforces this before removing any identities, including in offline SQL.
    op.alter_column("users", "password_hash", existing_type=sa.Text(), nullable=False)
    op.drop_index("auth_identities_user_id_idx", table_name="auth_identities")
    op.drop_table("auth_identities")
