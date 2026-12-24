"""Add optional precise trip locations.

Revision ID: 20261224_0022
Revises: 20261224_0021
"""

import sqlalchemy as sa
from alembic import op

revision = "20261224_0022"
down_revision = "20261224_0021"
branch_labels = None
depends_on = None


def upgrade() -> None:
    for endpoint in ("departure", "destination"):
        latitude = f"{endpoint}_latitude"
        longitude = f"{endpoint}_longitude"
        op.add_column("trips", sa.Column(latitude, sa.Double(), nullable=True))
        op.add_column("trips", sa.Column(longitude, sa.Double(), nullable=True))
        op.create_check_constraint(
            f"trips_{endpoint}_coordinates_check",
            "trips",
            f"({latitude} IS NULL AND {longitude} IS NULL) OR "
            f"({latitude} IS NOT NULL AND {longitude} IS NOT NULL AND "
            f"{latitude} BETWEEN -90 AND 90 AND {longitude} BETWEEN -180 AND 180)",
        )


def downgrade() -> None:
    for endpoint in ("destination", "departure"):
        op.drop_constraint(
            f"trips_{endpoint}_coordinates_check", "trips", type_="check"
        )
        op.drop_column("trips", f"{endpoint}_longitude")
        op.drop_column("trips", f"{endpoint}_latitude")
