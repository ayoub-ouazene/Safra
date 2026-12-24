"""Add agency social links and reconcile the two former 0022 branches.

Main used 0022 for coordinates; the agency profile branch used the same ID
for social links. Either schema may therefore already be stamped 0022.
Inspect the schema so both upgrade safely to the same complete schema.
"""

import sqlalchemy as sa
from alembic import op

revision = "20261225_0023"
down_revision = "20261224_0022"
branch_labels = None
depends_on = None


def upgrade() -> None:
    inspector = sa.inspect(op.get_bind())
    agency_columns = {column["name"] for column in inspector.get_columns("agency_profiles")}
    for column in ("facebook_url", "instagram_url"):
        if column not in agency_columns:
            op.add_column("agency_profiles", sa.Column(column, sa.Text()))

    trip_columns = {column["name"] for column in inspector.get_columns("trips")}
    checks = {constraint["name"] for constraint in inspector.get_check_constraints("trips")}
    for endpoint in ("departure", "destination"):
        latitude = f"{endpoint}_latitude"
        longitude = f"{endpoint}_longitude"
        for column in (latitude, longitude):
            if column not in trip_columns:
                op.add_column("trips", sa.Column(column, sa.Double(), nullable=True))
        constraint = f"trips_{endpoint}_coordinates_check"
        if constraint not in checks:
            op.create_check_constraint(
                constraint, "trips",
                f"({latitude} IS NULL AND {longitude} IS NULL) OR "
                f"({latitude} IS NOT NULL AND {longitude} IS NOT NULL AND "
                f"{latitude} BETWEEN -90 AND 90 AND {longitude} BETWEEN -180 AND 180)",
            )


def downgrade() -> None:
    op.drop_column("agency_profiles", "instagram_url")
    op.drop_column("agency_profiles", "facebook_url")
