from datetime import date, datetime
from typing import TYPE_CHECKING
from uuid import UUID, uuid4

from sqlalchemy import (
    Boolean,
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    Integer,
    SmallInteger,
    String,
    Text,
    UniqueConstraint,
    func,
    text,
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.dialects.postgresql import UUID as PGUUID
from sqlalchemy.orm import DeclarativeBase, Mapped, mapped_column, relationship

if TYPE_CHECKING:
    from app.db.models_trips import Trip


class Base(DeclarativeBase):
    pass


class User(Base):
    __tablename__ = "users"
    __table_args__ = (
        CheckConstraint("account_type IN ('traveler', 'agency_owner')", name="users_account_type_check"),
        CheckConstraint("account_status IN ('active', 'suspended', 'deactivated')", name="users_account_status_check"),
        CheckConstraint("email IS NOT NULL OR phone_e164 IS NOT NULL", name="users_contact_required"),
    )

    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    account_type: Mapped[str] = mapped_column(String(24), nullable=False)
    email: Mapped[str | None] = mapped_column(String(254))
    email_verified_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    phone_e164: Mapped[str | None] = mapped_column(String(20))
    phone_verified_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    password_hash: Mapped[str | None] = mapped_column(Text)
    password_session_version: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True))
    account_status: Mapped[str] = mapped_column(String(20), nullable=False, server_default="active")
    last_login_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    traveler_profile: Mapped["TravelerProfile | None"] = relationship(back_populates="user", uselist=False)
    agency_profile: Mapped["AgencyProfile | None"] = relationship(back_populates="owner", uselist=False)
    sessions: Mapped[list["UserSession"]] = relationship(back_populates="user", cascade="all, delete-orphan")
    auth_identities: Mapped[list["AuthIdentity"]] = relationship(back_populates="user", cascade="all, delete-orphan")


class AuthIdentity(Base):
    __tablename__ = "auth_identities"
    __table_args__ = (UniqueConstraint("provider", "subject", name="auth_identities_provider_subject_key"), UniqueConstraint("user_id", "provider", name="auth_identities_user_provider_key"))

    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    provider: Mapped[str] = mapped_column(String(32), nullable=False)
    subject: Mapped[str] = mapped_column(String(128), nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())

    user: Mapped[User] = relationship(back_populates="auth_identities")


class TravelerProfile(Base):
    __tablename__ = "traveler_profiles"

    user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True)
    date_of_birth: Mapped[date | None] = mapped_column(Date)

    full_name: Mapped[str] = mapped_column(String(160), nullable=False)
    home_wilaya_code: Mapped[str | None] = mapped_column(String(2))
    home_city: Mapped[str | None] = mapped_column(String(120))
    avatar_asset_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("file_assets.id", ondelete="SET NULL"))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())

    user: Mapped[User] = relationship(back_populates="traveler_profile")

    @property
    def phone_e164(self) -> str | None:
        return self.user.phone_e164


class AgencyProfile(Base):
    __tablename__ = "agency_profiles"

    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    owner_user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="RESTRICT"), nullable=False, unique=True)
    owner_first_name_latin: Mapped[str | None] = mapped_column(String(160))
    owner_last_name_latin: Mapped[str | None] = mapped_column(String(160))
    owner_first_name_arabic: Mapped[str | None] = mapped_column(String(160))
    owner_last_name_arabic: Mapped[str | None] = mapped_column(String(160))
    owner_date_of_birth: Mapped[date | None] = mapped_column(Date)
    agency_name: Mapped[str] = mapped_column(String(180), nullable=False)
    contact_email: Mapped[str | None] = mapped_column(String(254))
    contact_phone_e164: Mapped[str] = mapped_column(String(20), nullable=False)
    wilaya_code: Mapped[str | None] = mapped_column(String(2))
    city: Mapped[str | None] = mapped_column(String(120))
    address_text: Mapped[str | None] = mapped_column(Text)
    description: Mapped[str | None] = mapped_column(Text)
    website_url: Mapped[str | None] = mapped_column(Text)
    facebook_url: Mapped[str | None] = mapped_column(Text)
    instagram_url: Mapped[str | None] = mapped_column(Text)
    logo_asset_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("file_assets.id", ondelete="SET NULL"))
    verification_status: Mapped[str] = mapped_column(String(16), nullable=False, server_default="unverified")
    verified_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    verification_reminders_dismissed: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("false"))
    plan_tier: Mapped[str] = mapped_column(String(16), nullable=False, server_default="simple")
    plan_expires_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    removed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    owner: Mapped[User] = relationship(back_populates="agency_profile")
    trips: Mapped[list["Trip"]] = relationship(back_populates="agency")


class AgencyPlanCheckout(Base):
    __tablename__ = "agency_plan_checkouts"
    __table_args__ = (
        CheckConstraint("status IN ('pending', 'paid', 'failed')", name="agency_plan_checkouts_status_check"),
        CheckConstraint("amount_dzd > 0", name="agency_plan_checkouts_amount_check"),
        CheckConstraint("period IN ('monthly', 'yearly')", name="agency_plan_checkouts_period_check"),
    )

    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4)
    agency_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("agency_profiles.id", ondelete="CASCADE"), nullable=False, index=True)
    chargily_checkout_id: Mapped[str | None] = mapped_column(String(80), unique=True)
    checkout_url: Mapped[str | None] = mapped_column(Text)
    amount_dzd: Mapped[int] = mapped_column(Integer, nullable=False)
    period: Mapped[str] = mapped_column(String(16), nullable=False)
    status: Mapped[str] = mapped_column(String(16), nullable=False, server_default="pending")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    paid_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class UserSession(Base):
    __tablename__ = "user_sessions"

    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    refresh_token_hash: Mapped[str] = mapped_column(Text, nullable=False, unique=True)
    device_label: Mapped[str | None] = mapped_column(String(160))
    platform: Mapped[str | None] = mapped_column(String(16))
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    last_used_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    revoked_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())

    user: Mapped[User] = relationship(back_populates="sessions")


class Notification(Base):
    __tablename__ = "notifications"
    __table_args__ = (
        CheckConstraint("push_status IN ('queued', 'sent', 'failed', 'skipped')", name="notifications_push_status_check"),
        CheckConstraint("push_attempts >= 0", name="notifications_push_attempts_nonnegative"),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    recipient_user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False)
    notification_type: Mapped[str] = mapped_column(String(40), nullable=False)
    title: Mapped[str] = mapped_column(String(180), nullable=False)
    body: Mapped[str] = mapped_column(Text, nullable=False)
    data_json: Mapped[dict] = mapped_column(JSONB, nullable=False, server_default=text("'{}'::jsonb"))
    related_trip_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("trips.id", ondelete="SET NULL"))
    related_reservation_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("reservations.id", ondelete="SET NULL"))
    related_announcement_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True))
    read_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    push_status: Mapped[str] = mapped_column(String(12), nullable=False, server_default="queued")
    push_attempts: Mapped[int] = mapped_column(SmallInteger, nullable=False, server_default="0")
    last_push_error: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())

