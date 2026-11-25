"""Reservation submission. Pending requests do not consume seats."""

import secrets
from datetime import datetime, timezone
from uuid import UUID, uuid4

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import AgencyProfile, Notification
from app.db.models_files import FileAsset
from app.db.models_reservations import (
    Reservation,
    ReservationAnswer,
    ReservationAnswerFile,
    ReservationParticipant,
    ReservationStatusHistory,
    TripFormField,
    TripFormVersion,
)
from app.db.models_trips import Trip
from app.modules.reservations.schemas import AnswerInput, ParticipantAnswerInput, ReservationCreateRequest


class ReservationService:
    def __init__(self, db: Session) -> None:
        self.db = db

    def submit(self, traveler_user_id: UUID, trip_id: UUID, data: ReservationCreateRequest) -> dict:
        if data.idempotency_key is not None:
            existing = self.db.scalar(
                select(Reservation).where(
                    Reservation.trip_id == trip_id,
                    Reservation.booker_user_id == traveler_user_id,
                    Reservation.idempotency_key == data.idempotency_key,
                )
            )
            if existing is not None:
                return self._response(existing)

        trip = self.db.scalar(select(Trip).where(Trip.id == trip_id).with_for_update())
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        if trip.status == "cancelled":
            raise AppError("TRIP_CANCELLED", "This trip has been cancelled.", status_code=409)
        if trip.status != "published":
            raise AppError("TRIP_NOT_PUBLISHED", "Reservations require a published trip.", status_code=409)

        form = self.db.scalar(
            select(TripFormVersion).where(
                TripFormVersion.id == data.form_version_id,
                TripFormVersion.trip_id == trip_id,
                TripFormVersion.is_current.is_(True),
                TripFormVersion.version_status == "published",
            )
        )
        if form is None:
            raise AppError(
                "FORM_VERSION_INVALID",
                "Form version is not the current published form for this trip.",
                status_code=409,
            )

        seat_count = len(data.participants)
        if seat_count > 1 and not trip.allow_companions:
            raise AppError("COMPANIONS_NOT_ALLOWED", "This trip does not allow companions.", status_code=403)
        if seat_count > trip.max_participants_per_reservation:
            raise AppError(
                "PARTICIPANT_LIMIT_EXCEEDED",
                f"A reservation can include at most {trip.max_participants_per_reservation} participants.",
                status_code=409,
            )

        confirmed_seats = self.db.scalar(
            select(func.coalesce(func.sum(Reservation.seat_count), 0)).where(
                Reservation.trip_id == trip_id,
                Reservation.status == "confirmed",
            )
        ) or 0
        available = trip.capacity - int(confirmed_seats)
        if seat_count > available:
            raise AppError(
                "INSUFFICIENT_CAPACITY",
                f"Only {available} seats are available.",
                status_code=409,
                details={"available_seats": available, "requested_seats": seat_count},
            )

        fields = list(self.db.scalars(select(TripFormField).where(TripFormField.form_version_id == form.id)))
        self._validate_answers(traveler_user_id, fields, data, seat_count)

        now = datetime.now(timezone.utc)
        reservation = Reservation(
            id=uuid4(),
            reference_code=self._reference_code(),
            trip_id=trip_id,
            booker_user_id=traveler_user_id,
            form_version_id=form.id,
            idempotency_key=data.idempotency_key,
            seat_count=seat_count,
            status="pending_review",
            submitted_at=now,
            created_at=now,
            updated_at=now,
        )
        self.db.add(reservation)
        self.db.flush()

        participants: dict[int, ReservationParticipant] = {}
        for index, item in enumerate(data.participants, start=1):
            participant = ReservationParticipant(
                id=uuid4(),
                reservation_id=reservation.id,
                participant_order=index,
                is_primary=index == 1,
                linked_user_id=traveler_user_id if index == 1 else None,
                full_name=item.full_name.strip(),
                phone_e164=item.phone_e164,
                email=item.email,
                date_of_birth=item.date_of_birth,
                created_at=now,
            )
            self.db.add(participant)
            participants[index] = participant
        self.db.flush()

        for answer in data.booking_answers:
            self._add_answer(reservation, form.id, answer, None, now)
        for answer in data.participant_answers:
            self._add_answer(reservation, form.id, answer, participants[answer.participant_order].id, now)

        self.db.add(ReservationStatusHistory(
            id=uuid4(),
            reservation_id=reservation.id,
            from_status=None,
            to_status="pending_review",
            changed_by_user_id=traveler_user_id,
            reason="Reservation submitted by traveler",
            created_at=now,
        ))
        self._notify_agency(trip, reservation, now)
        self.db.commit()
        self.db.refresh(reservation)
        return self._response(reservation)

    def list_for_traveler(self, traveler_user_id: UUID, reservation_status: str | None = None) -> list[Reservation]:
        query = select(Reservation).where(Reservation.booker_user_id == traveler_user_id).order_by(Reservation.created_at.desc(), Reservation.id)
        if reservation_status is not None:
            query = query.where(Reservation.status == reservation_status)
        return list(self.db.scalars(query))

    def get_for_traveler(self, traveler_user_id: UUID, reservation_id: UUID) -> dict:
        reservation = self.db.scalar(select(Reservation).where(
            Reservation.id == reservation_id,
            Reservation.booker_user_id == traveler_user_id,
        ))
        if reservation is None:
            raise AppError("RESERVATION_NOT_FOUND", "Reservation was not found.", status_code=404)
        return self._response(reservation)

    def withdraw(self, traveler_user_id: UUID, reservation_id: UUID, reason: str | None) -> dict:
        reservation = self.db.scalar(select(Reservation).where(
            Reservation.id == reservation_id,
            Reservation.booker_user_id == traveler_user_id,
        ).with_for_update())
        if reservation is None:
            raise AppError("RESERVATION_NOT_FOUND", "Reservation was not found.", status_code=404)
        if reservation.status not in {"pending_review", "waitlisted", "confirmed"}:
            raise AppError("RESERVATION_STATE_CONFLICT", "This reservation cannot be withdrawn in its current state.", status_code=409)

        trip = self.db.get(Trip, reservation.trip_id)
        now = datetime.now(timezone.utc)
        if reservation.status == "confirmed":
            new_status = "cancellation_requested"
            notification_type = "reservation_cancellation_requested"
            title = "Cancellation request submitted"
            body = reason or f"A cancellation request was submitted for {trip.title}."
        else:
            new_status = "cancelled_by_traveler"
            notification_type = "reservation_cancelled_by_traveler"
            title = "Reservation cancelled"
            body = f"Your reservation for {trip.title} was cancelled."

        old_status = reservation.status
        reservation.status = new_status
        reservation.cancellation_reason = reason
        reservation.cancelled_at = now if new_status == "cancelled_by_traveler" else None
        reservation.updated_at = now
        self.db.add(ReservationStatusHistory(
            id=uuid4(), reservation_id=reservation.id, from_status=old_status, to_status=new_status,
            changed_by_user_id=traveler_user_id, reason=reason, created_at=now,
        ))
        if new_status == "cancellation_requested":
            owner_id = self.db.scalar(select(AgencyProfile.owner_user_id).where(AgencyProfile.id == trip.agency_id))
            if owner_id is not None:
                self.db.add(Notification(
                    id=uuid4(), recipient_user_id=owner_id, notification_type=notification_type,
                    title=title, body=body, data_json={"reservation_id": str(reservation.id), "trip_id": str(trip.id)},
                    related_trip_id=trip.id, related_reservation_id=reservation.id,
                    push_status="skipped", created_at=now,
                ))
        self.db.commit()
        self.db.refresh(reservation)
        return self._response(reservation)

    def list_for_agency(self, owner_user_id: UUID, trip_id: UUID, reservation_status: str | None = None) -> list[Reservation]:
        self._owned_trip(owner_user_id, trip_id)
        query = select(Reservation).where(Reservation.trip_id == trip_id).order_by(Reservation.submitted_at.desc(), Reservation.id)
        if reservation_status is not None:
            query = query.where(Reservation.status == reservation_status)
        return list(self.db.scalars(query))

    def list_confirmed_participants(self, owner_user_id: UUID, trip_id: UUID) -> list[dict]:
        self._owned_trip(owner_user_id, trip_id)
        rows = self.db.execute(
            select(Reservation, ReservationParticipant).join(
                ReservationParticipant, ReservationParticipant.reservation_id == Reservation.id
            ).where(Reservation.trip_id == trip_id, Reservation.status == "confirmed")
            .order_by(Reservation.created_at, ReservationParticipant.participant_order)
        )
        return [{
            "reservation_id": reservation.id,
            "reservation_reference_code": reservation.reference_code,
            "participant_id": participant.id,
            "participant_order": participant.participant_order,
            "is_primary": participant.is_primary,
            "full_name": participant.full_name,
            "phone_e164": participant.phone_e164,
            "email": participant.email,
        } for reservation, participant in rows]

    def list_waiting_list(self, owner_user_id: UUID, trip_id: UUID) -> list[Reservation]:
        self._owned_trip(owner_user_id, trip_id)
        return list(self.db.scalars(
            select(Reservation)
            .where(Reservation.trip_id == trip_id, Reservation.status == "waitlisted")
            .order_by(Reservation.waitlisted_at, Reservation.id)
        ))

    def get_for_agency(self, owner_user_id: UUID, reservation_id: UUID) -> dict:
        reservation = self._agency_reservation(owner_user_id, reservation_id)
        return self._response(reservation)

    def decide(self, owner_user_id: UUID, reservation_id: UUID, decision: str, reason: str | None) -> dict:
        reservation = self._agency_reservation(owner_user_id, reservation_id, lock=True)
        trip = self.db.scalar(select(Trip).where(Trip.id == reservation.trip_id).with_for_update())
        now = datetime.now(timezone.utc)
        if decision == "approve_cancellation":
            if reservation.status != "cancellation_requested":
                raise AppError("RESERVATION_STATE_CONFLICT", "Only requested cancellations can be approved.", status_code=409)
            reservation.status = "cancelled_by_traveler"
            reservation.cancelled_at = now
            reservation.reviewed_at = now
            reservation.reviewed_by_user_id = owner_user_id
            reservation.updated_at = now
            self.db.add(ReservationStatusHistory(
                id=uuid4(), reservation_id=reservation.id, from_status="cancellation_requested",
                to_status="cancelled_by_traveler", changed_by_user_id=owner_user_id,
                reason=reason, created_at=now,
            ))
            self._notify_traveler(reservation, trip, "cancelled_by_traveler", reason, now)
            self.db.commit()
            self.db.refresh(reservation)
            return self._response(reservation)
        if reservation.status != "pending_review":
            raise AppError("RESERVATION_STATE_CONFLICT", "Only pending reservations can be decided.", status_code=409)
        if decision == "confirm":
            confirmed = self.db.scalar(
                select(func.coalesce(func.sum(Reservation.seat_count), 0)).where(
                    Reservation.trip_id == trip.id,
                    Reservation.status == "confirmed",
                )
            ) or 0
            available = trip.capacity - int(confirmed)
            if reservation.seat_count > available:
                raise AppError(
                    "INSUFFICIENT_CAPACITY",
                    f"Only {available} seats are available.",
                    status_code=409,
                    details={"available_seats": available},
                )
            new_status = "confirmed"
        else:
            new_status = "waitlisted" if decision == "waitlist" else "rejected"

        reservation.status = new_status
        reservation.reviewed_at = now
        reservation.reviewed_by_user_id = owner_user_id
        reservation.rejection_reason = reason if new_status == "rejected" else None
        reservation.waitlisted_at = now if new_status == "waitlisted" else None
        reservation.updated_at = now
        self.db.add(ReservationStatusHistory(
            id=uuid4(), reservation_id=reservation.id, from_status="pending_review", to_status=new_status,
            changed_by_user_id=owner_user_id, reason=reason, created_at=now,
        ))
        self._notify_traveler(reservation, trip, new_status, reason, now)
        self.db.commit()
        self.db.refresh(reservation)
        return self._response(reservation)

    def _owned_trip(self, owner_user_id: UUID, trip_id: UUID) -> Trip:
        trip = self.db.scalar(
            select(Trip).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
                Trip.id == trip_id, AgencyProfile.owner_user_id == owner_user_id,
            )
        )
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        return trip

    def _agency_reservation(self, owner_user_id: UUID, reservation_id: UUID, lock: bool = False) -> Reservation:
        query = select(Reservation).join(Trip, Trip.id == Reservation.trip_id).join(
            AgencyProfile, AgencyProfile.id == Trip.agency_id
        ).where(Reservation.id == reservation_id, AgencyProfile.owner_user_id == owner_user_id)
        if lock:
            query = query.with_for_update()
        reservation = self.db.scalar(query)
        if reservation is None:
            raise AppError("RESERVATION_NOT_FOUND", "Reservation was not found.", status_code=404)
        return reservation

    def _notify_traveler(self, reservation: Reservation, trip: Trip, status: str, reason: str | None, now: datetime) -> None:
        titles = {
            "confirmed": "Reservation confirmed",
            "rejected": "Reservation rejected",
            "waitlisted": "Reservation waitlisted",
            "cancelled_by_traveler": "Reservation cancellation approved",
        }
        self.db.add(Notification(
            id=uuid4(), recipient_user_id=reservation.booker_user_id,
            notification_type=f"reservation_{status}", title=titles[status],
            body=reason or f"Your reservation for {trip.title} is now {status.replace('_', ' ')}.",
            data_json={"reservation_id": str(reservation.id), "trip_id": str(trip.id), "status": status},
            related_trip_id=trip.id, related_reservation_id=reservation.id,
            push_status="skipped", created_at=now,
        ))

    def _validate_answers(
        self,
        traveler_user_id: UUID,
        fields: list[TripFormField],
        data: ReservationCreateRequest,
        seat_count: int,
    ) -> None:
        by_id = {field.id: field for field in fields}
        booking = {answer.field_id: answer for answer in data.booking_answers}
        by_participant: dict[int, dict[UUID, ParticipantAnswerInput]] = {}
        for answer in data.participant_answers:
            if answer.participant_order > seat_count:
                raise AppError("ANSWER_PARTICIPANT_INVALID", "An answer references a participant that was not submitted.", status_code=422)
            by_participant.setdefault(answer.participant_order, {})[answer.field_id] = answer

        file_ids = [file_id for answer in [*data.booking_answers, *data.participant_answers] for file_id in answer.file_ids]
        if file_ids:
            owned = set(self.db.scalars(
                select(FileAsset.id).where(
                    FileAsset.id.in_(file_ids),
                    FileAsset.uploaded_by_user_id == traveler_user_id,
                    FileAsset.purpose == "reservation_upload",
                    FileAsset.asset_status == "active",
                )
            ))
            if owned != set(file_ids):
                raise AppError("FILE_NOT_AUTHORIZED", "One or more files are missing or not authorized for this reservation.", status_code=403)

        for field in fields:
            if not field.is_required or not field.is_active:
                continue
            if field.answer_scope == "booking":
                answer = booking.get(field.id)
                if answer is None or not self._has_value(field, answer.value, answer.file_ids):
                    raise AppError("REQUIRED_ANSWER_MISSING", f"Required field '{field.field_key}' is missing.", status_code=422)
            else:
                for order in range(1, seat_count + 1):
                    answer = by_participant.get(order, {}).get(field.id)
                    if answer is None or not self._has_value(field, answer.value, answer.file_ids):
                        raise AppError(
                            "REQUIRED_ANSWER_MISSING",
                            f"Required field '{field.field_key}' is missing for participant {order}.",
                            status_code=422,
                        )

        self._check_scope(by_id, data.booking_answers, "booking")
        self._check_scope(by_id, data.participant_answers, "participant")

    def _check_scope(self, by_id: dict[UUID, TripFormField], answers: list[AnswerInput] | list[ParticipantAnswerInput], scope: str) -> None:
        for answer in answers:
            field = by_id.get(answer.field_id)
            if field is None:
                raise AppError("UNKNOWN_FORM_FIELD", "An answer references a field outside this form version.", status_code=422)
            if field.answer_scope != scope:
                raise AppError("ANSWER_SCOPE_MISMATCH", f"Field '{field.field_key}' does not accept this answer scope.", status_code=422)
            if field.field_type != "file" and answer.file_ids:
                raise AppError("FILES_NOT_ALLOWED", f"Field '{field.field_key}' does not accept files.", status_code=422)
            if field.field_type == "file" and field.max_file_count is not None and len(answer.file_ids) > field.max_file_count:
                raise AppError("TOO_MANY_FILES", f"Field '{field.field_key}' accepts at most {field.max_file_count} files.", status_code=422)

    def _has_value(self, field: TripFormField, value, file_ids: list[UUID]) -> bool:
        if field.field_type == "file":
            return bool(file_ids)
        return value not in (None, "", [])

    def _add_answer(
        self,
        reservation: Reservation,
        form_version_id: UUID,
        answer: AnswerInput | ParticipantAnswerInput,
        participant_id: UUID | None,
        now: datetime,
    ) -> None:
        row = ReservationAnswer(
            id=uuid4(),
            reservation_id=reservation.id,
            form_version_id=form_version_id,
            form_field_id=answer.field_id,
            participant_id=participant_id,
            answer_value=answer.value,
            created_at=now,
            updated_at=now,
        )
        self.db.add(row)
        self.db.flush()
        for index, file_id in enumerate(answer.file_ids):
            self.db.add(ReservationAnswerFile(
                id=uuid4(),
                answer_id=row.id,
                file_asset_id=file_id,
                sort_order=index,
                created_at=now,
            ))

    def _notify_agency(self, trip: Trip, reservation: Reservation, now: datetime) -> None:
        owner_id = self.db.scalar(select(AgencyProfile.owner_user_id).where(AgencyProfile.id == trip.agency_id))
        if owner_id is None:
            return
        self.db.add(Notification(
            id=uuid4(),
            recipient_user_id=owner_id,
            notification_type="reservation_submitted",
            title="New reservation request",
            body=f"{reservation.reference_code} was submitted for {trip.title}.",
            data_json={"reservation_id": str(reservation.id), "trip_id": str(trip.id)},
            related_trip_id=trip.id,
            related_reservation_id=reservation.id,
            push_status="skipped",
            created_at=now,
        ))

    def _response(self, reservation: Reservation) -> dict:
        trip = self.db.get(Trip, reservation.trip_id)
        participants = list(self.db.scalars(
            select(ReservationParticipant)
            .where(ReservationParticipant.reservation_id == reservation.id)
            .order_by(ReservationParticipant.participant_order)
        ))
        history = list(self.db.scalars(
            select(ReservationStatusHistory)
            .where(ReservationStatusHistory.reservation_id == reservation.id)
            .order_by(ReservationStatusHistory.created_at)
        ))
        return {
            "id": reservation.id,
            "reference_code": reservation.reference_code,
            "status": reservation.status,
            "seat_count": reservation.seat_count,
            "submitted_at": reservation.submitted_at,
            "trip": {
                "id": trip.id,
                "title": trip.title,
                "destination_wilaya_code": trip.destination_wilaya_code,
                "destination_city": trip.destination_city,
                "starts_at": trip.starts_at,
                "ends_at": trip.ends_at,
            },
            "participants": participants,
            "status_history": history,
            "next_action": "Wait for the agency to review this request.",
        }

    @staticmethod
    def _reference_code() -> str:
        alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return "".join(secrets.choice(alphabet) for _ in range(8))
