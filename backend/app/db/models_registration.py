from datetime import datetime
from uuid import UUID

from app.db.models import Base
from sqlalchemy import (
    JSON,
    CheckConstraint,
    DateTime,
    Index,
    LargeBinary,
    String,
    Text,
    Uuid,
)
from sqlalchemy.orm import Mapped, mapped_column


class PendingRegistration(Base):
    __tablename__ = "pending_registrations"
    __table_args__ = (
        CheckConstraint(
            "account_type IN ('traveler', 'agency_owner')",
            name="pending_registration_role_check",
        ),
        CheckConstraint(
            "expires_at > created_at", name="pending_registration_expiry_check"
        ),
        CheckConstraint(
            "(completed_at IS NULL AND cancelled_at IS NULL AND password_hash IS NOT NULL AND role_data IS NOT NULL)"
            " OR ((completed_at IS NOT NULL) <> (cancelled_at IS NOT NULL)) AND password_hash IS NULL AND role_data IS NULL",
            name="pending_registration_state_check",
        ),
        Index("ix_pending_registrations_expiry", "expires_at"),
    )

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True)
    email: Mapped[str] = mapped_column(String(254), nullable=False)
    account_type: Mapped[str] = mapped_column(String(24), nullable=False)
    password_hash: Mapped[str | None] = mapped_column(Text)
    role_data: Mapped[dict[str, object] | None] = mapped_column(JSON(none_as_null=True))
    continuation_digest: Mapped[bytes] = mapped_column(LargeBinary(32), nullable=False)
    locale: Mapped[str] = mapped_column(String(32), nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    expires_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    completed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
