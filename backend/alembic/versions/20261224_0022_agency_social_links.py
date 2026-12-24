"""Optional public social links for agency profiles."""

import sqlalchemy as sa
from alembic import op

revision = "20261224_0022"
down_revision = "20261224_0021"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("agency_profiles", sa.Column("facebook_url", sa.Text()))
    op.add_column("agency_profiles", sa.Column("instagram_url", sa.Text()))


def downgrade() -> None:
    op.drop_column("agency_profiles", "instagram_url")
    op.drop_column("agency_profiles", "facebook_url")
