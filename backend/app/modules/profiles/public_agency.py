"""Read-only, deliberately limited agency information for trip viewers."""

from datetime import datetime, timezone
from uuid import UUID

import cloudinary.utils
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import AppError
from app.db.models import AgencyProfile, User
from app.db.models_files import FileAsset
from app.db.models_trips import Trip, TripMedia
from app.modules.trips.service import TripService


def agency_logo_url(db: Session, agency: AgencyProfile) -> str | None:
    if agency.logo_asset_id is None:
        return None
    logo = db.scalar(
        select(FileAsset).where(
            FileAsset.id == agency.logo_asset_id,
            FileAsset.purpose == "agency_logo",
            FileAsset.asset_status == "active",
            FileAsset.uploaded_by_user_id == agency.owner_user_id,
        )
    )
    if logo is None or not logo.mime_type.startswith("image/"):
        return None
    settings = get_settings()
    return cloudinary.utils.cloudinary_url(
        logo.object_key,
        cloud_name=settings.cloudinary_cloud_name or logo.bucket_name,
        api_secret=settings.cloudinary_api_secret,
        resource_type="image",
        type="authenticated",
        sign_url=True,
        secure=True,
        expires_at=int(datetime.now(timezone.utc).timestamp()) + 3600,
    )[0]


def public_agency_profile(
    db: Session,
    agency_id: UUID,
    limit: int,
    offset: int,
    current_limit: int,
    current_offset: int,
    source_trip_id: UUID | None,
) -> dict:
    agency = db.scalar(
        select(AgencyProfile)
        .join(User, User.id == AgencyProfile.owner_user_id)
        .where(
            AgencyProfile.id == agency_id,
            AgencyProfile.removed_at.is_(None),
            User.deleted_at.is_(None),
            User.account_status == "active",
        )
    )
    if agency is None:
        raise AppError("AGENCY_NOT_FOUND", "Agency profile was not found.", status_code=404)

    logo_url = agency_logo_url(db, agency)

    now = datetime.now(timezone.utc)
    past = (
        Trip.agency_id == agency_id,
        Trip.status.in_(("published", "completed")),
        Trip.removed_at.is_(None),
        Trip.ends_at < now,
    )
    total = db.scalar(select(func.count()).select_from(Trip).where(*past)) or 0
    trips = list(db.scalars(
        select(Trip).where(*past).order_by(Trip.ends_at.desc(), Trip.id).limit(limit).offset(offset)
    ))
    available = (
        Trip.agency_id == agency_id,
        Trip.status == "published",
        Trip.removed_at.is_(None),
        Trip.starts_at > now,
    )
    if source_trip_id is not None:
        available += (Trip.id != source_trip_id,)
    current_total = db.scalar(select(func.count()).select_from(Trip).where(*available)) or 0
    current_trips = list(db.scalars(
        select(Trip).where(*available).order_by(Trip.starts_at, Trip.id)
        .limit(current_limit).offset(current_offset)
    ))
    covers: dict[UUID, str] = {}
    shown_trips = [*current_trips, *trips]
    if shown_trips:
        cover_rows = db.execute(
            select(TripMedia.trip_id, FileAsset)
            .join(FileAsset, FileAsset.id == TripMedia.file_asset_id)
            .where(
                TripMedia.trip_id.in_([trip.id for trip in shown_trips]),
                TripMedia.is_cover.is_(True),
                FileAsset.purpose == "trip_image",
                FileAsset.visibility == "public",
                FileAsset.asset_status == "active",
            )
        )
        covers = {trip_id: TripService._public_asset_url(asset) for trip_id, asset in cover_rows}

    def summary(trip: Trip) -> dict:
        return {
            "id": trip.id,
            "title": trip.title,
            "description": trip.description,
            "departure_city": trip.departure_city,
            "departure_location": trip.departure_location,
            "destination_city": trip.destination_city,
            "destination_location": trip.destination_location,
            "starts_at": trip.starts_at,
            "ends_at": trip.ends_at,
            "price_per_person_dzd": str(trip.price_per_person_dzd),
            "capacity": trip.capacity,
            "cover_image_url": covers.get(trip.id),
        }

    return {
        "agency_id": agency.id,
        "agency_name": agency.agency_name,
        "verification_status": agency.verification_status,
        "description": agency.description,
        "wilaya_code": agency.wilaya_code,
        "city": agency.city,
        "website_url": agency.website_url,
        "facebook_url": agency.facebook_url,
        "instagram_url": agency.instagram_url,
        "logo_url": logo_url,
        "previous_trips": [summary(trip) for trip in trips],
        "previous_trips_total": total,
        "previous_trips_has_more": offset + len(trips) < total,
        "current_trips": [summary(trip) for trip in current_trips],
        "current_trips_total": current_total,
        "current_trips_has_more": current_offset + len(current_trips) < current_total,
    }
