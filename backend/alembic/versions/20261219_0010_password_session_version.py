"""Invalidate outstanding access tokens when an account resets its password."""

import sqlalchemy as sa
from alembic import op

revision = "20261219_0010"
down_revision = "20261219_0009"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.add_column("users", sa.Column("password_session_version", sa.Uuid()))


def downgrade() -> None:
    op.drop_column("users", "password_session_version")
