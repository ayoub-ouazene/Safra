"""One persistent admission pass per confirmed reservation participant."""

import sqlalchemy as sa
from alembic import op

revision = "20261221_0012"
down_revision = "20261220_0011"
branch_labels = None
depends_on = None


def upgrade() -> None:
    op.create_table(
        "reservation_passes",
        sa.Column("id", sa.UUID(), primary_key=True, server_default=sa.text("gen_random_uuid()")),
        sa.Column("participant_id", sa.UUID(), sa.ForeignKey("reservation_participants.id", ondelete="CASCADE"), nullable=False, unique=True),
        sa.Column("issued_at", sa.DateTime(timezone=True), nullable=False, server_default=sa.func.now()),
    )
    op.execute("""
        INSERT INTO reservation_passes (participant_id)
        SELECT p.id
        FROM reservation_participants p
        JOIN reservations r ON r.id = p.reservation_id
        JOIN trips t ON t.id = r.trip_id
        WHERE r.status = 'confirmed' AND t.status = 'published' AND t.ends_at > now()
    """)


def downgrade() -> None:
    op.drop_table("reservation_passes")
