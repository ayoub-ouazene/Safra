"""Remove traveler ID scan name variants; full_name remains the canonical name."""

import sqlalchemy as sa
from alembic import op

revision = "20261222_0017"
down_revision = "20261222_0016"
branch_labels = None
depends_on = None


def upgrade() -> None:
    for column in (
        "first_name_latin",
        "last_name_latin",
        "first_name_arabic",
        "last_name_arabic",
    ):
        op.drop_column("traveler_profiles", column)


def downgrade() -> None:
    for column in (
        "first_name_latin",
        "last_name_latin",
        "first_name_arabic",
        "last_name_arabic",
    ):
        op.add_column("traveler_profiles", sa.Column(column, sa.String(160)))
