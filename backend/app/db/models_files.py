from datetime import datetime
from uuid import UUID, uuid4

from sqlalchemy import (
    BigInteger,
    CheckConstraint,
    DateTime,
    ForeignKey,
    Integer,
    String,
    Text,
    UniqueConstraint,
    func,
    text,
)
from sqlalchemy.dialects.postgresql import UUID as PGUUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.models import Base


class FileAsset(Base):
    __tablename__ = "file_assets"
    __table_args__ = (
        CheckConstraint("size_bytes > 0", name="file_assets_size_positive"),
        CheckConstraint("purpose IN ('traveler_avatar', 'agency_logo', 'trip_image', 'reservation_upload', 'agency_verification')", name="file_assets_purpose_check"),
        CheckConstraint("visibility IN ('public', 'private')", name="file_assets_visibility_check"),
        CheckConstraint("asset_status IN ('active', 'blocked', 'deleted')", name="file_assets_status_check"),
        UniqueConstraint("storage_provider", "bucket_name", "object_key"),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    uploaded_by_user_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="SET NULL"))
    storage_provider: Mapped[str] = mapped_column(String(40), nullable=False)
    bucket_name: Mapped[str] = mapped_column(String(120), nullable=False)
    object_key: Mapped[str] = mapped_column(Text, nullable=False)
    original_filename: Mapped[str] = mapped_column(String(255), nullable=False)
    mime_type: Mapped[str] = mapped_column(String(120), nullable=False)
    size_bytes: Mapped[int] = mapped_column(BigInteger, nullable=False)
    width_px: Mapped[int | None] = mapped_column(Integer)
    height_px: Mapped[int | None] = mapped_column(Integer)
    format_name: Mapped[str | None] = mapped_column(String(32))
    delivery_url: Mapped[str | None] = mapped_column(Text)
    sha256_hex: Mapped[str | None] = mapped_column(String(64))
    purpose: Mapped[str] = mapped_column(String(32), nullable=False)
    visibility: Mapped[str] = mapped_column(String(12), nullable=False)
    asset_status: Mapped[str] = mapped_column(String(16), nullable=False, server_default="active")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
