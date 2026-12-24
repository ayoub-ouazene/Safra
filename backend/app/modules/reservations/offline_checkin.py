"""Prepare minimal rosters and reconcile scan proofs under server authority."""

import hashlib
import hmac
from datetime import UTC, datetime, timedelta
from uuid import UUID

import jwt
from app.core.config import get_settings
from app.core.errors import AppError
from app.db.models_reservations import (
    CheckinEvent,
    OfflineCheckinReceipt,
    ParticipantCheckin,
    Reservation,
    ReservationParticipant,
    ReservationPass,
)
from app.modules.reservations.checkin import CheckinService, _utc
from app.modules.reservations.passes import pass_code, validate_pass_code
from app.modules.reservations.schemas import OfflineCheckinOperation
from sqlalchemy import select
from sqlalchemy.exc import OperationalError


def _snapshot_key() -> bytes:
    return hmac.digest(
        get_settings().secret_key.encode(), b"safra-offline-checkin-v1", "sha256"
    )


def _digest(value: str) -> str:
    return hashlib.sha256(value.encode("utf-8")).hexdigest()


def _proof(snapshot: str, code: str) -> str:
    return _digest(f"{snapshot}:{code}")


class OfflineCheckinService(CheckinService):
    def _generation(self, trip_id: UUID) -> str:
        event_id = self.db.scalar(
            select(CheckinEvent.id)
            .where(
                CheckinEvent.trip_id == trip_id,
                CheckinEvent.action.in_(("started", "reopened")),
            )
            .order_by(CheckinEvent.created_at.desc(), CheckinEvent.id.desc())
            .limit(1)
        )
        if event_id is None:
            raise AppError("CHECKIN_NOT_OPEN", "Check-in is not open.", status_code=409)
        return str(event_id)

    def prepare(self, owner_id: UUID, trip_id: UUID) -> dict:
        trip = self._require_open(owner_id, trip_id)
        now = datetime.now(UTC)
        expires_at = min(_utc(trip.ends_at), now + timedelta(hours=24))
        snapshot = jwt.encode(
            {
                "owner": str(owner_id),
                "trip": str(trip_id),
                "generation": self._generation(trip_id),
                "prepared": now.isoformat(),
                "exp": expires_at.timestamp(),
            },
            _snapshot_key(),
            algorithm="HS256",
        )
        # A single snapshot includes every eligible pass, independent of the
        # filters and pagination on the human-readable online roster.
        tickets = self.db.execute(
            select(ReservationPass.id, ParticipantCheckin.checked_in_at)
            .join(
                ReservationParticipant,
                ReservationParticipant.id == ReservationPass.participant_id,
            )
            .join(Reservation, Reservation.id == ReservationParticipant.reservation_id)
            .outerjoin(
                ParticipantCheckin,
                ParticipantCheckin.participant_id == ReservationParticipant.id,
            )
            .where(Reservation.trip_id == trip_id, Reservation.status == "confirmed")
        )
        return {
            "trip_title": trip.title,
            "snapshot": snapshot,
            "prepared_at": now,
            "expires_at": expires_at,
            "tickets": [
                {
                    "fingerprint": _digest(_proof(snapshot, pass_code(pass_id))),
                    "checked_in": checked_in_at is not None,
                }
                for pass_id, checked_in_at in tickets
            ],
        }

    def synchronize(
        self, owner_id: UUID, trip_id: UUID, operation: OfflineCheckinOperation
    ) -> str:
        self._owned_trip(owner_id, trip_id, lock=True)
        request_digest = _digest(
            f"{operation.snapshot}:{operation.pass_id}:{operation.proof}"
        )
        receipt = self.db.get(OfflineCheckinReceipt, (trip_id, operation.operation_id))
        if receipt is not None:
            if (
                receipt.actor_user_id != owner_id
                or receipt.request_digest != request_digest
            ):
                raise AppError(
                    "CHECKIN_OPERATION_CONFLICT",
                    "The operation ID was already used.",
                    status_code=409,
                )
            return receipt.result

        try:
            claims = jwt.decode(
                operation.snapshot,
                _snapshot_key(),
                algorithms=["HS256"],
                options={"require": ["exp"]},
            )
        except jwt.InvalidTokenError:
            return "invalid_snapshot"
        if claims.get("owner") != str(owner_id) or claims.get("trip") != str(trip_id):
            return "invalid_snapshot"

        try:
            self._require_open(owner_id, trip_id)
        except AppError as error:
            if error.code != "CHECKIN_NOT_OPEN":
                raise
            return "session_closed"
        if claims["generation"] != self._generation(trip_id):
            return "session_closed"

        prepared_at = datetime.fromisoformat(claims["prepared"])
        expected_code = pass_code(operation.pass_id)
        if not hmac.compare_digest(
            operation.proof, _proof(operation.snapshot, expected_code)
        ):
            return "ticket_inactive"

        try:
            # Agency reservation decisions take the reservation lock first.
            # Retry on contention instead of waiting while holding the trip.
            reservation = self.db.scalar(
                select(Reservation)
                .join(
                    ReservationParticipant,
                    ReservationParticipant.reservation_id == Reservation.id,
                )
                .join(
                    ReservationPass,
                    ReservationPass.participant_id == ReservationParticipant.id,
                )
                .where(
                    Reservation.trip_id == trip_id,
                    ReservationPass.id == operation.pass_id,
                )
                .with_for_update(of=Reservation, nowait=True)
            )
        except OperationalError as error:
            if getattr(error.orig, "sqlstate", None) != "55P03":
                raise
            self.db.rollback()
            raise AppError(
                "CHECKIN_RETRY", "Try synchronizing again.", status_code=503
            ) from error

        if reservation is None or _utc(reservation.updated_at) > prepared_at:
            return "ticket_inactive"
        ticket = validate_pass_code(self.db, expected_code)
        if ticket is None or _utc(ticket.issued_at) > prepared_at:
            return "ticket_inactive"
        if (
            self.db.scalar(
                select(CheckinEvent.id)
                .where(
                    CheckinEvent.trip_id == trip_id,
                    CheckinEvent.participant_id == ticket.participant_id,
                    CheckinEvent.action == "undone",
                    CheckinEvent.created_at >= prepared_at,
                )
                .limit(1)
            )
            is not None
        ):
            return "attendance_changed"

        result, _ = self._record(owner_id, trip_id, ticket.participant_id, "qr")
        self.db.add(
            OfflineCheckinReceipt(
                trip_id=trip_id,
                operation_id=operation.operation_id,
                actor_user_id=owner_id,
                request_digest=request_digest,
                result=result,
            )
        )
        self.db.commit()
        return result
