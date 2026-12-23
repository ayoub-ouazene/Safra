"""Keep admin-removed agencies and trips for audit while hiding them from the app."""

import sqlalchemy as sa
from alembic import op

revision = "20261223_0020"
down_revision = "20261222_0019"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("agency_profiles", sa.Column("removed_at", sa.DateTime(timezone=True)))
    op.add_column("trips", sa.Column("removed_at", sa.DateTime(timezone=True)))


def downgrade() -> None:
    op.drop_column("trips", "removed_at")
    op.drop_column("agency_profiles", "removed_at")
