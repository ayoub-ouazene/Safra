from datetime import datetime
from uuid import UUID, uuid4

from sqlalchemy import Boolean, CheckConstraint, DateTime, ForeignKey, Index, Integer, String, Text, UniqueConstraint, func, text
from sqlalchemy.dialects.postgresql import UUID as PGUUID
from sqlalchemy.orm import Mapped, mapped_column
from app.db.models import Base


class ReminderCampaign(Base):
    __tablename__ = "reminder_campaigns"
    id: Mapped[str] = mapped_column(String(40), primary_key=True)
    enabled: Mapped[bool] = mapped_column(Boolean, nullable=False)
    push_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    priority: Mapped[int] = mapped_column(Integer, nullable=False)
    cooldown_days: Mapped[int] = mapped_column(Integer, nullable=False)
    max_impressions: Mapped[int] = mapped_column(Integer, nullable=False)
    threshold_days: Mapped[int] = mapped_column(Integer, nullable=False)
    threshold_count: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    version: Mapped[int] = mapped_column(Integer, nullable=False, default=1)
    updated_by: Mapped[str | None] = mapped_column(String(254))
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class ReminderPreference(Base):
    __tablename__ = "reminder_preferences"
    user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    tips_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    offers_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, default=True)
    discovery_push_enabled: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    locale: Mapped[str] = mapped_column(String(2), nullable=False, default="en")
    disabled_campaigns: Mapped[str] = mapped_column(Text, nullable=False, default="[]")
    used_features: Mapped[str] = mapped_column(Text, nullable=False, default="[]")
    last_shown_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    reserved_until: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    reserved_delivery_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True))
    preview_until: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class ReminderDelivery(Base):
    __tablename__ = "reminder_deliveries"
    __table_args__ = (
        UniqueConstraint("user_id", "campaign_id", "scope_key", name="uq_reminder_delivery_scope"),
        CheckConstraint("impressions >= 0", name="reminder_impressions_nonnegative"),
        Index("ix_reminder_delivery_user_created", "user_id", "created_at"),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4)
    user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    campaign_id: Mapped[str] = mapped_column(String(40), ForeignKey("reminder_campaigns.id", ondelete="RESTRICT"), nullable=False)
    scope_key: Mapped[str] = mapped_column(String(80), nullable=False)
    action_path: Mapped[str] = mapped_column(String(300), nullable=False)
    context_label: Mapped[str | None] = mapped_column(String(180))
    is_test: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    impressions: Mapped[int] = mapped_column(Integer, nullable=False, default=0)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    claimed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    shown_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    clicked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    snoozed_until: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    dismissed: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    completed: Mapped[bool] = mapped_column(Boolean, nullable=False, default=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class ReminderEvent(Base):
    __tablename__ = "reminder_events"
    __table_args__ = (Index("ix_reminder_events_created", "created_at"),)
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4)
    delivery_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("reminder_deliveries.id", ondelete="CASCADE"), nullable=False, index=True)
    event: Mapped[str] = mapped_column(String(20), nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class ReminderCampaignAudit(Base):
    __tablename__ = "reminder_campaign_audit"
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4)
    campaign_id: Mapped[str] = mapped_column(String(40), ForeignKey("reminder_campaigns.id", ondelete="RESTRICT"), nullable=False, index=True)
    actor: Mapped[str] = mapped_column(String(254), nullable=False)
    changes: Mapped[str] = mapped_column(Text, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
