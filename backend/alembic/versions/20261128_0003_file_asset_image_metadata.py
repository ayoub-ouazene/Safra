"""Add image metadata and delivery URL to file assets.

Revision ID: 20261128_0003
Revises: 20261125_0002
"""
from alembic import op

revision = "20261128_0003"
down_revision = "20261125_0002"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.execute("ALTER TABLE file_assets ADD COLUMN width_px INTEGER")
    op.execute("ALTER TABLE file_assets ADD COLUMN height_px INTEGER")
    op.execute("ALTER TABLE file_assets ADD COLUMN format_name VARCHAR(32)")
    op.execute("ALTER TABLE file_assets ADD COLUMN delivery_url TEXT")


def downgrade() -> None:
    op.execute("ALTER TABLE file_assets DROP COLUMN IF EXISTS delivery_url")
    op.execute("ALTER TABLE file_assets DROP COLUMN IF EXISTS format_name")
    op.execute("ALTER TABLE file_assets DROP COLUMN IF EXISTS height_px")
    op.execute("ALTER TABLE file_assets DROP COLUMN IF EXISTS width_px")
