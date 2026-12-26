"""Reservation submission. Pending requests do not consume seats."""

import math
import re
import secrets
import unicodedata
from datetime import date, datetime, timezone
from uuid import UUID, uuid4

from app.core.errors import AppError
from app.db.models import AgencyProfile, Notification, TravelerProfile, User
from app.db.models_files import FileAsset
from app.db.models_reservations import (
    ACTIVE_RESERVATION_INDEX,
    ACTIVE_RESERVATION_STATUSES,
    OCCUPIED_SEAT_STATUSES,
    Reservation,
    ReservationAnswer,
    ReservationAnswerFile,
    ReservationParticipant,
    ReservationStatusHistory,
    TripLocationShare,
    TripFormField,
    TripFormVersion,
)
from app.db.models_trips import Trip, TripMedia
from app.modules.trips.service import TripService
from app.modules.billing.access import has_active_pro
from app.modules.forms.schemas import LOCATION_KEY
from app.modules.reservations.passes import issue_passes
from app.modules.notifications.enqueue import add_notification
from app.modules.reservations.schemas import (
    AnswerInput,
    ParticipantAnswerInput,
    ReservationCreateRequest,
)
from psycopg.errors import UniqueViolation
from sqlalchemy import delete, func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session


def _is_birth_date_question(field: TripFormField) -> bool:
    if field.field_type != "date":
        return False
    words = unicodedata.normalize("NFKD", f"{field.field_key} {field.label}").casefold()
    words = "".join(character for character in words if not unicodedata.combining(character))
    return any(marker in words for marker in (
        "birth", "naissance", "dob", "ميلاد", "ازدياد", "ولادة",
    ))


def _age_from_birth_date(value: object, today: date) -> int | None:
    try:
        born = date.fromisoformat(str(value))
    except (TypeError, ValueError):
        return None
    if born > today:
        return None
    return today.year - born.year - ((today.month, today.day) < (born.month, born.day))


class ReservationService:
    def __init__(self, db: Session) -> None:
        self.db = db

    def submit(self, traveler_user_id: UUID, trip_id: UUID, data: ReservationCreateRequest) -> dict:
        replay = self._idempotent_response(traveler_user_id, trip_id, data.idempotency_key)
        if replay is not None:
            return replay

        trip = self.db.scalar(select(Trip).where(Trip.id == trip_id).with_for_update())
        # A same-trip submission may have committed while this request waited for the lock.
        replay = self._idempotent_response(traveler_user_id, trip_id, data.idempotency_key)
        if replay is not None:
            return replay
        if trip is None or trip.removed_at is not None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        if trip.status == "cancelled":
            raise AppError("TRIP_CANCELLED", "This trip has been cancelled.", status_code=409)
        if trip.status != "published":
            raise AppError("TRIP_NOT_PUBLISHED", "Reservations require a published trip.", status_code=409)
        starts_at = trip.starts_at if trip.starts_at.tzinfo else trip.starts_at.replace(tzinfo=timezone.utc)
        if starts_at <= datetime.now(timezone.utc):
            raise AppError("TRIP_STARTED", "Reservations close when the trip departs.", status_code=409)
        agency = self.db.get(AgencyProfile, trip.agency_id)
        owner = self.db.get(User, agency.owner_user_id) if agency else None
        if agency is None or agency.removed_at is not None or owner is None or owner.deleted_at is not None or owner.account_status != "active":
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)

        self._reject_active_duplicate(traveler_user_id, trip_id)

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

        confirmed_seats = (
            self.db.scalar(
                select(func.coalesce(func.sum(Reservation.seat_count), 0)).where(
                    Reservation.trip_id == trip_id,
                    Reservation.status.in_(OCCUPIED_SEAT_STATUSES),
                )
            )
            or 0
        )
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
        try:
            self.db.flush()
        except IntegrityError as error:
            violation = error.orig
            if not isinstance(violation, UniqueViolation) or violation.diag.constraint_name not in (
                ACTIVE_RESERVATION_INDEX,
                "uq_reservation_idempotency",
            ):
                raise
            self.db.rollback()
            replay = self._idempotent_response(traveler_user_id, trip_id, data.idempotency_key)
            if replay is not None:
                return replay
            self._reject_active_duplicate(traveler_user_id, trip_id)
            raise AppError(
                "RESERVATION_STATE_CONFLICT",
                "The reservation state changed while you were booking. Please try again.",
                status_code=409,
            ) from error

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
                # Email and birth date are only shared through explicit form answers.
                email=None,
                date_of_birth=None,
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

    def _idempotent_response(
        self, traveler_user_id: UUID, trip_id: UUID, key: UUID | None,
    ) -> dict | None:
        if key is None:
            return None
        existing = self.db.scalar(select(Reservation).where(
            Reservation.booker_user_id == traveler_user_id,
            Reservation.idempotency_key == key,
        ))
        if existing is None:
            return None
        if existing.trip_id != trip_id:
            raise AppError(
                "IDEMPOTENCY_KEY_CONFLICT",
                "This idempotency key was already used for a different trip.",
                status_code=409,
            )
        return self._response(existing)

    def _reject_active_duplicate(self, traveler_user_id: UUID, trip_id: UUID) -> None:
        existing = self.db.scalar(
            select(Reservation).where(
                Reservation.booker_user_id == traveler_user_id,
                Reservation.trip_id == trip_id,
                Reservation.status.in_(ACTIVE_RESERVATION_STATUSES),
            ).order_by(Reservation.created_at.desc(), Reservation.id).limit(1)
        )
        if existing is not None:
            raise AppError(
                "ACTIVE_RESERVATION_EXISTS",
                "You already have an active reservation for this trip.",
                status_code=409,
                details={"reservation_id": str(existing.id), "status": existing.status},
            )

    def list_for_traveler(self, traveler_user_id: UUID, reservation_status: str | None = None) -> list[dict]:
        query = select(Reservation).where(Reservation.booker_user_id == traveler_user_id).order_by(Reservation.created_at.desc(), Reservation.id)
        if reservation_status is not None:
            query = query.where(Reservation.status == reservation_status)
        return self._list_payload(list(self.db.scalars(query)))

    def get_for_traveler(self, traveler_user_id: UUID, reservation_id: UUID) -> dict:
        reservation = self.db.scalar(select(Reservation).where(
            Reservation.id == reservation_id,
            Reservation.booker_user_id == traveler_user_id,
        ))
        if reservation is None:
            raise AppError("RESERVATION_NOT_FOUND", "Reservation was not found.", status_code=404)
        return self._response(reservation)

    def _open_trip(self, trip_id: UUID) -> Trip:
        trip = self.db.scalar(select(Trip).where(Trip.id == trip_id)
                              .with_for_update().execution_options(populate_existing=True))
        end = trip.ends_at if trip else None
        if end is None or (end if end.tzinfo else end.replace(tzinfo=timezone.utc)) <= datetime.now(timezone.utc):
            raise AppError("TRIP_STATE_CONFLICT", "This trip has ended.", status_code=409)
        return trip

    def edit(self, traveler_user_id: UUID, reservation_id: UUID, data: ReservationCreateRequest) -> dict:
        reservation = self.db.scalar(select(Reservation).where(
            Reservation.id == reservation_id, Reservation.booker_user_id == traveler_user_id,
        ).with_for_update())
        if reservation is None:
            raise AppError("RESERVATION_NOT_FOUND", "Reservation was not found.", status_code=404)
        if reservation.status not in {"pending_review", "waitlisted"}:
            raise AppError("RESERVATION_STATE_CONFLICT", "Only pending or waitlisted requests can be edited.", status_code=409)
        trip = self._open_trip(reservation.trip_id)
        if data.form_version_id != reservation.form_version_id or len(data.participants) != reservation.seat_count:
            raise AppError("RESERVATION_EDIT_INVALID", "Editing must preserve the original form and participant count.", status_code=422)
        fields = list(self.db.scalars(select(TripFormField).where(TripFormField.form_version_id == reservation.form_version_id)))
        self._validate_answers(traveler_user_id, fields, data, reservation.seat_count)
        participants = list(self.db.scalars(select(ReservationParticipant).where(ReservationParticipant.reservation_id == reservation.id).order_by(ReservationParticipant.participant_order)))
        for participant, incoming in zip(participants, data.participants, strict=True):
            participant.full_name = incoming.full_name.strip()
            participant.phone_e164 = incoming.phone_e164
            participant.email = None
            participant.date_of_birth = None
        old_answers = list(self.db.scalars(select(ReservationAnswer).where(ReservationAnswer.reservation_id == reservation.id)))
        for answer in old_answers:
            for attached in self.db.scalars(select(ReservationAnswerFile).where(ReservationAnswerFile.answer_id == answer.id)):
                self.db.delete(attached)
            self.db.flush()
            self.db.delete(answer)
        self.db.flush()
        now = datetime.now(timezone.utc)
        for answer in data.booking_answers:
            self._add_answer(reservation, reservation.form_version_id, answer, None, now)
        for answer in data.participant_answers:
            self._add_answer(reservation, reservation.form_version_id, answer, participants[answer.participant_order - 1].id, now)
        reservation.updated_at = now
        self._notify_agency(trip, reservation, now)
        self.db.commit()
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

        trip = self._open_trip(reservation.trip_id)
        now = datetime.now(timezone.utc)
        if reservation.status == "confirmed":
            new_status = "cancellation_requested"
            notification_type = "reservation_cancellation_requested"
            title = "Cancellation request submitted"
        else:
            new_status = "cancelled_by_traveler"
            notification_type = "reservation_cancelled_by_traveler"
            title = "Reservation cancelled"

        if reservation.status == "confirmed":
            self.db.execute(delete(TripLocationShare).where(TripLocationShare.participant_id.in_(
                select(ReservationParticipant.id).where(ReservationParticipant.reservation_id == reservation.id)
            )))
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
                traveler_name = self._primary_name(reservation.id)
                add_notification(self.db, Notification(
                    id=uuid4(), recipient_user_id=owner_id, notification_type=notification_type,
                    title=title,
                    body=f"{traveler_name} requested to cancel a reservation for {trip.title}." + (f" Reason: {reason}" if reason else ""),
                    data_json={"reservation_id": str(reservation.id), "trip_id": str(trip.id)},
                    related_trip_id=trip.id, related_reservation_id=reservation.id,
                    created_at=now,
                ))
        self.db.commit()
        self.db.refresh(reservation)
        return self._response(reservation)

    def dashboard(self, owner_user_id: UUID) -> dict:
        query = (select(Reservation).join(Trip, Trip.id == Reservation.trip_id)
                 .join(AgencyProfile, AgencyProfile.id == Trip.agency_id)
                 .where(AgencyProfile.owner_user_id == owner_user_id, AgencyProfile.removed_at.is_(None),
                        Trip.removed_at.is_(None)))
        pending, confirmed = self.db.execute(query.with_only_columns(
            func.count(Reservation.id).filter(Reservation.status == "pending_review"),
            func.coalesce(func.sum(Reservation.seat_count).filter(Reservation.status == "confirmed"), 0),
        )).one()
        recent = query.order_by(Reservation.submitted_at.desc(), Reservation.id).limit(5)
        items = self._list_payload(list(self.db.scalars(recent)))
        for item in items:
            item.pop("booker_user_id")
        return {"pending": pending, "confirmed_seats": confirmed, "recent": items}

    def list_for_agency(self, owner_user_id: UUID, trip_id: UUID, reservation_status: str | None = None) -> list[dict]:
        self._owned_trip(owner_user_id, trip_id)
        query = select(Reservation).where(Reservation.trip_id == trip_id).order_by(Reservation.submitted_at.desc(), Reservation.id)
        if reservation_status is not None:
            query = query.where(Reservation.status == reservation_status)
        return self._list_payload(list(self.db.scalars(query)))

    def list_confirmed_participants(self, owner_user_id: UUID, trip_id: UUID) -> list[dict]:
        self._owned_trip(owner_user_id, trip_id)
        rows = self.db.execute(
            select(Reservation, ReservationParticipant)
            .join(
                ReservationParticipant,
                ReservationParticipant.reservation_id == Reservation.id,
            )
            .where(
                Reservation.trip_id == trip_id,
                Reservation.status.in_(OCCUPIED_SEAT_STATUSES),
            )
            .order_by(Reservation.created_at, ReservationParticipant.participant_order)
        ).all()
        booker_ids = {reservation.booker_user_id for reservation, _ in rows}
        avatars = dict(self.db.execute(
            select(TravelerProfile.user_id, TravelerProfile.avatar_asset_id)
            .where(TravelerProfile.user_id.in_(booker_ids))
        ).all()) if booker_ids else {}
        return [{
            "reservation_id": reservation.id,
            "reservation_reference_code": reservation.reference_code,
            "participant_id": participant.id,
            "participant_order": participant.participant_order,
            "is_primary": participant.is_primary,
            "full_name": participant.full_name,
            "avatar_asset_id": avatars.get(reservation.booker_user_id) if participant.is_primary else None,
            "phone_e164": participant.phone_e164,
            "email": None,
        } for reservation, participant in rows]

    def list_waiting_list(self, owner_user_id: UUID, trip_id: UUID) -> list[dict]:
        self._owned_trip(owner_user_id, trip_id)
        return self._list_payload(list(self.db.scalars(
            select(Reservation)
            .where(Reservation.trip_id == trip_id, Reservation.status == "waitlisted")
            .order_by(Reservation.waitlisted_at, Reservation.id)
        )))

    def _list_payload(self, reservations: list[Reservation]) -> list[dict]:
        if not reservations:
            return []
        ids = [item.id for item in reservations]
        trip_ids = {item.trip_id for item in reservations}
        names = dict(self.db.execute(select(
            ReservationParticipant.reservation_id,
            ReservationParticipant.full_name,
        ).where(
            ReservationParticipant.reservation_id.in_(ids),
            ReservationParticipant.is_primary.is_(True),
        )).all())
        trip_titles = dict(self.db.execute(select(Trip.id, Trip.title).where(Trip.id.in_(trip_ids))).all())
        return [{
            "id": item.id,
            "reference_code": item.reference_code,
            "trip_id": item.trip_id,
            "booker_user_id": item.booker_user_id,
            "status": item.status,
            "seat_count": item.seat_count,
            "submitted_at": item.submitted_at,
            "primary_name": names.get(item.id),
            "trip_title": trip_titles.get(item.trip_id),
        } for item in reservations]

    def get_for_agency(self, owner_user_id: UUID, reservation_id: UUID) -> dict:
        reservation = self._agency_reservation(owner_user_id, reservation_id)
        return self._response(reservation, for_agency=True)

    def decide(self, owner_user_id: UUID, reservation_id: UUID, decision: str, reason: str | None) -> dict:
        reservation = self._agency_reservation(owner_user_id, reservation_id, lock=True)
        trip = self._open_trip(reservation.trip_id)
        if trip.status != "published":
            raise AppError("TRIP_STATE_CONFLICT", "Reservation decisions require a published trip.", status_code=409)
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
            return self._response(reservation, for_agency=True)
        previous_status = reservation.status
        if previous_status != "pending_review" and not (
            previous_status == "waitlisted" and decision == "confirm"
        ):
            raise AppError(
                "RESERVATION_STATE_CONFLICT",
                "This decision is unavailable in the current state.",
                status_code=409,
            )
        if decision == "confirm":
            confirmed = (
                self.db.scalar(
                    select(func.coalesce(func.sum(Reservation.seat_count), 0)).where(
                        Reservation.trip_id == trip.id,
                        Reservation.status.in_(OCCUPIED_SEAT_STATUSES),
                    )
                )
                or 0
            )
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
        if new_status == "confirmed":
            issue_passes(self.db, reservation.id)
        reservation.reviewed_at = now
        reservation.reviewed_by_user_id = owner_user_id
        reservation.rejection_reason = reason if new_status == "rejected" else None
        reservation.waitlisted_at = now if new_status == "waitlisted" else None
        reservation.updated_at = now
        self.db.add(
            ReservationStatusHistory(
                id=uuid4(),
                reservation_id=reservation.id,
                from_status=previous_status,
                to_status=new_status,
                changed_by_user_id=owner_user_id,
                reason=reason,
                created_at=now,
            )
        )
        self._notify_traveler(reservation, trip, new_status, reason, now)
        self.db.commit()
        self.db.refresh(reservation)
        return self._response(reservation, for_agency=True)

    def _owned_trip(self, owner_user_id: UUID, trip_id: UUID) -> Trip:
        trip = self.db.scalar(
            select(Trip).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
                Trip.id == trip_id, AgencyProfile.owner_user_id == owner_user_id,
                Trip.removed_at.is_(None), AgencyProfile.removed_at.is_(None),
            )
        )
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        return trip

    def _agency_reservation(self, owner_user_id: UUID, reservation_id: UUID, lock: bool = False) -> Reservation:
        query = select(Reservation).join(Trip, Trip.id == Reservation.trip_id).join(
            AgencyProfile, AgencyProfile.id == Trip.agency_id
        ).where(Reservation.id == reservation_id, AgencyProfile.owner_user_id == owner_user_id,
                Trip.removed_at.is_(None), AgencyProfile.removed_at.is_(None))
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
        agency = self.db.get(AgencyProfile, trip.agency_id)
        agency_name = agency.agency_name if agency else "The agency"
        actions = {
            "confirmed": "confirmed",
            "rejected": "declined",
            "waitlisted": "waitlisted",
            "cancelled_by_traveler": "approved cancellation of",
        }
        add_notification(self.db, Notification(
            id=uuid4(), recipient_user_id=reservation.booker_user_id,
            notification_type=f"reservation_{status}", title=titles[status],
            body=f"{agency_name} {actions[status]} your reservation for {trip.title}." + (f" Reason: {reason}" if reason else ""),
            data_json={"reservation_id": str(reservation.id), "trip_id": str(trip.id), "status": status},
            related_trip_id=trip.id, related_reservation_id=reservation.id,
            created_at=now,
        ))

    def _validate_answers(
        self,
        traveler_user_id: UUID,
        fields: list[TripFormField],
        data: ReservationCreateRequest,
        seat_count: int,
    ) -> None:
        booking_ids = [a.field_id for a in data.booking_answers]
        participant_ids = [(a.participant_order, a.field_id) for a in data.participant_answers]
        if len(set(booking_ids)) != len(booking_ids) or len(set(participant_ids)) != len(participant_ids):
            raise AppError("DUPLICATE_ANSWER", "Answer each question once per scope.", status_code=422)
        by_id = {field.id: field for field in fields}
        booking = {answer.field_id: answer for answer in data.booking_answers}
        by_participant: dict[int, dict[UUID, ParticipantAnswerInput]] = {}
        for answer in data.participant_answers:
            if answer.participant_order > seat_count:
                raise AppError("ANSWER_PARTICIPANT_INVALID", "An answer references a participant that was not submitted.", status_code=422)
            by_participant.setdefault(answer.participant_order, {})[answer.field_id] = answer

        self._validate_answer_files(traveler_user_id, by_id, [*data.booking_answers, *data.participant_answers])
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

    def _validate_answer_files(
        self,
        traveler_user_id: UUID,
        by_id: dict[UUID, TripFormField],
        answers: list[AnswerInput | ParticipantAnswerInput],
    ) -> None:
        file_ids = [file_id for answer in answers for file_id in answer.file_ids]
        if not file_ids:
            return
        assets = {
            asset.id: asset
            for asset in self.db.scalars(
                select(FileAsset).where(
                    FileAsset.id.in_(file_ids),
                    FileAsset.uploaded_by_user_id == traveler_user_id,
                    FileAsset.purpose == "reservation_upload",
                    FileAsset.asset_status == "active",
                )
            )
        }
        if assets.keys() != set(file_ids):
            raise AppError(
                "FILE_NOT_AUTHORIZED",
                "One or more files are missing or not authorized for this reservation.",
                status_code=403,
            )

        total = sum(assets[file_id].size_bytes for file_id in file_ids)
        if total > 30 * 1024 * 1024:
            raise AppError(
                "RESERVATION_UPLOAD_LIMIT_EXCEEDED",
                "Reservation attachments exceed 30 MB.",
                status_code=422,
            )
        for answer in answers:
            field = by_id.get(answer.field_id)
            if field is None:
                continue
            if len(set(answer.file_ids)) != len(answer.file_ids):
                raise AppError(
                    "DUPLICATE_FILE",
                    "Attach each file only once per answer.",
                    status_code=422,
                )
            limit = (field.validation_json or {}).get(
                "max_size_bytes", 10 * 1024 * 1024
            )
            for file_id in answer.file_ids:
                asset = assets[file_id]
                scoped_prefix = f"reservation_upload/{traveler_user_id}/fields/"
                _, scoped, suffix = asset.object_key.rpartition(scoped_prefix)
                if scoped and suffix.split("/", 1)[0] != str(field.id):
                    raise AppError(
                        "FILE_FIELD_INVALID",
                        "The attachment belongs to another question.",
                        status_code=422,
                    )
                if (
                    field.allowed_mime_types
                    and asset.mime_type not in field.allowed_mime_types
                    or isinstance(limit, (int, float))
                    and asset.size_bytes > limit
                ):
                    raise AppError(
                        "FILE_FIELD_INVALID",
                        f"Attachment does not meet the requirements for '{field.label}'.",
                        status_code=422,
                    )

    def _check_scope(self, by_id: dict[UUID, TripFormField], answers: list[AnswerInput] | list[ParticipantAnswerInput], scope: str) -> None:
        for answer in answers:
            field = by_id.get(answer.field_id)
            if field is None:
                raise AppError("UNKNOWN_FORM_FIELD", "An answer references a field outside this form version.", status_code=422)
            if not field.is_active:
                raise AppError("FORM_FIELD_INVALID", "Inactive questions cannot be answered.", status_code=422)
            self._validate_value(field, answer.value)
            if field.answer_scope != scope:
                raise AppError("ANSWER_SCOPE_MISMATCH", f"Field '{field.field_key}' does not accept this answer scope.", status_code=422)
            if field.field_type != "file" and answer.file_ids:
                raise AppError("FILES_NOT_ALLOWED", f"Field '{field.field_key}' does not accept files.", status_code=422)
            if field.field_type == "file" and field.max_file_count is not None and len(answer.file_ids) > field.max_file_count:
                raise AppError("TOO_MANY_FILES", f"Field '{field.field_key}' accepts at most {field.max_file_count} files.", status_code=422)

    @staticmethod
    def _validate_value(field: TripFormField, value) -> None:
        if value in (None, "", []) or field.field_type == "file":
            return
        kind = field.field_type
        valid = True
        options = field.options_json or []
        if isinstance(options, dict):
            options = options.get("options", [])
        allowed = [item.get("value", item.get("label")) if isinstance(item, dict) else item for item in options]
        if kind == "number":
            valid = isinstance(value, (int, float)) and not isinstance(value, bool) and math.isfinite(value)
        elif kind == "multiple_choice":
            valid = isinstance(value, list) and len(value) == len(set(map(str, value))) and all(v in allowed for v in value)
        elif kind == "single_choice":
            valid = isinstance(value, str) and value in allowed
        else:
            valid = isinstance(value, str)
            if valid and kind == "email":
                valid = re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", value) is not None
            elif valid and kind == "phone":
                valid = re.fullmatch(
                    r"(?:0(?:[1-4][0-9]{7}|[5-7][0-9]{8})|\+213(?:[1-4][0-9]{7}|[5-7][0-9]{8})|\+(?!213)[1-9][0-9]{7,14})",
                    value,
                ) is not None
            elif valid and kind == "date":
                try:
                    date.fromisoformat(value)
                except ValueError:
                    valid = False
        rules = field.validation_json or {}
        if valid and kind == "number":
            valid = ("min" not in rules or value >= rules["min"]) and ("max" not in rules or value <= rules["max"])
        if valid and isinstance(value, str):
            valid = ("min_length" not in rules or len(value) >= rules["min_length"]) and ("max_length" not in rules or len(value) <= rules["max_length"])
        if not valid:
            raise AppError("FORM_VALIDATION_FAILED", f"Invalid answer for '{field.label}'.", status_code=422)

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
        add_notification(self.db, Notification(
            id=uuid4(),
            recipient_user_id=owner_id,
            notification_type="reservation_submitted",
            title="New reservation request",
            body=f"{self._primary_name(reservation.id)} requested a place on {trip.title}.",
            data_json={"reservation_id": str(reservation.id), "trip_id": str(trip.id)},
            related_trip_id=trip.id,
            related_reservation_id=reservation.id,
            created_at=now,
        ))

    def _primary_name(self, reservation_id: UUID) -> str:
        name = self.db.scalar(select(ReservationParticipant.full_name).where(
            ReservationParticipant.reservation_id == reservation_id,
            ReservationParticipant.is_primary.is_(True),
        ))
        return name or "A traveler"

    def _response(self, reservation: Reservation, *, for_agency: bool = False) -> dict:
        trip = self.db.get(Trip, reservation.trip_id)
        primary_avatar_asset_id = self.db.scalar(
            select(TravelerProfile.avatar_asset_id)
            .where(TravelerProfile.user_id == reservation.booker_user_id)
        )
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
        fields = list(self.db.scalars(select(TripFormField).where(TripFormField.form_version_id == reservation.form_version_id).order_by(TripFormField.sort_order)))
        age_question_ids = {field.id for field in fields if _is_birth_date_question(field)} if for_agency else set()
        form = self.db.get(TripFormVersion, reservation.form_version_id)
        answers = list(self.db.scalars(select(ReservationAnswer).where(ReservationAnswer.reservation_id == reservation.id)))
        files_by_answer = {}
        for answer_id, asset in self.db.execute(
            select(ReservationAnswerFile.answer_id, FileAsset)
            .join(FileAsset, FileAsset.id == ReservationAnswerFile.file_asset_id)
            .join(ReservationAnswer, ReservationAnswer.id == ReservationAnswerFile.answer_id)
            .where(ReservationAnswer.reservation_id == reservation.id)
            .order_by(ReservationAnswerFile.sort_order)
        ):
            files_by_answer.setdefault(answer_id, []).append({
                "id": asset.id, "filename": asset.original_filename, "mime_type": asset.mime_type,
                "size_bytes": asset.size_bytes,
            })
        orders = {p.id: p.participant_order for p in participants}
        agency = self.db.get(AgencyProfile, trip.agency_id)
        if any(f.field_key == LOCATION_KEY for f in fields) and (for_agency or not agency or not has_active_pro(agency)):
            hidden = {f.id for f in fields if f.field_key == LOCATION_KEY}
            fields = [f for f in fields if f.id not in hidden]
            answers = [a for a in answers if a.form_field_id not in hidden]
        cover_asset = self.db.scalar(
            select(FileAsset)
            .join(TripMedia, TripMedia.file_asset_id == FileAsset.id)
            .where(
                TripMedia.trip_id == trip.id,
                TripMedia.is_cover.is_(True),
                FileAsset.purpose == "trip_image",
                FileAsset.visibility == "public",
                FileAsset.asset_status == "active",
            )
        )
        return {
            "form_version_id": reservation.form_version_id,
            "form": {
                "id": str(form.id), "trip_id": str(trip.id), "title": form.title, "instructions": form.instructions,
                "fields": [{"id": str(f.id), "form_version_id": str(f.form_version_id), "label": f.label,
                            "field_key": f.field_key, "field_type": f.field_type, "answer_scope": f.answer_scope, "is_required": f.is_required,
                            "is_active": f.is_active, "options_json": f.options_json, "validation_json": f.validation_json,
                            "allowed_mime_types": f.allowed_mime_types, "max_file_count": f.max_file_count,
                            "help_text": f.help_text, "placeholder": f.placeholder,
                            "display_as_age": f.id in age_question_ids} for f in fields],
            },
            "answers": [{"field_id": a.form_field_id, "participant_order": orders.get(a.participant_id),
                         "value": _age_from_birth_date(a.answer_value, date.today())
                         if a.form_field_id in age_question_ids else a.answer_value,
                         "files": files_by_answer.get(a.id, []),
                         "file_ids": [f["id"] for f in files_by_answer.get(a.id, [])]} for a in answers],
            "id": reservation.id,
            "reference_code": reservation.reference_code,
            "status": reservation.status,
            "seat_count": reservation.seat_count,
            "submitted_at": reservation.submitted_at,
            "primary_avatar_asset_id": primary_avatar_asset_id,
            "trip": {
                "id": trip.id,
                "title": trip.title,
                "cover_image_url": TripService._public_asset_url(cover_asset) if cover_asset else None,
                "departure_city": trip.departure_city,
                "departure_location": trip.departure_location,
                "destination_location": trip.destination_location,
                "price_per_person_dzd": str(trip.price_per_person_dzd),
                "agency_name": agency.agency_name if agency else "",
                "agency_contact_phone_e164": agency.contact_phone_e164 if agency else None,
                "description": trip.description,
                "schedule_description": trip.schedule_description,
                "requirements_description": trip.requirements_description,
                "destination_wilaya_code": trip.destination_wilaya_code,
                "destination_city": trip.destination_city,
                "starts_at": trip.starts_at,
                "ends_at": trip.ends_at,
            },
            "participants": [{
                "id": person.id,
                "participant_order": person.participant_order,
                "is_primary": person.is_primary,
                "full_name": person.full_name,
                "phone_e164": person.phone_e164,
                "email": None,
                "date_of_birth": None,
            } for person in participants] if for_agency else participants,
            "status_history": history,
            "next_action": {
                "pending_review": "Wait for agency review. You may edit or withdraw this request.",
                "waitlisted": "The agency will contact you if a place becomes available.",
                "confirmed": "Your place is confirmed. Check the meeting details before departure.",
                "cancellation_requested": "Awaiting agency approval of your cancellation.",
                "rejected": "The agency declined this request.",
            }.get(reservation.status, "This reservation is closed."),
        }

    @staticmethod
    def _reference_code() -> str:
        alphabet = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return "".join(secrets.choice(alphabet) for _ in range(8))
