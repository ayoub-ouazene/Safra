"""Add the agency Pro expiry reminder without changing billing entitlements."""
from alembic import op
import sqlalchemy as sa
from sqlalchemy.dialects.postgresql import insert

revision = "20261225_0027"
down_revision = "20261225_0026"
branch_labels = None
depends_on = None


def table():
    return sa.table("reminder_campaigns", sa.column("id", sa.String(40)),
        sa.column("enabled", sa.Boolean()), sa.column("push_enabled", sa.Boolean()),
        sa.column("priority", sa.Integer()), sa.column("cooldown_days", sa.Integer()),
        sa.column("max_impressions", sa.Integer()), sa.column("threshold_days", sa.Integer()),
        sa.column("threshold_count", sa.Integer()), sa.column("version", sa.Integer()))


def upgrade():
    op.execute(insert(table()).values(id="agency_pro_expiry", enabled=True, push_enabled=True,
        priority=95, cooldown_days=3, max_impressions=1, threshold_days=3,
        threshold_count=0, version=1).on_conflict_do_nothing(index_elements=["id"]))


def downgrade():
    # Preserve delivery and audit history; old app versions ignore unknown campaigns.
    campaigns = table()
    op.execute(campaigns.update().where(campaigns.c.id == "agency_pro_expiry").values(enabled=False, push_enabled=False))
