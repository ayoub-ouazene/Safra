"""Allow agencies to enter review and rejected verification states."""

from alembic import op

revision = "20261222_0016"
down_revision = "20261222_0015"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.drop_constraint(
        "agency_profiles_verification_status_check", "agency_profiles", type_="check"
    )
    op.drop_constraint(
        "agency_verification_timestamp", "agency_profiles", type_="check"
    )
    op.create_check_constraint(
        "agency_profiles_verification_status_check",
        "agency_profiles",
        "verification_status IN ('unverified', 'under_review', 'rejected', 'verified')",
    )
    op.create_check_constraint(
        "agency_verification_timestamp",
        "agency_profiles",
        "(verification_status = 'verified' AND verified_at IS NOT NULL) "
        "OR (verification_status <> 'verified' AND verified_at IS NULL)",
    )


def downgrade() -> None:
    op.drop_constraint(
        "agency_profiles_verification_status_check", "agency_profiles", type_="check"
    )
    op.drop_constraint(
        "agency_verification_timestamp", "agency_profiles", type_="check"
    )
    op.execute(
        "UPDATE agency_profiles SET verification_status = 'unverified' "
        "WHERE verification_status IN ('under_review', 'rejected')"
    )
    op.create_check_constraint(
        "agency_profiles_verification_status_check",
        "agency_profiles",
        "verification_status IN ('unverified', 'verified')",
    )
    op.create_check_constraint(
        "agency_verification_timestamp",
        "agency_profiles",
        "(verification_status = 'unverified' AND verified_at IS NULL) "
        "OR (verification_status = 'verified' AND verified_at IS NOT NULL)",
    )
