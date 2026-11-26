"""Add file-field metadata used by the registration form API.

Revision ID: 20261125_0002
Revises: 20261124_0001
"""
from alembic import op

revision = "20261125_0002"
down_revision = "20261124_0001"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("ALTER TABLE trip_form_fields ADD COLUMN allowed_mime_types TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[]")
    op.execute("ALTER TABLE trip_form_fields ADD COLUMN max_file_count SMALLINT")
    op.execute(
        "ALTER TABLE trip_form_fields ADD CONSTRAINT trip_form_fields_file_count_limit "
        "CHECK (max_file_count IS NULL OR max_file_count BETWEEN 1 AND 5)"
    )


def downgrade() -> None:
    op.execute("ALTER TABLE trip_form_fields DROP CONSTRAINT IF EXISTS trip_form_fields_file_count_limit")
    op.execute("ALTER TABLE trip_form_fields DROP COLUMN IF EXISTS max_file_count")
    op.execute("ALTER TABLE trip_form_fields DROP COLUMN IF EXISTS allowed_mime_types")
