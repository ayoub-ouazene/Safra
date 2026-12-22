"""Add externally hosted post-trip memories."""

import sqlalchemy as sa
from sqlalchemy.dialects import postgresql
from alembic import op

revision = "20261222_0018"
down_revision = "20261222_0017"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "trip_memories",
        sa.Column("trip_id", postgresql.UUID(as_uuid=True), sa.ForeignKey("trips.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("folder_url", sa.Text(), nullable=False),
        sa.Column("folder_id", sa.String(160), nullable=False),
        sa.Column("resource_key", sa.String(256)),
        sa.Column("message", sa.String(500)),
        sa.Column("access_status", sa.String(24), nullable=False, server_default="unchecked"),
        sa.Column("published_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.Column("updated_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )


def downgrade() -> None:
    op.drop_table("trip_memories")
