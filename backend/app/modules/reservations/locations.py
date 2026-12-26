"""Voluntary, trip-scoped location sharing. Never append a trail of fixes."""
import hashlib
import secrets
from datetime import datetime, timedelta, timezone
from uuid import UUID

from fastapi import APIRouter, Depends, Header, Response
from pydantic import BaseModel, Field
from sqlalchemy import delete, select
from sqlalchemy.orm import Session, aliased

from app.core.dependencies import require_account_type
from app.core.errors import AppError
from app.db.models import AgencyProfile, User
from app.db.models_reservations import (
    ParticipantCheckin, Reservation, ReservationAnswer, ReservationParticipant,
    TripFormField, TripLocationShare,
)
from app.db.models_trips import Trip
from app.db.session import get_db
from app.modules.forms.schemas import LOCATION_KEY
from app.modules.billing.access import active_pro_agency, has_active_pro

FRESH = timedelta(seconds=90)
IDLE = timedelta(minutes=5)


def _private(response: Response):
    response.headers["Cache-Control"] = "private, no-store"


router = APIRouter(tags=["trip locations"], dependencies=[Depends(_private)])


def _utc(value: datetime) -> datetime:
    return value if value.tzinfo else value.replace(tzinfo=timezone.utc)


def _open(trip: Trip, agency: AgencyProfile, now: datetime) -> bool:
    return (trip.status == "published" and trip.removed_at is None
            and agency.removed_at is None and has_active_pro(agency)
            and _utc(trip.starts_at) <= now < _utc(trip.ends_at))


def _end(trip: Trip, agency: AgencyProfile) -> datetime:
    end = _utc(trip.ends_at)
    return min(end, _utc(agency.plan_expires_at)) if agency.plan_expires_at else end


def _consent(db: Session, reservation: Reservation) -> bool:
    answer = db.scalar(select(ReservationAnswer.answer_value)
        .join(TripFormField, TripFormField.id == ReservationAnswer.form_field_id)
        .where(ReservationAnswer.reservation_id == reservation.id,
               ReservationAnswer.participant_id.is_(None),
               TripFormField.form_version_id == reservation.form_version_id,
               TripFormField.field_key == LOCATION_KEY, TripFormField.is_active.is_(True),
               TripFormField.answer_scope == "booking", TripFormField.is_required.is_(False)))
    return answer == "yes"


def can_share(db: Session, reservation: Reservation, trip: Trip) -> bool:
    return (reservation.status == "confirmed"
            and _open(trip, db.get(AgencyProfile, trip.agency_id), datetime.now(timezone.utc))
            and _consent(db, reservation))


def _eligible():
    owner = aliased(User)
    return (select(ParticipantCheckin, Reservation, Trip, AgencyProfile)
        .join(ReservationParticipant, ReservationParticipant.id == ParticipantCheckin.participant_id)
        .join(Reservation, Reservation.id == ReservationParticipant.reservation_id)
        .join(Trip, Trip.id == Reservation.trip_id)
        .join(AgencyProfile, AgencyProfile.id == Trip.agency_id)
        .join(owner, owner.id == AgencyProfile.owner_user_id)
        .join(User, User.id == Reservation.booker_user_id)
        .where(ParticipantCheckin.checked_in_at.is_not(None), ParticipantCheckin.trip_id == Trip.id,
               Reservation.status == "confirmed", ReservationParticipant.is_primary.is_(True),
               ReservationParticipant.linked_user_id == Reservation.booker_user_id,
               owner.account_status == "active", owner.deleted_at.is_(None),
               User.account_status == "active", User.deleted_at.is_(None)))


def _digest(key: str) -> str:
    return hashlib.sha256(key.encode()).hexdigest()


def _unavailable():
    return AppError("LOCATION_UNAVAILABLE", "Location sharing is unavailable.", status_code=403)


@router.post("/reservations/{reservation_id}/location")
def start(reservation_id: UUID, user: User = Depends(require_account_type("traveler")),
          db: Session = Depends(get_db)):
    row = db.execute(_eligible().where(Reservation.id == reservation_id, Reservation.booker_user_id == user.id)
                     .with_for_update(of=ParticipantCheckin)).first()
    if not row:
        raise _unavailable()
    checkin, reservation, trip, agency = row
    now = datetime.now(timezone.utc)
    if not _open(trip, agency, now) or not _consent(db, reservation):
        raise _unavailable()
    # Rotate on every start. The Android service only gets a write/stop key for this ticket.
    key = secrets.token_urlsafe(32)
    until = _end(trip, agency)
    db.execute(delete(TripLocationShare).where(TripLocationShare.participant_id == checkin.participant_id))
    db.add(TripLocationShare(participant_id=checkin.participant_id, checked_in_at=checkin.checked_in_at,
                             key_digest=_digest(key), expires_at=min(until, now + IDLE)))
    db.commit()
    return {"key": key, "duration_seconds": int((until - now).total_seconds())}


class Fix(BaseModel):
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)
    accuracy: float = Field(ge=0, le=100000)
    age_seconds: int = Field(ge=0, lt=90)


@router.put("/trip-location", status_code=204)
def update(data: Fix, x_location_key: str = Header(), db: Session = Depends(get_db)):
    row = db.execute(_eligible().add_columns(TripLocationShare)
        .join(TripLocationShare, TripLocationShare.participant_id == ParticipantCheckin.participant_id)
        .where(TripLocationShare.key_digest == _digest(x_location_key))
        .with_for_update(of=TripLocationShare)).first()
    if not row:
        raise _unavailable()
    checkin, reservation, trip, agency, share = row
    now = datetime.now(timezone.utc)
    if (_utc(share.expires_at) <= now or share.checked_in_at != checkin.checked_in_at
            or not _open(trip, agency, now) or not _consent(db, reservation)):
        db.delete(share)
        db.commit()
        raise _unavailable()
    captured = now - timedelta(seconds=data.age_seconds)
    if share.updated_at is None or captured > _utc(share.updated_at):
        share.latitude, share.longitude = data.latitude, data.longitude
        share.accuracy, share.updated_at = data.accuracy, captured
        share.expires_at = min(_end(trip, agency), now + IDLE)
        db.commit()


@router.delete("/trip-location", status_code=204)
def stop(x_location_key: str = Header(), db: Session = Depends(get_db)):
    db.execute(delete(TripLocationShare).where(TripLocationShare.key_digest == _digest(x_location_key)))
    db.commit()


@router.get("/agency/trips/{trip_id}/locations")
def roster(trip_id: UUID, agency: AgencyProfile = Depends(active_pro_agency), db: Session = Depends(get_db)):
    trip = db.scalar(select(Trip).where(Trip.id == trip_id, Trip.agency_id == agency.id))
    now = datetime.now(timezone.utc)
    if trip is None or not _open(trip, agency, now):
        raise _unavailable()
    rows = db.execute(select(ReservationParticipant, ParticipantCheckin, TripLocationShare)
        .join(ParticipantCheckin, ParticipantCheckin.participant_id == ReservationParticipant.id)
        .join(Reservation, Reservation.id == ReservationParticipant.reservation_id)
        .join(User, User.id == Reservation.booker_user_id)
        .outerjoin(TripLocationShare, TripLocationShare.participant_id == ReservationParticipant.id)
        .where(Reservation.trip_id == trip_id, Reservation.status == "confirmed",
               User.account_status == "active", User.deleted_at.is_(None),
               ParticipantCheckin.trip_id == trip_id, ParticipantCheckin.checked_in_at.is_not(None))
        .order_by(ReservationParticipant.full_name, ReservationParticipant.id))
    items = []
    for person, checkin, share in rows:
        fix = None
        active = (share is not None and share.checked_in_at == checkin.checked_in_at
                  and _utc(share.expires_at) > now)
        if active and share.updated_at and _utc(share.updated_at) > now - FRESH:
            fix = {"latitude": share.latitude, "longitude": share.longitude,
                   "accuracy": share.accuracy, "updated_at": _utc(share.updated_at)}
        items.append({"id": person.id, "name": person.full_name, "phone": person.phone_e164,
                      "awaiting_fix": active and fix is None, "fix": fix})
    return {"server_now": now, "ends_at": _end(trip, agency), "items": items}
