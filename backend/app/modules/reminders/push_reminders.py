"""Scheduled reminder outbox producers and last-moment relevance checks.

These are optional reminders, never business actions. A scheduler may call the
protected dispatcher more often; the configured daily Hobby cron stays daily.
"""
import json
import re
from dataclasses import replace
from datetime import datetime, timedelta
from uuid import UUID

from sqlalchemy import String, cast, func, or_, select
from sqlalchemy.orm import Session

from app.db.models import AgencyProfile, Notification, User
from app.db.models_notifications import PushDevice
from app.db.models_reminders import ReminderCampaign, ReminderDelivery, ReminderEvent, ReminderPreference
from app.db.models_reservations import Reservation, TripCheckinSession
from app.db.models_trips import Trip, TripMemories
from app.modules.notifications.enqueue import add_notification
from app.modules.reminders import service
from app.modules.reminders.catalog import PUSH_CAMPAIGNS, RULES, copy_for
from app.modules.reminders.rules import Candidate, eligible, has_available_trip, utc

TICKET_WINDOW = timedelta(days=1)


def _history_blocks(db: Session, user_id, campaign: ReminderCampaign, scope, now: datetime):
    return select(ReminderDelivery.id).where(
        ReminderDelivery.user_id == user_id, ReminderDelivery.campaign_id == campaign.id,
        ReminderDelivery.is_test.is_(False), scope,
        or_(ReminderDelivery.completed.is_(True), ReminderDelivery.dismissed.is_(True),
            ReminderDelivery.impressions >= campaign.max_impressions,
            ReminderDelivery.snoozed_until > now,
            ReminderDelivery.shown_at > now - timedelta(days=campaign.cooldown_days)),
    ).exists()


def _candidate_users(db: Session, campaign: ReminderCampaign, now: datetime):
    """Filter in SQL before limiting, so ineligible old accounts cannot starve others."""
    device = select(PushDevice.id).where(PushDevice.user_id == User.id, PushDevice.revoked_at.is_(None)).exists()
    query = select(User).outerjoin(ReminderPreference, ReminderPreference.user_id == User.id).where(
        User.account_type == RULES[campaign.id].role, User.account_status == "active", User.deleted_at.is_(None), device,
        or_(ReminderPreference.last_shown_at.is_(None), ReminderPreference.last_shown_at <= now - service.GLOBAL_GAP),
        or_(ReminderPreference.reserved_until.is_(None), ReminderPreference.reserved_until <= now),
        or_(ReminderPreference.preview_until.is_(None), ReminderPreference.preview_until <= now),
        or_(ReminderPreference.disabled_campaigns.is_(None), ~ReminderPreference.disabled_campaigns.like(f'%"{campaign.id}"%')),
    )
    if campaign.id == "traveler_discover":
        booked = select(Reservation.id).where(Reservation.booker_user_id == User.id).exists()
        return query.where(ReminderPreference.discovery_push_enabled.is_(True),
            User.created_at <= now - timedelta(days=campaign.threshold_days), ~booked,
            ~_history_blocks(db, User.id, campaign, ReminderDelivery.scope_key == "account", now))
    query = query.where(or_(ReminderPreference.tips_enabled.is_(None), ReminderPreference.tips_enabled.is_(True)))
    if campaign.id == "agency_pro_expiry":
        return query.join(AgencyProfile, AgencyProfile.owner_user_id == User.id).where(
            AgencyProfile.removed_at.is_(None), AgencyProfile.plan_tier == "pro",
            AgencyProfile.plan_expires_at > now,
            AgencyProfile.plan_expires_at <= now + timedelta(days=campaign.threshold_days),
            ~_history_blocks(db, User.id, campaign, ReminderDelivery.expires_at == AgencyProfile.plan_expires_at, now))
    if campaign.id == "traveler_ticket":
        tickets_used = func.coalesce(ReminderPreference.used_features, "[]").like('%"tickets"%')
        ticket = select(Reservation.id).join(Trip, Trip.id == Reservation.trip_id).where(
            Reservation.booker_user_id == User.id, Reservation.status == "confirmed", Trip.status == "published",
            Trip.removed_at.is_(None), Trip.starts_at > now, Trip.starts_at <= now + TICKET_WINDOW,
            Trip.ends_at > now).exists()
        return query.where(ticket, ~tickets_used,
            ~_history_blocks(db, User.id, campaign, ReminderDelivery.scope_key == "account", now))
    query = query.join(AgencyProfile, AgencyProfile.owner_user_id == User.id).join(Trip, Trip.agency_id == AgencyProfile.id)
    confirmed = select(Reservation.id).where(Reservation.trip_id == Trip.id,
        Reservation.status.in_(("confirmed", "cancellation_requested"))).exists()
    # Normalize UUID formatting for PostgreSQL and the SQLite integration fixture.
    same_scope = func.replace(ReminderDelivery.scope_key, "-", "") == func.replace(cast(Trip.id, String), "-", "")
    query = query.where(AgencyProfile.removed_at.is_(None), Trip.removed_at.is_(None),
        ~_history_blocks(db, User.id, campaign, same_scope, now))
    if campaign.id == "agency_checkin":
        started = select(TripCheckinSession.trip_id).where(TripCheckinSession.trip_id == Trip.id).exists()
        confirmed_for_checkin = select(Reservation.id).where(Reservation.trip_id == Trip.id, Reservation.status == "confirmed").exists()
        return query.where(Trip.status == "published", Trip.starts_at > now,
            Trip.starts_at <= now + timedelta(days=campaign.threshold_days), Trip.ends_at > now,
            confirmed_for_checkin, ~started).distinct()
    shared = select(TripMemories.trip_id).where(TripMemories.trip_id == Trip.id).exists()
    return query.where(Trip.status.in_(("published", "completed")),
        Trip.ends_at <= now - timedelta(days=campaign.threshold_days), Trip.ends_at > now - timedelta(days=30),
        confirmed, ~shared).distinct()


def _candidate(db: Session, user: User, campaign: ReminderCampaign, pref: ReminderPreference,
               now: datetime, delivery: ReminderDelivery | None = None) -> Candidate | None:
    used = set(json.loads(pref.used_features))
    trip_id = reservation_id = None
    excluded = service._blocked_trip_scopes(db, user, campaign, now) if delivery is None else set()
    if delivery is None and campaign.id == "traveler_ticket":
        reservation_id = db.scalar(select(Reservation.id).join(Trip, Trip.id == Reservation.trip_id).where(
            Reservation.booker_user_id == user.id, Reservation.status == "confirmed", Trip.status == "published",
            Trip.removed_at.is_(None), Trip.starts_at > now, Trip.starts_at <= now + TICKET_WINDOW,
            Trip.ends_at > now).order_by(Trip.starts_at, Trip.id).limit(1))
        if reservation_id is None:
            return None
    elif delivery is None and campaign.id == "agency_checkin":
        excluded.update(db.scalars(select(Trip.id).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
            AgencyProfile.owner_user_id == user.id, Trip.starts_at <= now, Trip.ends_at > now)))
    if delivery is not None:
        try:
            if campaign.id in ("agency_checkin", "agency_memories"):
                trip_id = UUID(delivery.scope_key)
            elif campaign.id == "traveler_ticket":
                match = re.fullmatch(r"/traveler/reservations/([0-9a-fA-F-]{36})/ticket", delivery.action_path)
                if match is None:
                    return None
                reservation_id = UUID(match.group(1))
        except (ValueError, AttributeError):
            return None
    candidate = eligible(db, user, campaign, pref, used, now,
        excluded_trips=excluded,
        required_trip_id=trip_id, required_reservation_id=reservation_id)
    if candidate is None:
        return None
    if campaign.id == "traveler_ticket":
        match = re.fullmatch(r"/traveler/reservations/([0-9a-fA-F-]{36})/ticket", candidate.path)
        reservation = db.get(Reservation, UUID(match.group(1))) if match else None
        trip_id = reservation.trip_id if reservation else None
    elif campaign.id in ("agency_checkin", "agency_memories"):
        trip_id = UUID(candidate.scope)
    if trip_id is not None:
        trip = db.get(Trip, trip_id)
        provider_active = db.scalar(select(User.id).join(AgencyProfile, AgencyProfile.owner_user_id == User.id).where(
            AgencyProfile.id == trip.agency_id, AgencyProfile.removed_at.is_(None),
            User.account_status == "active", User.deleted_at.is_(None))) if trip else None
        if trip is None or provider_active is None:
            return None
        if campaign.id in ("agency_checkin", "traveler_ticket"):
            # A saved ticket remains usable during a trip; a departure reminder must not arrive late.
            if utc(trip.starts_at) <= now:
                return None
            if campaign.id == "traveler_ticket" and utc(trip.starts_at) > now + TICKET_WINDOW:
                return None
            candidate = replace(candidate, expires=utc(trip.starts_at))
    return candidate


def _preferences_allow(campaign: ReminderCampaign, pref: ReminderPreference, user: User) -> bool:
    if not campaign.enabled or not campaign.push_enabled or campaign.id not in PUSH_CAMPAIGNS:
        return False
    if campaign.id in json.loads(pref.disabled_campaigns):
        return False
    if user.account_type != RULES[campaign.id].role:
        return False
    return pref.discovery_push_enabled if campaign.id == "traveler_discover" else pref.tips_enabled


def _localized_copy(campaign_id: str, label: str | None) -> dict:
    result = {}
    for locale in ("en", "fr", "ar"):
        copy = copy_for(campaign_id, locale)
        result[locale] = {"title": copy["title"], "body": f'{label}\n{copy["body"]}' if label else copy["body"]}
    return result


def enqueue_reminders(db: Session, limit: int = 100, *, campaign_ids: set[str] | None = None) -> int:
    """Atomically queue at most one optional contact per account in the global gap."""
    now = service.clock()
    count = 0
    campaigns = list(db.scalars(select(ReminderCampaign).where(ReminderCampaign.id.in_(campaign_ids or PUSH_CAMPAIGNS),
        ReminderCampaign.enabled.is_(True), ReminderCampaign.push_enabled.is_(True))
        .order_by(ReminderCampaign.priority.desc(), ReminderCampaign.id)))
    for campaign in campaigns:
        if count >= limit:
            break
        if campaign.id == "traveler_discover" and not has_available_trip(db, now):
            continue
        users = list(db.scalars(_candidate_users(db, campaign, now).order_by(User.created_at, User.id).limit(limit - count)))
        for user in users:
            pref = service.preference(db, user)
            # Recheck after locking: concurrent app views, opt-outs or scheduler runs may have won.
            db.refresh(pref)
            if not _preferences_allow(campaign, pref, user) or (
                pref.last_shown_at and utc(pref.last_shown_at) + service.GLOBAL_GAP > now) or (
                pref.reserved_until and utc(pref.reserved_until) > now) or (
                pref.preview_until and utc(pref.preview_until) > now):
                db.commit()
                continue
            candidate = _candidate(db, user, campaign, pref, now)
            if candidate is None:
                db.commit()
                continue
            delivery = db.scalar(select(ReminderDelivery).where(ReminderDelivery.user_id == user.id,
                ReminderDelivery.campaign_id == campaign.id, ReminderDelivery.scope_key == candidate.scope))
            if delivery is not None and not service._can_show(delivery, campaign, now):
                db.commit()
                continue
            if delivery is None:
                delivery = ReminderDelivery(user_id=user.id, campaign_id=campaign.id, scope_key=candidate.scope,
                    action_path=candidate.path, context_label=candidate.label, expires_at=candidate.expires)
                db.add(delivery)
                db.flush()
            else:
                delivery.action_path, delivery.context_label, delivery.expires_at = candidate.path, candidate.label, candidate.expires
            reservation_id = trip_id = None
            if campaign.id in ("agency_checkin", "agency_memories"):
                trip_id = UUID(candidate.scope)
            elif campaign.id == "traveler_ticket":
                reservation_id = UUID(candidate.path.split("/")[-2])
                trip_id = db.get(Reservation, reservation_id).trip_id
            localized = _localized_copy(campaign.id, candidate.label)
            copy = localized.get(pref.locale, localized["en"])
            add_notification(db, Notification(recipient_user_id=user.id,
                notification_type="trip_discovery" if campaign.id == "traveler_discover" else "contextual_reminder",
                title=copy["title"], body=copy["body"], related_trip_id=trip_id, related_reservation_id=reservation_id,
                data_json={"reminder_id": str(delivery.id), "campaign_id": campaign.id,
                    "action_path": candidate.path, "expires_at": candidate.expires.isoformat(),
                    "context_label": candidate.label, "localized_copy": localized}))
            delivery.completed = True  # A queued contact cannot become a duplicate in-app suggestion.
            pref.last_shown_at = now  # This is a contact attempt, not a claimed push impression.
            service._log(db, delivery, "push_queued")
            # Keep each outbox contact atomic without holding a batch of user locks.
            db.commit()
            count += 1
    db.commit()
    return count


def notification_is_current(db: Session, notification: Notification, *, now: datetime | None = None) -> bool:
    """Suppress revoked, changed, expired and completed contexts before every send/retry."""
    if notification.notification_type not in ("contextual_reminder", "trip_discovery"):
        return True
    now = now or service.clock()
    data = notification.data_json or {}
    try:
        delivery = db.get(ReminderDelivery, UUID(data.get("reminder_id", "")))
        expiration = datetime.fromisoformat(data["expires_at"])
    except (ValueError, TypeError, KeyError, AttributeError):
        return False
    if delivery is None or delivery.is_test or delivery.user_id != notification.recipient_user_id or (
        delivery.campaign_id != data.get("campaign_id")) or delivery.dismissed or utc(delivery.expires_at) <= now or utc(expiration) <= now:
        return False
    user = db.get(User, delivery.user_id)
    pref = db.get(ReminderPreference, delivery.user_id)
    campaign = db.get(ReminderCampaign, delivery.campaign_id)
    if user is None or user.deleted_at is not None or user.account_status != "active" or pref is None or campaign is None:
        return False
    if not _preferences_allow(campaign, pref, user):
        return False
    if campaign.id in ("agency_checkin", "agency_memories") and notification.related_trip_id != UUID(delivery.scope_key):
        return False
    if campaign.id == "traveler_ticket":
        match = re.fullmatch(r"/traveler/reservations/([0-9a-fA-F-]{36})/ticket", delivery.action_path)
        reservation = db.get(Reservation, UUID(match.group(1))) if match else None
        if reservation is None or notification.related_reservation_id != reservation.id or notification.related_trip_id != reservation.trip_id:
            return False
    candidate = _candidate(db, user, campaign, pref, now, delivery)
    if candidate is None or candidate.scope != delivery.scope_key or candidate.path != delivery.action_path:
        return False
    # Rescheduling may shorten validity; never let a queued message outlive the new context.
    expires = min(utc(candidate.expires), utc(expiration), utc(delivery.expires_at))
    notification.data_json = {**data, "expires_at": expires.isoformat()}
    delivery.expires_at = expires
    return expires > now


def record_push_open(db: Session, notification: Notification) -> None:
    """Called only by an ownership-checked individual mark-read, never read-all."""
    if notification.notification_type not in ("contextual_reminder", "trip_discovery"):
        return
    try:
        delivery_id = UUID((notification.data_json or {}).get("reminder_id", ""))
    except (ValueError, TypeError, AttributeError):
        return
    delivery = db.scalar(select(ReminderDelivery).where(ReminderDelivery.id == delivery_id,
        ReminderDelivery.user_id == notification.recipient_user_id, ReminderDelivery.is_test.is_(False)).with_for_update())
    if delivery is None or db.scalar(select(ReminderEvent.id).where(ReminderEvent.delivery_id == delivery.id,
        ReminderEvent.event == "push_opened").limit(1)):
        return
    delivery.clicked_at = delivery.clicked_at or service.clock()
    service._log(db, delivery, "push_opened")
