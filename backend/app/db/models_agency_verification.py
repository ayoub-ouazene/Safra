from datetime import datetime
from uuid import UUID, uuid4

from sqlalchemy import DateTime, ForeignKey, String, Text, UniqueConstraint, func, text
from sqlalchemy.dialects.postgresql import UUID as PGUUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.models import Base


class AgencyVerificationSubmission(Base):
    __tablename__ = "agency_verification_submissions"

    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    agency_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("agency_profiles.id", ondelete="CASCADE"), nullable=False)
    status: Mapped[str] = mapped_column(String(16), nullable=False, server_default="under_review")
    submitted_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    reviewed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    review_note: Mapped[str | None] = mapped_column(Text)


class AgencyVerificationDocument(Base):
    __tablename__ = "agency_verification_documents"
    __table_args__ = (UniqueConstraint("submission_id", "file_asset_id"),)

    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    submission_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("agency_verification_submissions.id", ondelete="CASCADE"), nullable=False)
    file_asset_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("file_assets.id", ondelete="RESTRICT"), nullable=False)
    kind: Mapped[str] = mapped_column(String(40), nullable=False)
