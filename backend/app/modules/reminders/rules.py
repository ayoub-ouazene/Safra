from dataclasses import dataclass
from datetime import datetime, timedelta, timezone
from uuid import UUID
from zoneinfo import ZoneInfo

from sqlalchemy import func, select
from sqlalchemy.orm import Session
from app.db.models import AgencyProfile, User
from app.db.models_reminders import ReminderCampaign, ReminderPreference
from app.db.models_reservations import Reservation, TripCheckinSession, TripFormField, TripFormVersion
from app.db.models_trips import Trip, TripMemories


def utc(value: datetime) -> datetime:
    return value.replace(tzinfo=timezone.utc) if value.tzinfo is None else value.astimezone(timezone.utc)


@dataclass(frozen=True)
class Candidate:
    scope: str
    path: str
    expires: datetime
    label: str | None = None


def has_available_trip(db: Session, now: datetime, *, companions: bool = False) -> bool:
    occupied = select(func.coalesce(func.sum(Reservation.seat_count), 0)).where(
        Reservation.trip_id == Trip.id, Reservation.status.in_(("confirmed", "cancellation_requested"))
    ).correlate(Trip).scalar_subquery()
    query = select(Trip.id).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).join(
        User, User.id == AgencyProfile.owner_user_id
    ).where(Trip.status == "published", Trip.removed_at.is_(None), Trip.starts_at > now,
        Trip.ends_at > now, AgencyProfile.removed_at.is_(None), User.deleted_at.is_(None),
        User.account_status == "active", Trip.capacity > occupied)
    if companions:
        query = query.where(Trip.allow_companions.is_(True), Trip.max_participants_per_reservation > 1)
    return db.scalar(query.limit(1)) is not None


def eligible(db: Session, user: User, campaign: ReminderCampaign, pref: ReminderPreference,
             used: set[str], now: datetime, *, excluded_trips: set[UUID] | None = None,
             required_trip_id: UUID | None = None, required_reservation_id: UUID | None = None) -> Candidate | None:
    key = campaign.id
    if user.account_type == "agency_owner":
        agency = db.scalar(select(AgencyProfile).where(AgencyProfile.owner_user_id == user.id, AgencyProfile.removed_at.is_(None)))
        if agency is None:
            return None
        future = select(Trip).where(Trip.agency_id == agency.id, Trip.removed_at.is_(None),
            Trip.status.in_(("draft", "published")), Trip.starts_at > now).order_by(Trip.starts_at, Trip.id)
        if key == "agency_pro_expiry":
            expiry = utc(agency.plan_expires_at) if agency.plan_expires_at else None
            if agency.plan_tier == "pro" and expiry and now < expiry <= now + timedelta(days=campaign.threshold_days):
                return Candidate("pro:" + expiry.isoformat(), "/agency/billing", expiry,
                    expiry.astimezone(ZoneInfo("Africa/Algiers")).strftime("%d/%m/%Y"))
        elif key == "agency_checkin":
            confirmed = select(Reservation.id).where(Reservation.trip_id == Trip.id, Reservation.status == "confirmed").exists()
            started = select(TripCheckinSession.trip_id).where(TripCheckinSession.trip_id == Trip.id).exists()
            trip = db.scalar(select(Trip).where(Trip.agency_id == agency.id, Trip.removed_at.is_(None),
                Trip.status == "published", Trip.starts_at <= now + timedelta(days=campaign.threshold_days),
                Trip.ends_at > now, confirmed, ~started, Trip.id.not_in(excluded_trips or set()),
                Trip.id == required_trip_id if required_trip_id else True).order_by(Trip.starts_at, Trip.id).limit(1))
            if trip:
                return Candidate(str(trip.id), f"/agency/trips/{trip.id}/check-in", utc(trip.ends_at), trip.title)
        elif key == "agency_memories":
            shared = select(TripMemories.trip_id).where(TripMemories.trip_id == Trip.id).exists()
            confirmed = select(Reservation.id).where(Reservation.trip_id == Trip.id, Reservation.status.in_(("confirmed", "cancellation_requested"))).exists()
            trip = db.scalar(select(Trip).where(Trip.agency_id == agency.id, Trip.removed_at.is_(None),
                Trip.status.in_(("published", "completed")), Trip.ends_at <= now - timedelta(days=campaign.threshold_days),
                Trip.ends_at > now - timedelta(days=30), ~shared, confirmed,
                Trip.id.not_in(excluded_trips or set()), Trip.id == required_trip_id if required_trip_id else True)
                .order_by(Trip.ends_at.desc(), Trip.id).limit(1))
            if trip:
                return Candidate(str(trip.id), f"/agency/trips/{trip.id}/memories", utc(trip.ends_at) + timedelta(days=30), trip.title)
        elif key == "agency_verification":
            if agency.verification_status not in ("verified", "under_review") and not agency.verification_reminders_dismissed and db.scalar(future.limit(1)):
                return Candidate("account", "/agency/profile", now + timedelta(days=30))
        elif key == "agency_forms":
            for trip in db.scalars(future.limit(20)):
                # Respect locked published forms; the normal editor remains authoritative.
                booked = db.scalar(select(Reservation.id).where(Reservation.trip_id == trip.id).limit(1))
                if booked:
                    continue
                version = db.scalar(select(TripFormVersion.id).where(TripFormVersion.trip_id == trip.id,
                    TripFormVersion.version_status.in_(("draft", "published"))).order_by(TripFormVersion.version_number.desc()).limit(1))
                fields = list(db.scalars(select(TripFormField).where(TripFormField.form_version_id == version,
                    TripFormField.is_active.is_(True)))) if version else []
                if len(fields) <= 3 and not any(f.field_type in ("single_choice", "multiple_choice", "file") for f in fields):
                    return Candidate("account", f"/agency/trips/{trip.id}/form", utc(trip.starts_at), trip.title)
        elif key == "agency_sharing" and "sharing" not in used:
            trip = db.scalar(future.where(Trip.status == "published").limit(1))
            if trip:
                return Candidate("account", f"/agency/trips/{trip.id}", utc(trip.starts_at), trip.title)
        elif key == "agency_pro":
            pro = agency.plan_tier == "pro" and (agency.plan_expires_at is None or utc(agency.plan_expires_at) > now)
            if not pro and utc(user.created_at) <= now - timedelta(days=campaign.threshold_days) and db.scalar(future.limit(1)):
                return Candidate("account", "/agency/billing", now + timedelta(days=30))
        return None

    reservations = select(Reservation).where(Reservation.booker_user_id == user.id)
    if key == "traveler_ticket" and "tickets" not in used:
        row = db.execute(select(Reservation, Trip).join(Trip, Trip.id == Reservation.trip_id).where(
            Reservation.booker_user_id == user.id, Reservation.status == "confirmed", Trip.status == "published",
            Trip.removed_at.is_(None), Trip.ends_at > now,
            Reservation.id == required_reservation_id if required_reservation_id else True)
            .order_by(Trip.starts_at, Trip.id).limit(1)).first()
        if row:
            reservation, trip = row
            return Candidate("account", f"/traveler/reservations/{reservation.id}/ticket", utc(trip.ends_at), trip.title)
    elif key == "traveler_memories" and "memories" not in used:
        row = db.execute(select(Trip, TripMemories).join(TripMemories, TripMemories.trip_id == Trip.id).join(
            Reservation, Reservation.trip_id == Trip.id).where(Reservation.booker_user_id == user.id,
            Reservation.status.in_(("confirmed", "cancellation_requested")), Trip.status != "cancelled", Trip.removed_at.is_(None),
            Trip.ends_at <= now, TripMemories.published_at > now - timedelta(days=14))
            .order_by(TripMemories.published_at.desc(), Trip.id).limit(1)).first()
        if row:
            trip, memories = row
            return Candidate("account", f"/traveler/trips/{trip.id}/memories", utc(memories.published_at) + timedelta(days=14), trip.title)
    elif key == "traveler_companions":
        had_companion = db.scalar(reservations.where(Reservation.seat_count > 1).limit(1))
        trips_done = db.scalar(select(func.count()).select_from(Reservation).join(Trip, Trip.id == Reservation.trip_id).where(
            Reservation.booker_user_id == user.id, Reservation.status == "confirmed", Trip.ends_at <= now,
            Trip.status.in_(("published", "completed")), Trip.removed_at.is_(None))) or 0
        old_enough = utc(user.created_at) <= now - timedelta(days=campaign.threshold_days)
        if not had_companion and (trips_done >= max(1, campaign.threshold_count) or old_enough) and has_available_trip(db, now, companions=True):
            return Candidate("account", "/traveler", now + timedelta(days=30))
    elif key == "traveler_discover":
        if utc(user.created_at) <= now - timedelta(days=campaign.threshold_days) and not db.scalar(reservations.limit(1)) and has_available_trip(db, now):
            return Candidate("account", "/traveler", now + timedelta(days=30))
    return None
