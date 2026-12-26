from datetime import date, datetime
from uuid import UUID, uuid4

from app.db.models import Base
from sqlalchemy import (
    Boolean,
    CheckConstraint,
    Date,
    DateTime,
    ForeignKey,
    ForeignKeyConstraint,
    Index,
    Integer,
    SmallInteger,
    String,
    Text,
    UniqueConstraint,
    column,
    func,
    text,
)
from sqlalchemy.dialects.postgresql import ARRAY, JSONB
from sqlalchemy.dialects.postgresql import UUID as PGUUID
from sqlalchemy.orm import Mapped, mapped_column

ACTIVE_RESERVATION_STATUSES = ("pending_review", "confirmed", "waitlisted", "cancellation_requested")
ACTIVE_RESERVATION_INDEX = "uq_reservations_active_trip_booker"
OCCUPIED_SEAT_STATUSES = ("confirmed", "cancellation_requested")


class Reservation(Base):
    __tablename__ = "reservations"
    __table_args__ = (
        CheckConstraint("seat_count > 0", name="reservations_seat_count_positive"),
        CheckConstraint("status IN ('pending_review', 'confirmed', 'rejected', 'waitlisted', 'cancellation_requested', 'cancelled_by_traveler', 'cancelled_by_agency')", name="reservations_status_check"),
        CheckConstraint("status <> 'waitlisted' OR waitlisted_at IS NOT NULL", name="reservation_waitlist_timestamp"),
        CheckConstraint("status NOT IN ('cancelled_by_traveler', 'cancelled_by_agency') OR cancelled_at IS NOT NULL", name="reservation_cancel_timestamp"),
        UniqueConstraint("id", "form_version_id"),
        ForeignKeyConstraint(["form_version_id", "trip_id"], ["trip_form_versions.id", "trip_form_versions.trip_id"], ondelete="RESTRICT"),
        Index(
            ACTIVE_RESERVATION_INDEX, "trip_id", "booker_user_id", unique=True,
            postgresql_where=column("status").in_(ACTIVE_RESERVATION_STATUSES),
        ).ddl_if(dialect="postgresql"),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    reference_code: Mapped[str] = mapped_column(String(32), nullable=False, unique=True)
    trip_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("trips.id", ondelete="RESTRICT"), nullable=False)
    booker_user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="RESTRICT"), nullable=False)
    form_version_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), nullable=False)
    idempotency_key: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True))
    seat_count: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    status: Mapped[str] = mapped_column(String(32), nullable=False, server_default="pending_review")
    submitted_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    reviewed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    reviewed_by_user_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="SET NULL"))
    rejection_reason: Mapped[str | None] = mapped_column(Text)
    waitlisted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    cancellation_reason: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class AgencyReview(Base):
    __tablename__ = "agency_reviews"
    __table_args__ = (CheckConstraint("rating BETWEEN 1 AND 5", name="agency_reviews_rating_range"),)

    reservation_id: Mapped[UUID] = mapped_column(ForeignKey("reservations.id", ondelete="CASCADE"), primary_key=True)
    rating: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    comment: Mapped[str | None] = mapped_column(String(1500))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class TripFormVersion(Base):
    __tablename__ = "trip_form_versions"
    __table_args__ = (
        CheckConstraint("version_number > 0", name="trip_form_versions_number_positive"),
        CheckConstraint("version_status IN ('draft', 'published', 'disabled')", name="trip_form_versions_status_check"),
        CheckConstraint("NOT is_current OR version_status = 'published'", name="form_current_must_be_published"),
        CheckConstraint("version_status <> 'published' OR published_at IS NOT NULL", name="form_published_timestamp"),
        UniqueConstraint("trip_id", "version_number"),
        UniqueConstraint("id", "trip_id"),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    trip_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("trips.id", ondelete="CASCADE"), nullable=False)
    version_number: Mapped[int] = mapped_column(Integer, nullable=False)
    title: Mapped[str] = mapped_column(String(180), nullable=False)
    instructions: Mapped[str | None] = mapped_column(Text)
    version_status: Mapped[str] = mapped_column(String(12), nullable=False, server_default="draft")
    is_current: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("false"))
    created_by_user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="RESTRICT"), nullable=False)
    published_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class TripFormField(Base):
    __tablename__ = "trip_form_fields"
    __table_args__ = (
        CheckConstraint("field_type IN ('text', 'textarea', 'number', 'phone', 'email', 'date', 'single_choice', 'multiple_choice', 'file')", name="trip_form_fields_type_check"),
        CheckConstraint("answer_scope IN ('booking', 'participant')", name="trip_form_fields_scope_check"),
        CheckConstraint("sort_order >= 0", name="trip_form_fields_sort_order_nonnegative"),
        CheckConstraint("max_file_count IS NULL OR max_file_count BETWEEN 1 AND 5", name="trip_form_fields_file_count_limit"),
        UniqueConstraint("form_version_id", "field_key"),
        UniqueConstraint("id", "form_version_id"),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    form_version_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("trip_form_versions.id", ondelete="CASCADE"), nullable=False)
    field_key: Mapped[str] = mapped_column(String(80), nullable=False)
    label: Mapped[str] = mapped_column(String(180), nullable=False)
    help_text: Mapped[str | None] = mapped_column(Text)
    placeholder: Mapped[str | None] = mapped_column(String(180))
    field_type: Mapped[str] = mapped_column(String(24), nullable=False)
    answer_scope: Mapped[str] = mapped_column(String(16), nullable=False, server_default="participant")
    is_required: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("false"))
    options_json: Mapped[dict | list] = mapped_column(JSONB, nullable=False, server_default=text("'[]'::jsonb"))
    validation_json: Mapped[dict] = mapped_column(JSONB, nullable=False, server_default=text("'{}'::jsonb"))
    sort_order: Mapped[int] = mapped_column(SmallInteger, nullable=False, server_default="0")
    is_active: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("true"))
    allowed_mime_types: Mapped[list[str]] = mapped_column(ARRAY(Text), nullable=False, server_default=text("ARRAY[]::TEXT[]"))
    max_file_count: Mapped[int | None] = mapped_column(SmallInteger)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class ReservationParticipant(Base):
    __tablename__ = "reservation_participants"
    __table_args__ = (
        CheckConstraint("participant_order > 0", name="reservation_participants_order_positive"),
        UniqueConstraint("reservation_id", "participant_order"),
        UniqueConstraint("id", "reservation_id"),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    reservation_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("reservations.id", ondelete="CASCADE"), nullable=False)
    participant_order: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    is_primary: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("false"))
    linked_user_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="SET NULL"))
    full_name: Mapped[str] = mapped_column(String(160), nullable=False)
    phone_e164: Mapped[str | None] = mapped_column(String(20))
    email: Mapped[str | None] = mapped_column(String(254))
    date_of_birth: Mapped[date | None] = mapped_column(Date)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class ReservationPass(Base):
    __tablename__ = "reservation_passes"
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    participant_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("reservation_participants.id", ondelete="CASCADE"), nullable=False, unique=True)
    issued_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class TripCheckinSession(Base):
    __tablename__ = "trip_checkin_sessions"
    trip_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("trips.id", ondelete="CASCADE"), primary_key=True)
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    started_by_user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id"), nullable=False)
    ended_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    ended_by_user_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id"))


class ParticipantCheckin(Base):
    __tablename__ = "participant_checkins"
    participant_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("reservation_participants.id", ondelete="CASCADE"), primary_key=True)
    trip_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("trips.id", ondelete="CASCADE"), nullable=False)
    checked_in_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    checked_in_by_user_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id"))
    method: Mapped[str | None] = mapped_column(String(12))


class TripLocationShare(Base):
    __tablename__ = "trip_location_shares"
    participant_id: Mapped[UUID] = mapped_column(ForeignKey("participant_checkins.participant_id", ondelete="CASCADE"), primary_key=True)
    key_digest: Mapped[str] = mapped_column(String(64), nullable=False, unique=True)
    checked_in_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    expires_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, index=True)
    updated_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    latitude: Mapped[float | None]
    longitude: Mapped[float | None]
    accuracy: Mapped[float | None]


class CheckinEvent(Base):
    __tablename__ = "checkin_events"
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    trip_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("trips.id", ondelete="CASCADE"), nullable=False)
    participant_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("reservation_participants.id", ondelete="SET NULL"))
    actor_user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id"), nullable=False)
    action: Mapped[str] = mapped_column(String(20), nullable=False)
    reason: Mapped[str | None] = mapped_column(String(500))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class OfflineCheckinReceipt(Base):
    __tablename__ = "offline_checkin_receipts"

    trip_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("trips.id", ondelete="CASCADE"), primary_key=True)
    operation_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True)
    actor_user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id"), nullable=False)
    request_digest: Mapped[str] = mapped_column(String(64), nullable=False)
    result: Mapped[str] = mapped_column(String(40), nullable=False)


class ReservationAnswer(Base):
    __tablename__ = "reservation_answers"
    __table_args__ = (
        ForeignKeyConstraint(["reservation_id", "form_version_id"], ["reservations.id", "reservations.form_version_id"], ondelete="CASCADE"),
        ForeignKeyConstraint(["form_field_id", "form_version_id"], ["trip_form_fields.id", "trip_form_fields.form_version_id"], ondelete="RESTRICT"),
        ForeignKeyConstraint(["participant_id", "reservation_id"], ["reservation_participants.id", "reservation_participants.reservation_id"], ondelete="CASCADE"),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    reservation_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), nullable=False)
    form_version_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), nullable=False)
    form_field_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), nullable=False)
    participant_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True))
    answer_value: Mapped[dict | list | str | int | float | bool | None] = mapped_column(JSONB)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class ReservationAnswerFile(Base):
    __tablename__ = "reservation_answer_files"
    __table_args__ = (
        CheckConstraint("sort_order >= 0", name="reservation_answer_files_sort_nonnegative"),
        UniqueConstraint("answer_id", "file_asset_id"),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    answer_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("reservation_answers.id", ondelete="CASCADE"), nullable=False)
    file_asset_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("file_assets.id", ondelete="RESTRICT"), nullable=False)
    sort_order: Mapped[int] = mapped_column(SmallInteger, nullable=False, server_default="0")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


class ReservationStatusHistory(Base):
    __tablename__ = "reservation_status_history"
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    reservation_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("reservations.id", ondelete="CASCADE"), nullable=False)
    from_status: Mapped[str | None] = mapped_column(String(28))
    to_status: Mapped[str] = mapped_column(String(28), nullable=False)
    changed_by_user_id: Mapped[UUID | None] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="SET NULL"))
    reason: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())


