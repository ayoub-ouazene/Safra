"""One revocable, short-lived location per checked-in ticket."""
from alembic import op
import sqlalchemy as sa

revision = "20261226_0029"
down_revision = "20261226_0028"
branch_labels = None
depends_on = None


def upgrade():
    op.create_table(
        "trip_location_shares",
        sa.Column("participant_id", sa.Uuid(), sa.ForeignKey("participant_checkins.participant_id", ondelete="CASCADE"), primary_key=True),
        sa.Column("key_digest", sa.String(64), nullable=False, unique=True),
        sa.Column("checked_in_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("expires_at", sa.DateTime(timezone=True), nullable=False, index=True),
        sa.Column("updated_at", sa.DateTime(timezone=True)),
        sa.Column("latitude", sa.Float()),
        sa.Column("longitude", sa.Float()),
        sa.Column("accuracy", sa.Float()),
    )


def downgrade():
    op.drop_table("trip_location_shares")
