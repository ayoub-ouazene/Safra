"""Agency-owned trip attendance. QR values are never persisted."""

from datetime import datetime, timezone
from uuid import UUID

from sqlalchemy import delete, func, select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import AgencyProfile
from app.db.models_reservations import (
    CheckinEvent,
    ParticipantCheckin,
    TripLocationShare,
    Reservation,
    ReservationParticipant,
    TripCheckinSession,
)
from app.db.models_trips import Trip
from app.modules.reservations.passes import validate_pass_code


def _utc(value: datetime) -> datetime:
    return value if value.tzinfo else value.replace(tzinfo=timezone.utc)


class CheckinService:
    def __init__(self, db: Session):
        self.db = db

    def _owned_trip(self, owner_id: UUID, trip_id: UUID, *, lock: bool = False) -> Trip:
        statement = (
            select(Trip)
            .join(AgencyProfile, AgencyProfile.id == Trip.agency_id)
            .where(Trip.id == trip_id, AgencyProfile.owner_user_id == owner_id,
                   Trip.removed_at.is_(None), AgencyProfile.removed_at.is_(None))
        )
        if lock:
            statement = statement.with_for_update(of=Trip)
        trip = self.db.scalar(statement)
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        return trip

    @staticmethod
    def _state(trip: Trip, session: TripCheckinSession | None, now: datetime) -> str:
        if trip.status == "cancelled":
            return "cancelled"
        if trip.status != "published" or now >= _utc(trip.ends_at):
            return "expired"
        if session is None:
            return "not_started"
        return "ended" if session.ended_at is not None else "open"

    def _event(self, trip_id: UUID, actor_id: UUID, action: str, participant_id: UUID | None = None, reason: str | None = None) -> None:
        self.db.add(CheckinEvent(trip_id=trip_id, actor_user_id=actor_id, action=action, participant_id=participant_id, reason=reason, created_at=datetime.now(timezone.utc)))

    def start(self, owner_id: UUID, trip_id: UUID) -> dict:
        trip = self._owned_trip(owner_id, trip_id, lock=True)
        now = datetime.now(timezone.utc)
        session = self.db.scalar(select(TripCheckinSession).where(TripCheckinSession.trip_id == trip_id).with_for_update())
        state = self._state(trip, session, now)
        if state in {"expired", "cancelled"}:
            raise AppError("CHECKIN_UNAVAILABLE", "Check-in is unavailable for this trip.", status_code=409)
        if state != "open":
            if session is None:
                self.db.add(TripCheckinSession(trip_id=trip_id, started_at=now, started_by_user_id=owner_id))
                action = "started"
            else:
                session.ended_at = None
                session.ended_by_user_id = None
                action = "reopened"
            self._event(trip_id, owner_id, action)
            self.db.commit()
        return self.summary(owner_id, trip_id)

    def end(self, owner_id: UUID, trip_id: UUID) -> dict:
        trip = self._owned_trip(owner_id, trip_id, lock=True)
        now = datetime.now(timezone.utc)
        session = self.db.scalar(select(TripCheckinSession).where(TripCheckinSession.trip_id == trip_id).with_for_update())
        if self._state(trip, session, now) != "open":
            raise AppError("CHECKIN_NOT_OPEN", "Check-in is not open.", status_code=409)
        session.ended_at = now
        session.ended_by_user_id = owner_id
        self._event(trip_id, owner_id, "ended")
        self.db.commit()
        return self.summary(owner_id, trip_id)

    def _require_open(self, owner_id: UUID, trip_id: UUID) -> Trip:
        trip = self._owned_trip(owner_id, trip_id, lock=True)
        session = self.db.scalar(select(TripCheckinSession).where(TripCheckinSession.trip_id == trip_id).with_for_update())
        if self._state(trip, session, datetime.now(timezone.utc)) != "open":
            raise AppError("CHECKIN_NOT_OPEN", "Start check-in for this trip first.", status_code=409)
        return trip

    def _participant(self, trip_id: UUID, participant_id: UUID) -> tuple[ReservationParticipant, Reservation]:
        row = self.db.execute(
            select(ReservationParticipant, Reservation)
            .join(Reservation, Reservation.id == ReservationParticipant.reservation_id)
            .where(
                ReservationParticipant.id == participant_id,
                Reservation.trip_id == trip_id,
                Reservation.status == "confirmed",
            )
        ).first()
        if row is None:
            raise AppError("CHECKIN_PARTICIPANT_INVALID", "This person is not confirmed for this trip.", status_code=422)
        return row[0], row[1]

    def _mark(self, owner_id: UUID, trip_id: UUID, participant_id: UUID, method: str) -> dict:
        person, reservation = self._participant(trip_id, participant_id)
        result, row = self._record(owner_id, trip_id, participant_id, method)
        self.db.commit()
        return self._result(result, person, reservation, row)

    def _record(self, owner_id: UUID, trip_id: UUID, participant_id: UUID, method: str) -> tuple[str, ParticipantCheckin]:
        row = self.db.get(ParticipantCheckin, participant_id)
        if row is not None and row.checked_in_at is not None:
            return "already_checked_in", row
        now = datetime.now(timezone.utc)
        if row is None:
            row = ParticipantCheckin(participant_id=participant_id, trip_id=trip_id)
            self.db.add(row)
        row.checked_in_at = now
        row.checked_in_by_user_id = owner_id
        row.method = method
        self._event(trip_id, owner_id, "checked_in", participant_id)
        return "checked_in", row

    @staticmethod
    def _result(result: str, person: ReservationParticipant, reservation: Reservation, row: ParticipantCheckin) -> dict:
        return {
            "result": result,
            "participant_id": person.id,
            "full_name": person.full_name,
            "reservation_id": reservation.id,
            "participant_order": person.participant_order,
            "checked_in_at": row.checked_in_at,
        }

    def scan(self, owner_id: UUID, trip_id: UUID, code: str) -> dict:
        self._require_open(owner_id, trip_id)
        ticket = validate_pass_code(self.db, code)
        if ticket is None:
            raise AppError("CHECKIN_INVALID_TICKET", "This trip ticket is invalid or inactive.", status_code=422)
        self._participant(trip_id, ticket.participant_id)
        return self._mark(owner_id, trip_id, ticket.participant_id, "qr")

    def manual(self, owner_id: UUID, trip_id: UUID, participant_id: UUID) -> dict:
        self._require_open(owner_id, trip_id)
        return self._mark(owner_id, trip_id, participant_id, "manual")

    def undo(self, owner_id: UUID, trip_id: UUID, participant_id: UUID, reason: str | None) -> dict:
        self._require_open(owner_id, trip_id)
        person, reservation = self._participant(trip_id, participant_id)
        row = self.db.get(ParticipantCheckin, participant_id)
        if row is None or row.checked_in_at is None:
            raise AppError("CHECKIN_NOT_FOUND", "This person is not checked in.", status_code=409)
        self.db.execute(delete(TripLocationShare).where(TripLocationShare.participant_id == participant_id))
        row.checked_in_at = None
        row.checked_in_by_user_id = None
        row.method = None
        self._event(trip_id, owner_id, "undone", participant_id, reason)
        self.db.commit()
        return self._result("undone", person, reservation, row)

    def summary(self, owner_id: UUID, trip_id: UUID, *, query: str | None = None, status: str | None = None, limit: int = 50, offset: int = 0) -> dict:
        trip = self._owned_trip(owner_id, trip_id)
        if trip.ends_at is None:
            raise AppError("CHECKIN_UNAVAILABLE", "Choose trip dates before check-in.", status_code=409)
        session = self.db.get(TripCheckinSession, trip_id)
        eligible = (
            select(ReservationParticipant, Reservation, ParticipantCheckin)
            .join(Reservation, Reservation.id == ReservationParticipant.reservation_id)
            .outerjoin(ParticipantCheckin, ParticipantCheckin.participant_id == ReservationParticipant.id)
            .where(Reservation.trip_id == trip_id, Reservation.status == "confirmed")
        )
        base = eligible.order_by(None).subquery()
        total = self.db.scalar(select(func.count()).select_from(base)) or 0
        checked_in = self.db.scalar(select(func.count()).select_from(base).where(base.c.checked_in_at.is_not(None))) or 0
        if query:
            literal_query = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            eligible = eligible.where(ReservationParticipant.full_name.ilike(f"%{literal_query}%", escape="\\"))
        if status == "checked_in":
            eligible = eligible.where(ParticipantCheckin.checked_in_at.is_not(None))
        elif status == "not_checked_in":
            eligible = eligible.where(ParticipantCheckin.checked_in_at.is_(None))
        filtered_total = self.db.scalar(select(func.count()).select_from(eligible.order_by(None).subquery())) or 0
        rows = self.db.execute(eligible.order_by(ReservationParticipant.full_name, ReservationParticipant.id).limit(limit).offset(offset)).all()
        return {
            "state": self._state(trip, session, datetime.now(timezone.utc)),
            "trip_title": trip.title,
            "trip_ends_at": trip.ends_at,
            "started_at": session.started_at if session else None,
            "ended_at": session.ended_at if session else None,
            "total": total,
            "checked_in": checked_in,
            "not_checked_in": total - checked_in,
            "filtered_total": filtered_total,
            "items": [
                {
                    "participant_id": person.id,
                    "reservation_id": reservation.id,
                    "full_name": person.full_name,
                    "participant_order": person.participant_order,
                    "is_primary": person.is_primary,
                    "checked_in_at": record.checked_in_at if record else None,
                }
                for person, reservation, record in rows
            ],
        }
