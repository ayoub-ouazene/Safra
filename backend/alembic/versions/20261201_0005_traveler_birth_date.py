"""Store an optional birth date for existing traveler profiles."""

import sqlalchemy as sa
from alembic import op

revision = "20261201_0005"
down_revision = "20261129_0004"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column(
        "traveler_profiles", sa.Column("date_of_birth", sa.Date(), nullable=True)
    )


def downgrade() -> None:
    op.drop_column("traveler_profiles", "date_of_birth")
