"""Allow trip start and end timestamps to be equal.

Revision ID: 20261129_0004
Revises: 20261128_0003
"""

from alembic import op

revision = "20261129_0004"
down_revision = "20261128_0003"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.drop_constraint("trip_dates_valid", "trips", type_="check")
    op.create_check_constraint(
        "trip_dates_valid",
        "trips",
        "ends_at >= starts_at",
    )


def downgrade() -> None:
    op.drop_constraint("trip_dates_valid", "trips", type_="check")
    op.create_check_constraint(
        "trip_dates_valid",
        "trips",
        "ends_at > starts_at",
    )
