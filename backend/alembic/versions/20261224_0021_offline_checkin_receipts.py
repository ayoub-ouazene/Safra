"""Record offline check-in outcomes independently of current attendance."""

import sqlalchemy as sa
from alembic import op

revision = "20261224_0021"
down_revision = "20261223_0020"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "offline_checkin_receipts",
        sa.Column(
            "trip_id",
            sa.Uuid(),
            sa.ForeignKey("trips.id", ondelete="CASCADE"),
            primary_key=True,
        ),
        sa.Column("operation_id", sa.Uuid(), primary_key=True),
        sa.Column(
            "actor_user_id", sa.Uuid(), sa.ForeignKey("users.id"), nullable=False
        ),
        sa.Column("request_digest", sa.String(64), nullable=False),
        sa.Column("result", sa.String(40), nullable=False),
    )


def downgrade() -> None:
    op.drop_table("offline_checkin_receipts")
