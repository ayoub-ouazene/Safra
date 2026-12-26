"""Support unscheduled drafts and one agency review per reservation."""
from alembic import op
import sqlalchemy as sa

revision = "20261226_0028"
down_revision = "20261225_0027"
branch_labels = None
depends_on = None


def upgrade():
    for field in ("starts_at", "ends_at"):
        op.alter_column("trips", field, nullable=True)
    op.create_check_constraint("trips_schedule_required", "trips",
        "(starts_at IS NOT NULL AND ends_at IS NOT NULL) OR "
        "(status IN ('draft', 'cancelled') AND starts_at IS NULL AND ends_at IS NULL)")
    op.create_table("agency_reviews",
        sa.Column("reservation_id", sa.Uuid(), sa.ForeignKey("reservations.id", ondelete="CASCADE"), primary_key=True),
        sa.Column("rating", sa.SmallInteger(), nullable=False),
        sa.Column("comment", sa.String(1500)),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
        sa.CheckConstraint("rating BETWEEN 1 AND 5", name="agency_reviews_rating_range"),
    )


def downgrade():
    # Refuse a lossy downgrade. Operators can archive reviews and schedule drafts first.
    op.execute("""DO $$ BEGIN
        IF EXISTS (SELECT 1 FROM agency_reviews) OR EXISTS (SELECT 1 FROM trips WHERE starts_at IS NULL) THEN
            RAISE EXCEPTION 'Preserve reviews and resolve unscheduled trips before downgrade';
        END IF;
    END $$""")
    op.drop_table("agency_reviews")
    op.drop_constraint("trips_schedule_required", "trips", type_="check")
    for field in ("starts_at", "ends_at"):
        op.alter_column("trips", field, nullable=False)
