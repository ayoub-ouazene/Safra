from datetime import datetime
from decimal import Decimal
from uuid import UUID, uuid4

from sqlalchemy import Boolean, CheckConstraint, DateTime, Double, ForeignKey, Integer, Numeric, SmallInteger, String, Text, func, text
from sqlalchemy.dialects.postgresql import ARRAY, UUID as PGUUID
from sqlalchemy.orm import Mapped, mapped_column, relationship

from app.db.models import AgencyProfile, Base


class Trip(Base):
    __tablename__ = "trips"
    __table_args__ = (
        CheckConstraint("(starts_at IS NOT NULL AND ends_at IS NOT NULL) OR "
                        "(status IN ('draft', 'cancelled') AND starts_at IS NULL AND ends_at IS NULL)",
                        name="trips_schedule_required"),
        CheckConstraint("duration_days > 0", name="trips_duration_positive"),
        CheckConstraint("price_per_person_dzd >= 0", name="trips_price_nonnegative"),
        CheckConstraint("capacity > 0", name="trips_capacity_positive"),
        CheckConstraint("max_participants_per_reservation > 0", name="trips_max_participants_positive"),
        CheckConstraint("starts_at <= ends_at", name="trips_date_order"),
        CheckConstraint("status IN ('draft', 'published', 'cancelled', 'completed', 'archived')", name="trips_status_check"),
        CheckConstraint("status <> 'published' OR published_at IS NOT NULL", name="trip_publish_timestamp"),
        CheckConstraint(
            "(departure_latitude IS NULL AND departure_longitude IS NULL) OR "
            "(departure_latitude IS NOT NULL AND departure_longitude IS NOT NULL AND "
            "departure_latitude BETWEEN -90 AND 90 AND departure_longitude BETWEEN -180 AND 180)",
            name="trips_departure_coordinates_check",
        ),
        CheckConstraint(
            "(destination_latitude IS NULL AND destination_longitude IS NULL) OR "
            "(destination_latitude IS NOT NULL AND destination_longitude IS NOT NULL AND "
            "destination_latitude BETWEEN -90 AND 90 AND destination_longitude BETWEEN -180 AND 180)",
            name="trips_destination_coordinates_check",
        ),
    )
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    agency_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("agency_profiles.id", ondelete="RESTRICT"), nullable=False)
    created_by_user_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("users.id", ondelete="RESTRICT"), nullable=False)
    title: Mapped[str] = mapped_column(String(180), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)
    category_code: Mapped[str] = mapped_column(String(40), nullable=False)
    departure_wilaya_code: Mapped[str] = mapped_column(String(2), nullable=False)
    departure_city: Mapped[str] = mapped_column(String(120), nullable=False)
    departure_location: Mapped[str] = mapped_column(Text, nullable=False)
    departure_latitude: Mapped[float | None] = mapped_column(Double)
    departure_longitude: Mapped[float | None] = mapped_column(Double)
    destination_wilaya_code: Mapped[str] = mapped_column(String(2), nullable=False)
    destination_city: Mapped[str] = mapped_column(String(120), nullable=False)
    destination_location: Mapped[str] = mapped_column(Text, nullable=False)
    destination_latitude: Mapped[float | None] = mapped_column(Double)
    destination_longitude: Mapped[float | None] = mapped_column(Double)
    starts_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    ends_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    duration_days: Mapped[int] = mapped_column(SmallInteger, nullable=False)
    price_per_person_dzd: Mapped[Decimal] = mapped_column(Numeric(12, 2), nullable=False)
    capacity: Mapped[int] = mapped_column(Integer, nullable=False)
    allow_companions: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("false"))
    max_participants_per_reservation: Mapped[int] = mapped_column(SmallInteger, nullable=False, server_default="1")
    included_services: Mapped[list[str]] = mapped_column(ARRAY(Text), nullable=False, default=list)
    excluded_services: Mapped[list[str]] = mapped_column(ARRAY(Text), nullable=False, default=list)
    schedule_description: Mapped[str | None] = mapped_column(Text)
    requirements_description: Mapped[str | None] = mapped_column(Text)
    status: Mapped[str] = mapped_column(String(16), nullable=False, server_default="draft")
    published_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    removed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))

    agency: Mapped[AgencyProfile] = relationship(back_populates="trips")
    media: Mapped[list["TripMedia"]] = relationship(back_populates="trip", cascade="all, delete-orphan")


class TripMedia(Base):
    __tablename__ = "trip_media"
    __table_args__ = (CheckConstraint("sort_order >= 0", name="trip_media_sort_order_nonnegative"),)
    id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), primary_key=True, default=uuid4, server_default=text("gen_random_uuid()"))
    trip_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("trips.id", ondelete="CASCADE"), nullable=False)
    file_asset_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("file_assets.id", ondelete="RESTRICT"), nullable=False)
    is_cover: Mapped[bool] = mapped_column(Boolean, nullable=False, server_default=text("false"))
    sort_order: Mapped[int] = mapped_column(SmallInteger, nullable=False, server_default="0")
    alt_text: Mapped[str | None] = mapped_column(String(240))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())

    trip: Mapped[Trip] = relationship(back_populates="media")


class TripMemories(Base):
    __tablename__ = "trip_memories"

    trip_id: Mapped[UUID] = mapped_column(PGUUID(as_uuid=True), ForeignKey("trips.id", ondelete="CASCADE"), primary_key=True)
    folder_url: Mapped[str] = mapped_column(Text, nullable=False)
    folder_id: Mapped[str] = mapped_column(String(160), nullable=False)
    resource_key: Mapped[str | None] = mapped_column(String(256))
    message: Mapped[str | None] = mapped_column(String(500))
    access_status: Mapped[str] = mapped_column(String(24), nullable=False, server_default="unchecked")
    published_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False, server_default=func.now())

    trip: Mapped[Trip] = relationship()

    @property
    def trip_title(self) -> str:
        return self.trip.title
