"""Store bilingual names extracted during on-device ID scanning.

No card image or identification number is persisted by this migration.
"""

import sqlalchemy as sa
from alembic import op

revision = "20261222_0014"
down_revision = "20261221_0013"
branch_labels = None
depends_on = None


def upgrade() -> None:
    for column in (
        "first_name_latin",
        "last_name_latin",
        "first_name_arabic",
        "last_name_arabic",
    ):
        op.add_column("traveler_profiles", sa.Column(column, sa.String(160)))
    for column in (
        "owner_first_name_latin",
        "owner_last_name_latin",
        "owner_first_name_arabic",
        "owner_last_name_arabic",
    ):
        op.add_column("agency_profiles", sa.Column(column, sa.String(160)))
    op.add_column("agency_profiles", sa.Column("owner_date_of_birth", sa.Date()))


def downgrade() -> None:
    op.drop_column("agency_profiles", "owner_date_of_birth")
    for column in (
        "owner_last_name_arabic",
        "owner_first_name_arabic",
        "owner_last_name_latin",
        "owner_first_name_latin",
    ):
        op.drop_column("agency_profiles", column)
    for column in (
        "last_name_arabic",
        "first_name_arabic",
        "last_name_latin",
        "first_name_latin",
    ):
        op.drop_column("traveler_profiles", column)
