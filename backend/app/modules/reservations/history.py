"""Account-scoped summaries of trips a traveler joined and which have ended."""

from datetime import datetime, timezone
from uuid import UUID

from pydantic import BaseModel
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.db.models import AgencyProfile, User
from app.db.models_files import FileAsset
from app.db.models_reservations import OCCUPIED_SEAT_STATUSES, Reservation
from app.db.models_trips import Trip, TripMedia, TripMemories
from app.modules.profiles.public_agency import agency_logo_url
from app.modules.trips.service import TripService


class TravelerTripHistoryItem(BaseModel):
    reservation_id: UUID
    trip_id: UUID
    title: str
    description: str
    starts_at: datetime
    ends_at: datetime
    departure_city: str
    departure_location: str
    destination_city: str
    destination_location: str
    price_per_person_dzd: str
    cover_image_url: str | None
    agency_id: UUID | None
    agency_name: str
    agency_logo_url: str | None
    can_review: bool
    has_memories: bool


class TravelerTripHistoryResponse(BaseModel):
    items: list[TravelerTripHistoryItem]
    total: int
    has_more: bool
    offset: int
    limit: int


def traveler_trip_history(db: Session, user_id: UUID, limit: int, offset: int) -> dict:
    filters = (
        Reservation.booker_user_id == user_id,
        Reservation.status.in_(OCCUPIED_SEAT_STATUSES),
        Trip.ends_at <= datetime.now(timezone.utc),
        Trip.status.in_(("published", "completed", "archived")),
        Trip.removed_at.is_(None),
    )
    total = db.scalar(
        select(func.count()).select_from(Reservation)
        .join(Trip, Trip.id == Reservation.trip_id).where(*filters)
    ) or 0
    rows = db.execute(
        select(Reservation.id, Reservation.status, Trip, AgencyProfile, User, TripMemories.trip_id)
        .join(Trip, Trip.id == Reservation.trip_id)
        .join(AgencyProfile, AgencyProfile.id == Trip.agency_id)
        .join(User, User.id == AgencyProfile.owner_user_id)
        .outerjoin(TripMemories, TripMemories.trip_id == Trip.id)
        .where(*filters)
        .order_by(Trip.ends_at.desc(), Trip.id, Reservation.id)
        .limit(limit).offset(offset)
    ).all()
    covers = {}
    if rows:
        assets = db.execute(
            select(TripMedia.trip_id, FileAsset)
            .join(FileAsset, FileAsset.id == TripMedia.file_asset_id)
            .where(
                TripMedia.trip_id.in_([row[2].id for row in rows]),
                TripMedia.is_cover.is_(True),
                FileAsset.purpose == "trip_image",
                FileAsset.visibility == "public",
                FileAsset.asset_status == "active",
            )
        )
        covers = {trip_id: TripService._public_asset_url(asset) for trip_id, asset in assets}
    logos = {}
    items = []
    for reservation_id, status, trip, agency, owner, memories_id in rows:
        public_agency = agency.removed_at is None and owner.deleted_at is None and owner.account_status == "active"
        if agency.id not in logos:
            logos[agency.id] = agency_logo_url(db, agency) if public_agency else None
        items.append({
            "reservation_id": reservation_id,
            "trip_id": trip.id,
            "title": trip.title,
            "description": trip.description,
            "starts_at": trip.starts_at,
            "ends_at": trip.ends_at,
            "departure_city": trip.departure_city,
            "departure_location": trip.departure_location,
            "destination_city": trip.destination_city,
            "destination_location": trip.destination_location,
            "price_per_person_dzd": str(trip.price_per_person_dzd),
            "cover_image_url": covers.get(trip.id),
            "agency_id": agency.id if public_agency else None,
            "agency_name": agency.agency_name,
            "agency_logo_url": logos[agency.id],
            "can_review": public_agency and status == "confirmed",
            "has_memories": memories_id is not None,
        })
    return {"items": items, "total": total, "has_more": offset + len(items) < total, "limit": limit, "offset": offset}
