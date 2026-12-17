from datetime import datetime
from uuid import UUID

from app.db.models import Base
from sqlalchemy import (
    CheckConstraint,
    DateTime,
    Index,
    Integer,
    LargeBinary,
    String,
    Uuid,
    text,
)
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column


class _OtpBase(DeclarativeBase):
    # Share schema metadata while keeping standalone OTP operations independent of trip mappers.
    metadata = Base.metadata


class EmailOtpChallenge(_OtpBase):
    __tablename__ = "email_otp_challenges"
    __table_args__ = (
        CheckConstraint(
            "delivery_state IN ('pending', 'accepted', 'failed', 'uncertain')",
            name="email_otp_delivery_state_check",
        ),
        CheckConstraint(
            "purpose IN ('registration', 'email_change') AND ("
            "(purpose = 'registration' AND (context_kind IS NULL OR context_kind = 'registration')) OR "
            "(purpose = 'email_change' AND context_kind IS NOT NULL AND context_kind = 'account'))",
            name="email_otp_purpose_check",
        ),
        CheckConstraint(
            "(context_kind IS NULL AND context_id IS NULL) OR "
            "(context_kind IS NOT NULL AND context_id IS NOT NULL)",
            name="email_otp_context_check",
        ),
        CheckConstraint(
            "max_attempts > 0 AND failed_attempts BETWEEN 0 AND max_attempts",
            name="email_otp_attempts_check",
        ),
        CheckConstraint(
            "expires_at > created_at AND resend_after > created_at",
            name="email_otp_timestamps_check",
        ),
        Index(
            "uq_email_otp_current_scope",
            "scope_key",
            unique=True,
            postgresql_where=text("superseded_at IS NULL"),
            sqlite_where=text("superseded_at IS NULL"),
        ),
        Index("ix_email_otp_lineage", "root_id"),
        Index("ix_email_otp_expiry", "expires_at"),
    )

    id: Mapped[UUID] = mapped_column(Uuid, primary_key=True)
    root_id: Mapped[UUID] = mapped_column(Uuid, nullable=False)
    scope_key: Mapped[bytes] = mapped_column(LargeBinary(32), nullable=False)
    email: Mapped[str] = mapped_column(String(254), nullable=False)
    purpose: Mapped[str] = mapped_column(String(16), nullable=False)
    context_kind: Mapped[str | None] = mapped_column(String(16))
    context_id: Mapped[UUID | None] = mapped_column(Uuid)
    digest: Mapped[bytes] = mapped_column(LargeBinary(32), nullable=False)
    key_tag: Mapped[bytes] = mapped_column(LargeBinary(16), nullable=False)
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    expires_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    resend_after: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), nullable=False
    )
    failed_attempts: Mapped[int] = mapped_column(Integer, nullable=False)
    max_attempts: Mapped[int] = mapped_column(Integer, nullable=False)
    consumed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    superseded_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    delivery_state: Mapped[str] = mapped_column(String(12), nullable=False)


class EmailOtpRateBucket(_OtpBase):
    __tablename__ = "email_otp_rate_buckets"
    __table_args__ = (
        CheckConstraint("hits >= 0", name="email_otp_rate_hits_check"),
        Index("ix_email_otp_rate_expiry", "window_ends_at"),
    )

    key: Mapped[bytes] = mapped_column(LargeBinary(32), primary_key=True)
    window_ends_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), primary_key=True
    )
    hits: Mapped[int] = mapped_column(Integer, nullable=False)
