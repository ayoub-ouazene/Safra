"""Revision-checked operational updates to upcoming published trips."""

from datetime import UTC, datetime, timedelta
from uuid import UUID

from app.core.errors import AppError
from app.db.models import Notification, User
from app.db.models_reservations import (
    ACTIVE_RESERVATION_STATUSES,
    Reservation,
    ReservationParticipant,
    TripCheckinSession,
)
from app.db.models_trips import Trip
from app.modules.notifications.enqueue import add_notification
from app.modules.trips.schemas import (
    PublishedTripDetails,
    PublishedTripUpdate,
    trip_duration_days,
)
from app.modules.trips.service import TripService
from sqlalchemy import literal, or_, select
from sqlalchemy.orm import Session

SCHEDULE = {"starts_at", "ends_at"}
DESCRIPTIVE = {"title", "description"}
FIELD_LABELS = {
    "title": "trip title",
    "description": "description",
    "starts_at": "departure date and time",
    "ends_at": "return date and time",
    "departure_wilaya_code": "departure wilaya",
    "departure_city": "departure city",
    "departure_location": "meeting point",
    "departure_latitude": "precise departure location",
    "departure_longitude": "precise departure location",
    "destination_wilaya_code": "destination wilaya",
    "destination_city": "destination city",
    "destination_location": "destination location",
    "destination_latitude": "precise destination location",
    "destination_longitude": "precise destination location",
}


def _utc(value: datetime) -> datetime:
    return value.astimezone(UTC) if value.tzinfo else value.replace(tzinfo=UTC)


def _revision(trip: Trip) -> str:
    return _utc(trip.updated_at).isoformat(timespec="microseconds")


class PublishedTripUpdates:
    def __init__(self, db: Session) -> None:
        self.db = db

    def read(self, owner: UUID, trip_id: UUID) -> PublishedTripDetails:
        trip = TripService(self.db).get_owned_trip(owner, trip_id)
        self._require_upcoming(trip, datetime.now(UTC))
        return self.details(trip, self._checkin_started(trip.id))

    def update(
        self, owner: UUID, trip_id: UUID, payload: PublishedTripUpdate
    ) -> tuple[PublishedTripDetails, bool]:
        try:
            trip, checkin_started, changed, has_notifications = self.apply(
                owner, trip_id, payload
            )
            result = self.details(trip, checkin_started)
            if changed:
                self.db.commit()
            return result, has_notifications
        except Exception:
            self.db.rollback()
            raise

    def apply(
        self,
        owner: UUID,
        trip_id: UUID,
        payload: PublishedTripUpdate,
        *,
        cover_change: bool = False,
    ) -> tuple[Trip, bool, bool, bool]:
        """Apply under the trip lock. The caller commits with any media changes."""
        # Booking, cancellation and check-in take this same row lock.
        trip = TripService(self.db).get_owned_trip(owner, trip_id, for_update=True)
        now = datetime.now(UTC)
        self._require_upcoming(trip, now)
        checkin_started = self._checkin_started(trip.id)
        changes = {
            field: value
            for field, value in payload.model_dump(
                exclude_unset=True, exclude={"expected_revision"}
            ).items()
            if value
            != (
                _utc(getattr(trip, field))
                if field in SCHEDULE
                else getattr(trip, field)
            )
        }
        if not changes and not cover_change:
            return trip, checkin_started, False, False
        if payload.expected_revision != _revision(trip):
            raise AppError(
                "TRIP_REVISION_CONFLICT",
                "Reload the trip before editing it again.",
                status_code=409,
            )
        if checkin_started and changes.keys() - DESCRIPTIVE:
            raise AppError(
                "TRIP_CHECKIN_STARTED",
                "The trip schedule and locations are locked after check-in starts.",
                status_code=409,
            )

        if changes.keys() & SCHEDULE:
            start = changes.get("starts_at", _utc(trip.starts_at))
            end = changes.get("ends_at", _utc(trip.ends_at))
            if start <= now:
                raise AppError(
                    "TRIP_DATE_INVALID",
                    "Departure must be in the future.",
                    status_code=422,
                )
            try:
                duration = trip_duration_days(start, end, None)
            except ValueError as error:
                raise AppError(
                    "TRIP_DATE_INVALID", str(error), status_code=422
                ) from error
            trip.duration_days = duration
        for field, value in changes.items():
            setattr(trip, field, value)
        self.bump_revision(trip, now)
        if not changes:
            return trip, checkin_started, True, False
        recipients = self._recipients(trip.id)
        fields = list(changes)
        changed = ", ".join(dict.fromkeys(FIELD_LABELS[field] for field in fields))
        for user_id, reservation_id in recipients.items():
            add_notification(
                self.db,
                Notification(
                    recipient_user_id=user_id,
                    notification_type="trip_updated",
                    title="Trip updated",
                    body=f"{trip.title} was updated. Changed details: {changed}. Open Safra for the latest information.",
                    data_json={"trip_title": trip.title, "changed_fields": fields},
                    related_trip_id=trip.id,
                    related_reservation_id=reservation_id,
                    created_at=now,
                ),
            )
        return trip, checkin_started, True, bool(recipients)

    @staticmethod
    def bump_revision(trip: Trip, now: datetime) -> None:
        trip.updated_at = max(now, _utc(trip.updated_at) + timedelta(microseconds=1))

    def _checkin_started(self, trip_id: UUID) -> bool:
        return self.db.get(TripCheckinSession, trip_id) is not None

    @staticmethod
    def _require_upcoming(trip: Trip, now: datetime) -> None:
        if trip.status != "published" or _utc(trip.starts_at) <= now:
            raise AppError(
                "TRIP_STATE_CONFLICT",
                "Only upcoming published trips can be edited.",
                status_code=409,
            )

    def details(self, trip: Trip, checkin_started: bool) -> PublishedTripDetails:
        return PublishedTripDetails(
            trip=trip,
            revision=_revision(trip),
            operations_locked=checkin_started,
            cover=TripService(self.db).cover(trip.id),
        )

    def _recipients(self, trip_id: UUID) -> dict[UUID, UUID | None]:
        active = (
            select(Reservation.id, Reservation.booker_user_id)
            .where(
                Reservation.trip_id == trip_id,
                Reservation.status.in_(ACTIVE_RESERVATION_STATUSES),
            )
            .cte()
        )
        bookers = select(
            active.c.booker_user_id.label("user_id"),
            active.c.id.label("reservation_id"),
        )
        companions = (
            select(ReservationParticipant.linked_user_id, literal(None))
            .join(
                active,
                active.c.id == ReservationParticipant.reservation_id,
            )
            .where(ReservationParticipant.linked_user_id.is_not(None))
        )
        targets = bookers.union_all(companions).subquery()
        rows = self.db.execute(
            select(targets.c.user_id, targets.c.reservation_id)
            .join(User, User.id == targets.c.user_id)
            .where(
                User.account_type == "traveler",
                User.account_status == "active",
                or_(
                    targets.c.reservation_id.is_not(None),
                    User.email_verified_at.is_not(None),
                ),
            )
            .order_by(targets.c.reservation_id.desc().nulls_last())
        )
        recipients: dict[UUID, UUID | None] = {}
        for user_id, reservation_id in rows:
            recipients.setdefault(user_id, reservation_id)
        return recipients
