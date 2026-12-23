from datetime import datetime, timezone
from uuid import UUID, uuid4

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import AgencyProfile, Notification
from app.db.models_announcements import TripAnnouncement
from app.db.models_reservations import Reservation
from app.db.models_trips import Trip
from app.modules.announcements.schemas import AnnouncementCreateRequest
from app.modules.notifications.enqueue import add_notification


class AnnouncementService:
    def __init__(self, db: Session) -> None:
        self.db = db

    def publish(self, owner_user_id: UUID, trip_id: UUID, data: AnnouncementCreateRequest) -> TripAnnouncement:
        trip = self.db.scalar(
            select(Trip).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
                Trip.id == trip_id,
                AgencyProfile.owner_user_id == owner_user_id,
                AgencyProfile.removed_at.is_(None), Trip.removed_at.is_(None),
            ).with_for_update()
        )
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        if trip.status != "published":
            raise AppError("TRIP_NOT_PUBLISHED", "Announcements require a published trip.", status_code=409)

        now = datetime.now(timezone.utc)
        announcement = TripAnnouncement(
            id=uuid4(),
            trip_id=trip.id,
            agency_id=trip.agency_id,
            author_user_id=owner_user_id,
            title=data.title.strip(),
            body=data.body.strip(),
            is_urgent=data.is_urgent,
            announcement_status="published",
            published_at=now,
            created_at=now,
            updated_at=now,
        )
        self.db.add(announcement)
        self.db.flush()

        recipients = set(self.db.scalars(select(Reservation.booker_user_id).where(
            Reservation.trip_id == trip.id,
            Reservation.status == "confirmed",
        )))
        agency = self.db.get(AgencyProfile, trip.agency_id)
        agency_name = agency.agency_name if agency else "The agency"
        for recipient_id in recipients:
            add_notification(self.db, Notification(
                id=uuid4(),
                recipient_user_id=recipient_id,
                notification_type="trip_announcement",
                title=f"{agency_name}: {announcement.title}"[:180],
                body=announcement.body,
                data_json={"trip_id": str(trip.id), "announcement_id": str(announcement.id)},
                related_trip_id=trip.id,
                related_announcement_id=announcement.id,
                created_at=now,
            ))
        self.db.commit()
        self.db.refresh(announcement)
        return announcement

    def list_for_traveler(self, traveler_user_id: UUID, trip_id: UUID) -> list[TripAnnouncement]:
        trip = self.db.get(Trip, trip_id)
        if trip is None or trip.removed_at is not None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        confirmed = self.db.scalar(select(Reservation.id).where(
            Reservation.trip_id == trip_id,
            Reservation.booker_user_id == traveler_user_id,
            Reservation.status == "confirmed",
        ))
        if confirmed is None:
            raise AppError("ANNOUNCEMENT_ACCESS_DENIED", "Announcements are available only to confirmed travelers.", status_code=403)
        return list(self.db.scalars(
            select(TripAnnouncement).where(
                TripAnnouncement.trip_id == trip_id,
                TripAnnouncement.announcement_status == "published",
            ).order_by(TripAnnouncement.published_at.desc(), TripAnnouncement.id)
        ))

    def list_for_agency(self, owner_user_id: UUID, trip_id: UUID) -> list[TripAnnouncement]:
        owned = self.db.scalar(select(Trip.id).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
            Trip.id == trip_id, AgencyProfile.owner_user_id == owner_user_id,
        ))
        if owned is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        return list(self.db.scalars(
            select(TripAnnouncement).where(TripAnnouncement.trip_id == trip_id).order_by(TripAnnouncement.created_at.desc())
        ))
