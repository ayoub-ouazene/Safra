from copy import deepcopy
from datetime import datetime, timezone
from uuid import UUID, uuid4, uuid5

from math import cos, radians

from sqlalchemy import case, func, literal, or_, select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import AgencyProfile, Notification, User
from app.db.models_announcements import TripAnnouncement
from app.db.models_files import FileAsset
from app.db.models_reservations import OCCUPIED_SEAT_STATUSES
from app.db.models_reservations import Reservation, TripFormField, TripFormVersion
from app.db.models_reservations import TripCheckinSession, CheckinEvent, ParticipantCheckin, OfflineCheckinReceipt
from app.db.models_trips import Trip, TripMedia, TripMemories
from app.modules.trips.schemas import AgencyTripResponse, NearbyTripFilters, TripCreate, TripSearchFilters, TripUpdate, trip_duration_days
from app.modules.notifications.enqueue import add_notification


def departure_distance_km(latitude: float, longitude: float):
    lat, lon = Trip.departure_latitude, Trip.departure_longitude
    # Haversine remains stable for close points. Clamp round-off at the antipode.
    a = (func.power(func.sin(func.radians(lat - latitude) / 2), 2)
         + cos(radians(latitude)) * func.cos(func.radians(lat))
         * func.power(func.sin(func.radians(lon - longitude) / 2), 2))
    angle = func.asin(func.sqrt(case((a >= 1, 1.0), (a < 0, 0.0), else_=a)))
    valid = lat.between(-90, 90) & lon.between(-180, 180)
    return case((valid, 12742.0176 * angle))


class TripService:
    def __init__(self, db: Session) -> None:
        self.db = db

    def create_draft(self, owner_user_id: UUID, payload: TripCreate) -> Trip:
        agency = self.db.scalar(select(AgencyProfile).where(AgencyProfile.owner_user_id == owner_user_id))
        if agency is None or agency.removed_at is not None:
            raise AppError("AGENCY_PROFILE_REQUIRED", "Create an agency profile before creating trips.", status_code=409)
        now = datetime.now(timezone.utc)
        trip = Trip(id=uuid4(), agency_id=agency.id, created_by_user_id=owner_user_id,
                    **payload.model_dump(), status="draft", created_at=now, updated_at=now)
        self.db.add(trip)
        try:
            self.db.commit()
        except Exception:
            self.db.rollback()
            raise
        self.db.refresh(trip)
        return trip

    def from_template(self, owner_user_id: UUID, trip_id: UUID, request_id: UUID | None) -> Trip:
        from app.modules.forms.schemas import FormFieldInput
        from app.modules.forms.service import RegistrationFormService

        source = self.get_owned_trip(owner_user_id, trip_id, for_update=True)
        now = datetime.now(timezone.utc)
        # The source row lock serializes concurrent retries of the same copy operation.
        draft_id = uuid5(source.id, f"{owner_user_id}/{request_id}") if request_id else uuid4()
        previous = self.db.get(Trip, draft_id) if request_id else None
        if previous is not None:
            if previous.agency_id != source.agency_id or previous.removed_at is not None:
                raise AppError("TRIP_NOT_FOUND", "Draft was not found.", status_code=404)
            return previous
        end = source.ends_at
        if (source.status not in {"published", "completed", "archived"} or end is None
                or (end if end.tzinfo else end.replace(tzinfo=timezone.utc)) > now):
            raise AppError("TRIP_NOT_FINISHED", "Choose a previous trip as the template.", status_code=409)

        reusable = (
            "title", "description", "category_code", "departure_wilaya_code", "departure_city",
            "departure_location", "departure_latitude", "departure_longitude", "destination_wilaya_code",
            "destination_city", "destination_location", "destination_latitude", "destination_longitude",
            "duration_days", "price_per_person_dzd", "capacity", "allow_companions",
            "max_participants_per_reservation", "included_services", "excluded_services",
            "schedule_description", "requirements_description",
        )
        draft = Trip(id=draft_id, agency_id=source.agency_id, created_by_user_id=owner_user_id,
                     status="draft", **{key: deepcopy(getattr(source, key)) for key in reusable})
        self.db.add(draft)
        self.db.flush()
        images = self.db.scalars(select(TripMedia).join(FileAsset, FileAsset.id == TripMedia.file_asset_id)
            .where(TripMedia.trip_id == source.id, FileAsset.purpose == "trip_image",
                   FileAsset.visibility == "public", FileAsset.asset_status == "active"))
        for image in images:
            self.db.add(TripMedia(id=uuid4(), trip_id=draft.id, file_asset_id=image.file_asset_id,
                                  is_cover=image.is_cover, sort_order=image.sort_order, alt_text=image.alt_text))

        form = RegistrationFormService(self.db).get_agency_form(owner_user_id, source.id)
        if form["id"] is not None:
            version = TripFormVersion(id=uuid4(), trip_id=draft.id, version_number=1, title=form["title"],
                                      instructions=form["instructions"], version_status="draft",
                                      is_current=False, created_by_user_id=owner_user_id)
            self.db.add(version)
            self.db.flush()
            for field in form["fields"]:
                values = {key: deepcopy(getattr(field, key)) for key in FormFieldInput.model_fields}
                self.db.add(TripFormField(id=uuid4(), form_version_id=version.id, **values))
        self.db.commit()
        self.db.refresh(draft)
        return draft

    def get_owned_trip(self, owner_user_id: UUID, trip_id: UUID, *, for_update: bool = False) -> Trip:
        statement = (
            select(Trip).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
                Trip.id == trip_id, AgencyProfile.owner_user_id == owner_user_id,
                Trip.removed_at.is_(None), AgencyProfile.removed_at.is_(None),
            )
        )
        if for_update:
            statement = statement.with_for_update(of=Trip).execution_options(populate_existing=True)
        trip = self.db.scalar(statement)
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        return trip

    def get_cover(self, owner_user_id: UUID, trip_id: UUID) -> dict | None:
        self.get_owned_trip(owner_user_id, trip_id)
        return self.cover(trip_id)

    def cover(self, trip_id: UUID) -> dict | None:
        asset = self.db.scalar(
            select(FileAsset)
            .join(TripMedia, TripMedia.file_asset_id == FileAsset.id)
            .where(
                TripMedia.trip_id == trip_id,
                TripMedia.is_cover.is_(True),
                FileAsset.purpose == "trip_image",
                FileAsset.visibility == "public",
                FileAsset.asset_status == "active",
            )
        )
        return (
            {"file_id": asset.id, "url": self._public_asset_url(asset)}
            if asset
            else None
        )

    def update_draft(self, owner_user_id: UUID, trip_id: UUID, payload: TripUpdate) -> Trip:
        trip = self.get_owned_trip(owner_user_id, trip_id, for_update=True)
        if trip.status != "draft":
            raise AppError("TRIP_STATE_CONFLICT", "Only draft trips can be edited in the MVP.", status_code=409)
        changes = payload.model_dump(exclude_unset=True)
        if changes.keys() & {"starts_at", "ends_at", "duration_days"}:
            start = changes.get("starts_at", trip.starts_at)
            end = changes.get("ends_at", trip.ends_at)
            if start is None or end is None:
                raise AppError("TRIP_DATE_INVALID", "Choose both trip dates.", status_code=422)
            # SQLite reads UTC timestamps without their offsets.
            try:
                changes["duration_days"] = trip_duration_days(
                    start if start.tzinfo else start.replace(tzinfo=timezone.utc),
                    end if end.tzinfo else end.replace(tzinfo=timezone.utc),
                    changes.get("duration_days"),
                )
            except ValueError as exc:
                raise AppError("TRIP_DATE_INVALID", str(exc), status_code=422) from exc
        for key, value in changes.items():
            setattr(trip, key, value)
        if not trip.allow_companions and trip.max_participants_per_reservation != 1:
            raise AppError("PARTICIPANT_LIMIT_INVALID", "Set a participant limit of 1 when companions are disabled.")
        trip.updated_at = datetime.now(timezone.utc)
        self.db.commit()
        self.db.refresh(trip)
        return trip

    def publish(self, owner_user_id: UUID, trip_id: UUID) -> Trip:
        trip = self.get_owned_trip(owner_user_id, trip_id, for_update=True)

        if trip.status != "draft":
            raise AppError("TRIP_STATE_CONFLICT", "Only draft trips can be published.", status_code=409)

        if trip.starts_at is None or trip.ends_at is None:
            raise AppError("TRIP_PUBLICATION_INCOMPLETE", "Choose both trip dates before publishing.", status_code=409)

        form_ready = self.db.scalar(
            select(func.count()).select_from(TripFormVersion).where(
                TripFormVersion.trip_id == trip.id,
                TripFormVersion.is_current.is_(True),
                TripFormVersion.version_status == "published",
            )
        )
        media_rows = list(self.db.scalars(
            select(TripMedia).where(TripMedia.trip_id == trip.id).order_by(TripMedia.sort_order, TripMedia.id)
        ))
        cover_exists = sum(1 for media in media_rows if media.is_cover)
        if not form_ready or not cover_exists:
            raise AppError("TRIP_PUBLICATION_INCOMPLETE", "A published registration form and cover image are required.", status_code=409)
        primary_cover = next((media for media in media_rows if media.is_cover), None)
        file_asset = self.db.get(FileAsset, primary_cover.file_asset_id) if primary_cover else None
        if file_asset is None or file_asset.purpose != "trip_image" or file_asset.visibility != "public" or file_asset.asset_status != "active":
            raise AppError("TRIP_COVER_ASSET_INVALID", "The trip cover must reference an active public trip image.", status_code=409)
        trip.status = "published"
        trip.published_at = datetime.now(timezone.utc)
        trip.updated_at = trip.published_at
        self.db.commit()
        self.db.refresh(trip)
        return trip

    @staticmethod
    def _deletion_eligible(now: datetime):
        eligible_status = ((Trip.status == "draft") & Trip.published_at.is_(None)) | (
            (Trip.status == "published") & (Trip.starts_at > now)
        )
        history = (
            Reservation.trip_id, TripAnnouncement.trip_id, TripCheckinSession.trip_id,
            TripMemories.trip_id, Notification.related_trip_id, CheckinEvent.trip_id,
            ParticipantCheckin.trip_id, OfflineCheckinReceipt.trip_id,
        )
        return eligible_status & ~or_(*(
            select(column).where(column == Trip.id).exists() for column in history
        ))

    def delete_trip(self, owner_user_id: UUID, trip_id: UUID) -> None:
        trip = self.get_owned_trip(owner_user_id, trip_id, for_update=True)
        now = datetime.now(timezone.utc)
        if not self.db.scalar(select(Trip.id).where(Trip.id == trip_id, self._deletion_eligible(now))):
            raise AppError("TRIP_DELETE_CONFLICT", "This trip must be retained.", status_code=409)
        trip.removed_at = trip.updated_at = now
        self.db.commit()

    def cancel_trip(self, owner_user_id: UUID, trip_id: UUID) -> Trip:
        trip = self.get_owned_trip(owner_user_id, trip_id, for_update=True)
        if trip.status in {"cancelled", "completed", "archived"}:
            raise AppError("TRIP_STATE_CONFLICT", "This trip cannot be cancelled from its current state.", status_code=409)
        now = datetime.now(timezone.utc)
        trip.status = "cancelled"
        trip.updated_at = now
        reservations = list(self.db.scalars(select(Reservation).where(
            Reservation.trip_id == trip.id,
            Reservation.status.in_(["pending_review", "confirmed", "waitlisted", "cancellation_requested"]),
        )))
        agency = self.db.get(AgencyProfile, trip.agency_id)
        agency_name = agency.agency_name if agency else "The agency"
        for reservation in reservations:
            add_notification(self.db, Notification(
                id=uuid4(), recipient_user_id=reservation.booker_user_id,
                notification_type="trip_cancelled", title="Trip cancelled",
                body=f"{agency_name} cancelled the trip '{trip.title}'.",
                data_json={"trip_id": str(trip.id), "reservation_id": str(reservation.id)},
                related_trip_id=trip.id, related_reservation_id=reservation.id,
                created_at=now,
            ))
        self.db.commit()
        self.db.refresh(trip)
        return trip

    def list_agency_trips(self, owner_user_id: UUID, *, include_undated: bool = False, include_deletion: bool = False) -> list[AgencyTripResponse]:
        agency = self.db.scalar(select(AgencyProfile).where(AgencyProfile.owner_user_id == owner_user_id))
        if agency is None or agency.removed_at is not None:
            raise AppError("AGENCY_PROFILE_REQUIRED", "Agency profile was not found.", status_code=404)
        query = select(Trip).where(Trip.agency_id == agency.id, Trip.removed_at.is_(None))
        if not include_undated:
            query = query.where(Trip.starts_at.is_not(None))
        trips = list(self.db.scalars(query.order_by(Trip.starts_at.desc().nulls_first(), Trip.created_at.desc())))
        deletable = set(self.db.scalars(select(Trip.id).where(
            Trip.agency_id == agency.id, Trip.removed_at.is_(None), self._deletion_eligible(datetime.now(timezone.utc))
        ))) if include_deletion else set()
        covers = dict(self.db.execute(
            select(TripMedia.trip_id, FileAsset)
            .join(FileAsset, FileAsset.id == TripMedia.file_asset_id)
            .where(
                TripMedia.trip_id.in_([trip.id for trip in trips]),
                TripMedia.is_cover.is_(True),
                FileAsset.purpose == "trip_image",
                FileAsset.visibility == "public",
                FileAsset.asset_status == "active",
            )
        ).all())
        return [
            AgencyTripResponse.model_validate(trip).model_copy(
                update={"cover_image_url": self._public_asset_url(covers[trip.id]) if trip.id in covers else None,
                        "can_delete": trip.id in deletable}
            )
            for trip in trips
        ]

    def list_public_trips(self, filters: TripSearchFilters, traveler_user_id: UUID | None = None) -> dict[str, object]:
        confirmed = (
            select(func.coalesce(func.sum(Reservation.seat_count), 0))
            .where(
                Reservation.trip_id == Trip.id,
                Reservation.status.in_(OCCUPIED_SEAT_STATUSES),
            )
            .scalar_subquery()
        )
        statement = (
            select(Trip, AgencyProfile.agency_name, AgencyProfile.verification_status, confirmed.label("confirmed_seats"))
            .join(AgencyProfile, AgencyProfile.id == Trip.agency_id)
            .join(User, User.id == AgencyProfile.owner_user_id)
            .where(Trip.status == "published", Trip.removed_at.is_(None),
                   AgencyProfile.removed_at.is_(None), User.deleted_at.is_(None),
                   User.account_status == "active", Trip.starts_at > datetime.now(timezone.utc))
        )
        if traveler_user_id is not None:
            statement = statement.where(~select(Reservation.id).where(
                Reservation.trip_id == Trip.id,
                Reservation.booker_user_id == traveler_user_id,
                Reservation.status.in_(OCCUPIED_SEAT_STATUSES),
            ).exists())
        if filters.query:
            pattern = f"%{filters.query}%"
            statement = statement.where(or_(
                Trip.title.ilike(pattern),
                Trip.description.ilike(pattern),
                Trip.departure_city.ilike(pattern),
                Trip.departure_location.ilike(pattern),
                Trip.destination_city.ilike(pattern),
                Trip.destination_location.ilike(pattern),
                AgencyProfile.agency_name.ilike(pattern),
            ))
        for attribute, column in (
            ("departure_wilaya_code", Trip.departure_wilaya_code),
            ("destination_wilaya_code", Trip.destination_wilaya_code),
            ("category_code", Trip.category_code),
            ("duration_days", Trip.duration_days),
        ):
            value = getattr(filters, attribute)
            if value is not None:
                statement = statement.where(column == value)
        if filters.starts_after:
            statement = statement.where(Trip.starts_at >= filters.starts_after)
        if filters.starts_before:
            statement = statement.where(Trip.starts_at <= filters.starts_before)
        if filters.min_price_dzd is not None:
            statement = statement.where(Trip.price_per_person_dzd >= filters.min_price_dzd)
        if filters.max_price_dzd is not None:
            statement = statement.where(Trip.price_per_person_dzd <= filters.max_price_dzd)
        if filters.available_only:
            statement = statement.where((Trip.capacity - confirmed) > 0)
        filtered = statement.subquery()
        min_price, max_price, total = self.db.execute(
            select(
                func.min(filtered.c.price_per_person_dzd),
                func.max(filtered.c.price_per_person_dzd),
                func.count(),
            )
        ).one()
        distance = literal(None).label("distance_km")
        if isinstance(filters, NearbyTripFilters):
            distance = departure_distance_km(filters.reference_latitude, filters.reference_longitude).label("distance_km")
            statement = statement.order_by(distance.asc().nulls_last(), Trip.starts_at, Trip.id)
        elif filters.sort_by == "price_low_to_high":
            statement = statement.order_by(Trip.price_per_person_dzd, Trip.id)
        elif filters.sort_by == "price_high_to_low":
            statement = statement.order_by(Trip.price_per_person_dzd.desc(), Trip.id)
        elif filters.sort_by == "most_available":
            statement = statement.order_by((Trip.capacity - confirmed).desc(), Trip.starts_at, Trip.id)
        else:
            statement = statement.order_by(Trip.starts_at, Trip.id)
        statement = statement.add_columns(distance).limit(filters.limit).offset(filters.offset)
        rows = self.db.execute(statement).all()
        trip_ids = [row[0].id for row in rows]
        covers: dict[UUID, str] = {}
        if trip_ids:
            cover_rows = self.db.execute(
                select(TripMedia.trip_id, FileAsset)
                .join(FileAsset, FileAsset.id == TripMedia.file_asset_id)
                .where(
                    TripMedia.trip_id.in_(trip_ids),
                    TripMedia.is_cover.is_(True),
                    FileAsset.visibility == "public",
                    FileAsset.asset_status == "active",
                )
            )
            covers = {trip_id: self._public_asset_url(asset) for trip_id, asset in cover_rows}
        results = []
        for trip, agency_name, verification_status, seats, distance_km in rows:
            confirmed_seats = int(seats)
            available_seats = max(0, trip.capacity - confirmed_seats)
            results.append({
                "trip": trip,
                "distance_km": distance_km,
                "cover_image_url": covers.get(trip.id),
                "agency_name": agency_name,
                "agency_verification_status": verification_status,
                "confirmed_seats": confirmed_seats,
                "available_seats": available_seats,
            })
        return {
            "items": results,
            "total": int(total or 0),
            "limit": filters.limit,
            "offset": filters.offset,
            "min_price_dzd": min_price,
            "max_price_dzd": max_price,
            "has_more": filters.offset + len(results) < int(total or 0),
        }

    def public_trip_detail(self, trip_id: UUID) -> dict[str, object]:
        from app.modules.profiles.public_agency import agency_logo_url
        confirmed = (
            self.db.scalar(
                select(func.coalesce(func.sum(Reservation.seat_count), 0)).where(
                    Reservation.trip_id == trip_id,
                    Reservation.status.in_(OCCUPIED_SEAT_STATUSES),
                )
            )
            or 0
        )
        row = self.db.execute(
            select(Trip, AgencyProfile)
            .join(AgencyProfile, AgencyProfile.id == Trip.agency_id)
            .join(User, User.id == AgencyProfile.owner_user_id)
            .where(Trip.id == trip_id, Trip.status == "published", Trip.removed_at.is_(None),
                   AgencyProfile.removed_at.is_(None), User.deleted_at.is_(None), User.account_status == "active")
        ).first()
        if row is None:
            raise AppError("TRIP_NOT_FOUND", "Published trip was not found.", status_code=404)
        trip, agency = row
        media_rows = self.db.execute(
            select(TripMedia, FileAsset)
            .join(FileAsset, FileAsset.id == TripMedia.file_asset_id)
            .where(TripMedia.trip_id == trip_id, FileAsset.visibility == "public", FileAsset.asset_status == "active")
            .order_by(TripMedia.sort_order, TripMedia.id)
        ).all()
        media = []
        for item, asset in media_rows:
            media.append({
                "file_id": str(asset.id),
                "url": self._public_asset_url(asset),
                "is_cover": item.is_cover,
                "sort_order": item.sort_order,
                "alt_text": item.alt_text,
            })
        confirmed_seats = int(confirmed)
        return {
            "trip": trip,
            "agency": {"id": str(agency.id), "name": agency.agency_name,
                       "verification_status": agency.verification_status,
                       "contact_phone_e164": agency.contact_phone_e164,
                       "logo_url": agency_logo_url(self.db, agency)},
            "confirmed_seats": confirmed_seats,
            "available_seats": max(0, trip.capacity - confirmed_seats),
            "media": media,
        }

    @staticmethod
    def _public_asset_url(asset: FileAsset) -> str:
        from app.core.config import get_settings

        import cloudinary.utils

        settings = get_settings()
        resource_type = "image" if asset.mime_type.startswith("image/") else "raw"
        url, _ = cloudinary.utils.cloudinary_url(
            asset.object_key,
            cloud_name=settings.cloudinary_cloud_name or asset.bucket_name,
            resource_type=resource_type,
            type="upload",
            secure=settings.cloudinary_secure,
        )
        return url

