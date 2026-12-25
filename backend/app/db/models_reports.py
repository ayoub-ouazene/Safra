from datetime import datetime
from uuid import UUID, uuid4

from sqlalchemy import CheckConstraint, DateTime, ForeignKey, Index, Integer, String, Text, UniqueConstraint, func
from sqlalchemy.dialects.postgresql import UUID as PGUUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.models import Base


class AgencyReport(Base):
    __tablename__ = "agency_reports"
    __table_args__ = (
        CheckConstraint("status IN ('open', 'reviewing', 'resolved', 'dismissed')", name="agency_reports_status_check"),
        CheckConstraint("category IN ('safety', 'misleading_listing', 'payment', 'conduct', 'other')", name="agency_reports_category_check"),
        CheckConstraint("version > 0", name="agency_reports_version_check"),
        UniqueConstraint("reporter_user_id", "idempotency_key", name="agency_reports_idempotency_key"),
        Index("ix_agency_reports_status_created", "status", "created_at"),
        Index("ix_agency_reports_reporter_created", "reporter_user_id", "created_at"),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4)
    reporter_user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="RESTRICT"), nullable=False)
    agency_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("agency_profiles.id", ondelete="RESTRICT"), nullable=False, index=True)
    idempotency_key: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), nullable=False)
    category: Mapped[str] = mapped_column(String(32), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)
    status: Mapped[str] = mapped_column(String(16), nullable=False, default="open", server_default="open")
    internal_note: Mapped[str] = mapped_column(Text, nullable=False, default="", server_default="")
    version: Mapped[int] = mapped_column(Integer, nullable=False, default=1, server_default="1")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class AgencyReportReview(Base):
    __tablename__ = "agency_report_reviews"
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4)
    report_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("agency_reports.id", ondelete="RESTRICT"), nullable=False, index=True)
    previous_status: Mapped[str] = mapped_column(String(16), nullable=False)
    status: Mapped[str] = mapped_column(String(16), nullable=False)
    note: Mapped[str] = mapped_column(Text, nullable=False)
    reviewer: Mapped[str] = mapped_column(String(254), nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
