"""Enable suitable trip reminder push defaults without overwriting edited rules."""
from alembic import op
import sqlalchemy as sa

revision = "20261225_0026"
down_revision = "20261225_0025"
branch_labels = None
depends_on = None


def upgrade():
    table = sa.table("reminder_campaigns", sa.column("id", sa.String(40)), sa.column("push_enabled", sa.Boolean()),
        sa.column("version", sa.Integer()), sa.column("updated_by", sa.String(254)))
    op.execute(table.update().where(table.c.id.in_(("agency_checkin", "agency_memories", "traveler_ticket")),
        table.c.version == 1, table.c.updated_by.is_(None)).values(push_enabled=True))


def downgrade():
    table = sa.table("reminder_campaigns", sa.column("id", sa.String(40)), sa.column("push_enabled", sa.Boolean()),
        sa.column("version", sa.Integer()), sa.column("updated_by", sa.String(254)))
    op.execute(table.update().where(table.c.id.in_(("agency_checkin", "agency_memories", "traveler_ticket")),
        table.c.version == 1, table.c.updated_by.is_(None)).values(push_enabled=False))
