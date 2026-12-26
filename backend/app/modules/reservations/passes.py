"""Signed, person-specific reservation passes. The database remains authoritative."""

import base64
import hashlib
import hmac
from datetime import datetime, timezone
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import AppError
from app.db.models_reservations import Reservation, ReservationParticipant, ReservationPass, ParticipantCheckin
from app.db.models_trips import Trip
from app.modules.reservations.locations import can_share


def _signature(pass_id: UUID) -> str:
    key = hmac.new(get_settings().secret_key.encode(), b"safra-reservation-pass-v1", hashlib.sha256).digest()
    digest = hmac.new(key, pass_id.bytes, hashlib.sha256).digest()
    return base64.urlsafe_b64encode(digest).rstrip(b"=").decode("ascii")


def pass_code(pass_id: UUID) -> str:
    return f"SP1.{pass_id.hex}.{_signature(pass_id)}"


def _state(reservation: Reservation, trip: Trip, now: datetime) -> str:
    if trip.removed_at is not None:
        return "inactive"
    if reservation.status == "cancellation_requested":
        return "suspended"
    if reservation.status != "confirmed" or trip.status == "cancelled":
        return "inactive"
    ends_at = trip.ends_at if trip.ends_at.tzinfo else trip.ends_at.replace(tzinfo=timezone.utc)
    if trip.status in {"completed", "archived"} or now >= ends_at:
        return "expired"
    return "active" if trip.status == "published" else "inactive"


def issue_passes(db: Session, reservation_id: UUID) -> None:
    for participant in db.scalars(select(ReservationParticipant).where(ReservationParticipant.reservation_id == reservation_id)):
        db.add(ReservationPass(participant_id=participant.id))


def passes_for_traveler(db: Session, user_id: UUID, reservation_id: UUID) -> dict:
    reservation = db.scalar(select(Reservation).where(Reservation.id == reservation_id, Reservation.booker_user_id == user_id))
    if reservation is None:
        raise AppError("RESERVATION_NOT_FOUND", "Reservation was not found.", status_code=404)
    trip = db.get(Trip, reservation.trip_id)
    if trip is None:
        raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
    state = _state(reservation, trip, datetime.now(timezone.utc))
    participants = db.execute(
        select(ReservationParticipant, ReservationPass, ParticipantCheckin)
        .outerjoin(ReservationPass, ReservationPass.participant_id == ReservationParticipant.id)
        .outerjoin(ParticipantCheckin, ParticipantCheckin.participant_id == ReservationParticipant.id)
        .where(ReservationParticipant.reservation_id == reservation_id)
        .order_by(ReservationParticipant.participant_order)
    ).all()
    return {
        "reservation_id": reservation.id,
        "can_share_location": state == "active" and any(
            p.is_primary and p.linked_user_id == user_id and c and c.checked_in_at for p, _, c in participants
        ) and can_share(db, reservation, trip),
        "trip_title": trip.title,
        "trip_starts_at": trip.starts_at,
        "trip_ends_at": trip.ends_at,
        "state": state,
        "participants": [
            {
                "participant_id": participant.id,
                "participant_order": participant.participant_order,
                "full_name": participant.full_name,
                "is_primary": participant.is_primary,
                "code": pass_code(entry.id) if state == "active" and entry is not None else None,
                "checked_in_at": checkin.checked_in_at if checkin is not None else None,
            }
            for participant, entry, checkin in participants
        ],
    }


def validate_pass_code(db: Session, code: str, *, now: datetime | None = None) -> ReservationPass | None:
    """Reusable server-side check for the later agency check-in flow."""
    try:
        version, raw_id, signature = code.split(".")
        pass_id = UUID(hex=raw_id)
    except (ValueError, AttributeError):
        return None
    if version != "SP1" or not hmac.compare_digest(signature, _signature(pass_id)):
        return None
    row = db.execute(
        select(ReservationPass, Reservation, Trip)
        .join(ReservationParticipant, ReservationParticipant.id == ReservationPass.participant_id)
        .join(Reservation, Reservation.id == ReservationParticipant.reservation_id)
        .join(Trip, Trip.id == Reservation.trip_id)
        .where(ReservationPass.id == pass_id)
    ).first()
    if row is None or _state(row.Reservation, row.Trip, now or datetime.now(timezone.utc)) != "active":
        return None
    return row.ReservationPass
