import json
from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4

from sqlalchemy import func, select
from sqlalchemy.orm import Session
from app.core.errors import AppError
from app.db.models import User
from app.db.models_reminders import ReminderCampaign, ReminderCampaignAudit, ReminderDelivery, ReminderEvent, ReminderPreference
from app.modules.reminders.catalog import RULES, PUSH_CAMPAIGNS, copy_for
from app.modules.reminders.rules import eligible, utc
from app.modules.reminders.schemas import CampaignPatch, PreferencesPatch, PreviewRequest

GLOBAL_GAP = timedelta(hours=48)
CLAIM_LEASE = timedelta(minutes=2)


def clock() -> datetime:
    return datetime.now(timezone.utc)


def preference(db: Session, user: User) -> ReminderPreference:
    # One account lock orders claims, preferences, previews and scheduler actions.
    db.scalar(select(User.id).where(User.id == user.id).with_for_update())
    pref = db.get(ReminderPreference, user.id)
    if pref is None:
        pref = ReminderPreference(user_id=user.id)
        db.add(pref)
        db.flush()
    return pref


def preferences_json(pref: ReminderPreference) -> dict:
    return {key: getattr(pref, key) for key in ("tips_enabled", "offers_enabled", "discovery_push_enabled", "locale")}


def save_preferences(db: Session, user: User, payload: PreferencesPatch) -> dict:
    pref = preference(db, user)
    for key, value in payload.model_dump(exclude_none=True).items():
        if key == "discovery_push_enabled" and user.account_type != "traveler" and value:
            raise AppError("FORBIDDEN", "Trip discovery reminders are for travelers.", status_code=403)
        setattr(pref, key, value)
    pref.updated_at = clock()
    db.commit()
    return preferences_json(pref)


def public_catalog(db: Session, locale: str) -> dict:
    configs = {c.id: c for c in db.scalars(select(ReminderCampaign))}
    return {"items": [{"campaign_id": key, "role": rule.role, "group": rule.group,
        "enabled": bool(configs.get(key) and configs[key].enabled), **copy_for(key, locale)} for key, rule in RULES.items()],
        "guest": {"enabled": bool(configs.get("guest_signup") and configs["guest_signup"].enabled),
            "cooldown_days": configs["guest_signup"].cooldown_days if "guest_signup" in configs else 14,
            "max_impressions": configs["guest_signup"].max_impressions if "guest_signup" in configs else 2,
            "minimum_trip_views": max(3, configs["guest_signup"].threshold_count) if "guest_signup" in configs else 5}}


def _log(db: Session, delivery: ReminderDelivery, event: str) -> None:
    db.add(ReminderEvent(delivery_id=delivery.id, event=event, created_at=clock()))


def serialize(delivery: ReminderDelivery, locale: str) -> dict:
    return {"id": str(delivery.id), "campaign_id": delivery.campaign_id, "is_test": delivery.is_test,
        "group": RULES[delivery.campaign_id].group, "context_label": delivery.context_label,
        "action_path": delivery.action_path, "expires_at": delivery.expires_at, **copy_for(delivery.campaign_id, locale)}


def _allowed(campaign: ReminderCampaign, pref: ReminderPreference, user: User) -> bool:
    rule = RULES.get(campaign.id)
    return bool(rule and rule.role == user.account_type and campaign.enabled
        and campaign.id not in json.loads(pref.disabled_campaigns)
        and (pref.offers_enabled if rule.group == "offer" else pref.tips_enabled))


def _can_show(delivery: ReminderDelivery, campaign: ReminderCampaign, now: datetime) -> bool:
    return (not delivery.dismissed and not delivery.completed and utc(delivery.expires_at) > now
        and delivery.impressions < campaign.max_impressions
        and (delivery.snoozed_until is None or utc(delivery.snoozed_until) <= now)
        and (delivery.shown_at is None or utc(delivery.shown_at) + timedelta(days=campaign.cooldown_days) <= now))


def _blocked_trip_scopes(db: Session, user: User, campaign: ReminderCampaign, now: datetime) -> set[UUID]:
    if campaign.id not in ("agency_checkin", "agency_memories"):
        return set()
    blocked = set()
    for row in db.scalars(select(ReminderDelivery).where(ReminderDelivery.user_id == user.id,
        ReminderDelivery.campaign_id == campaign.id, ReminderDelivery.is_test.is_(False))):
        if row.dismissed or row.completed or row.impressions >= campaign.max_impressions or (
            row.snoozed_until and utc(row.snoozed_until) > now) or (
            row.shown_at and utc(row.shown_at) + timedelta(days=campaign.cooldown_days) > now):
            blocked.add(UUID(row.scope_key))
    return blocked


def claim_next(db: Session, user: User, locale: str, *, preview_only: bool = False) -> dict:
    now = clock()
    pref = preference(db, user)
    pref.locale = locale
    response = {"message": None, "preview_until": pref.preview_until}
    if pref.reserved_until and utc(pref.reserved_until) > now:
        db.commit()
        return response
    # Explicit admin previews bypass cadence and opt-outs, never actual feature access.
    preview = db.scalar(select(ReminderDelivery).where(ReminderDelivery.user_id == user.id,
        ReminderDelivery.is_test.is_(True), ReminderDelivery.shown_at.is_(None), ReminderDelivery.dismissed.is_(False),
        ReminderDelivery.expires_at > now).order_by(ReminderDelivery.created_at, ReminderDelivery.id).limit(1))
    delivery = preview
    preview_mode = pref.preview_until is not None and utc(pref.preview_until) > now
    if not preview_mode and not preview_only and delivery is None and (pref.last_shown_at is None or utc(pref.last_shown_at) + GLOBAL_GAP <= now):
        used = set(json.loads(pref.used_features))
        for campaign in db.scalars(select(ReminderCampaign).order_by(ReminderCampaign.priority.desc(), ReminderCampaign.id)):
            if not _allowed(campaign, pref, user):
                continue
            candidate = eligible(db, user, campaign, pref, used, now, excluded_trips=_blocked_trip_scopes(db, user, campaign, now))
            if candidate is None:
                continue
            current = db.scalar(select(ReminderDelivery).where(ReminderDelivery.user_id == user.id,
                ReminderDelivery.campaign_id == campaign.id, ReminderDelivery.scope_key == candidate.scope))
            if current is None:
                current = ReminderDelivery(user_id=user.id, campaign_id=campaign.id, scope_key=candidate.scope,
                    action_path=candidate.path, context_label=candidate.label, expires_at=candidate.expires)
                db.add(current)
                db.flush()
            else:
                # Account-scoped tips can point at a newer eligible trip, without resetting history.
                current.action_path, current.context_label, current.expires_at = candidate.path, candidate.label, candidate.expires
            if _can_show(current, campaign, now):
                delivery = current
                break
    if delivery:
        delivery.claimed_at = now
        pref.reserved_until = now + CLAIM_LEASE
        pref.reserved_delivery_id = delivery.id
        response["message"] = serialize(delivery, locale)
    db.commit()
    return response


def record_event(db: Session, user: User, delivery_id: UUID, event: str) -> dict:
    now = clock()
    pref = preference(db, user)
    delivery = db.scalar(select(ReminderDelivery).where(ReminderDelivery.id == delivery_id, ReminderDelivery.user_id == user.id))
    if delivery is None:
        raise AppError("REMINDER_NOT_FOUND", "Reminder was not found.", status_code=404)
    if event == "abandoned":
        if pref.reserved_delivery_id == delivery.id:
            pref.reserved_until = pref.reserved_delivery_id = None
        db.commit()
        return {"accepted": True}
    if event == "shown":
        # Idempotent acknowledgements after a successful draw do not add impressions.
        if delivery.shown_at and delivery.claimed_at and utc(delivery.shown_at) >= utc(delivery.claimed_at):
            db.commit()
            return {"accepted": True}
        if pref.reserved_delivery_id != delivery.id or pref.reserved_until is None or utc(pref.reserved_until) <= now:
            raise AppError("REMINDER_CLAIM_EXPIRED", "This reminder is no longer reserved.", status_code=409)
        if utc(delivery.expires_at) <= now:
            raise AppError("REMINDER_EXPIRED", "This reminder has expired.", status_code=409)
        if not delivery.is_test:
            campaign = db.get(ReminderCampaign, delivery.campaign_id)
            candidate = eligible(db, user, campaign, pref, set(json.loads(pref.used_features)), now,
                excluded_trips=_blocked_trip_scopes(db, user, campaign, now)) if campaign and _allowed(campaign, pref, user) else None
            if not candidate or candidate.scope != delivery.scope_key or not _can_show(delivery, campaign, now):
                raise AppError("REMINDER_EXPIRED", "This reminder is no longer relevant.", status_code=409)
            pref.last_shown_at = now
        delivery.shown_at = now
        delivery.impressions += 1
        pref.reserved_until = pref.reserved_delivery_id = None
        _log(db, delivery, "shown")
    else:
        if delivery.shown_at is None:
            raise AppError("REMINDER_NOT_SHOWN", "Open the reminder before responding.", status_code=409)
        recorded = db.scalar(select(ReminderEvent.id).where(ReminderEvent.delivery_id == delivery.id,
            ReminderEvent.event == event, ReminderEvent.created_at >= delivery.shown_at).limit(1))
        if recorded is not None:
            db.commit()
            return {"accepted": True}
        if event == "clicked":
            if delivery.clicked_at is None:
                delivery.clicked_at = now
                _log(db, delivery, event)
        elif not delivery.dismissed:
            if event == "snoozed":
                campaign = db.get(ReminderCampaign, delivery.campaign_id)
                delivery.snoozed_until = now + timedelta(days=max(2, campaign.cooldown_days))
            elif event in ("dismissed", "never_again"):
                delivery.dismissed = True
                if event == "never_again" and not delivery.is_test:
                    disabled = set(json.loads(pref.disabled_campaigns))
                    disabled.add(delivery.campaign_id)
                    pref.disabled_campaigns = json.dumps(sorted(disabled))
            _log(db, delivery, event)
    db.commit()
    return {"accepted": True}


def feature_used(db: Session, user: User, feature: str) -> dict:
    pref = preference(db, user)
    used = set(json.loads(pref.used_features))
    used.add(feature)
    pref.used_features = json.dumps(sorted(used))
    campaign_id = {"tickets": "traveler_ticket", "memories": "traveler_memories", "sharing": "agency_sharing"}[feature]
    for delivery in db.scalars(select(ReminderDelivery).where(ReminderDelivery.user_id == user.id,
        ReminderDelivery.campaign_id == campaign_id, ReminderDelivery.is_test.is_(False), ReminderDelivery.completed.is_(False))):
        delivery.completed = True
        _log(db, delivery, "completed")
    db.commit()
    return {"recorded": True}


def campaign_json(c: ReminderCampaign) -> dict:
    return {key: getattr(c, key) for key in ("id", "enabled", "push_enabled", "priority", "cooldown_days", "max_impressions", "threshold_days", "threshold_count", "version", "updated_by", "updated_at")}


def admin_campaigns(db: Session) -> dict:
    counts = {}
    for campaign_id, event, count in db.execute(select(ReminderDelivery.campaign_id, ReminderEvent.event, func.count()).join(
        ReminderEvent, ReminderEvent.delivery_id == ReminderDelivery.id).where(ReminderDelivery.is_test.is_(False))
        .group_by(ReminderDelivery.campaign_id, ReminderEvent.event)):
        counts.setdefault(campaign_id, {})[event] = count
    return {"items": [{**campaign_json(c), "role": RULES[c.id].role, "group": RULES[c.id].group, "supports_push": c.id in PUSH_CAMPAIGNS,
        "copy": {locale: copy_for(c.id, locale) for locale in ("en", "fr", "ar")}, "counts": counts.get(c.id, {})}
        for c in db.scalars(select(ReminderCampaign).order_by(ReminderCampaign.priority.desc(), ReminderCampaign.id)) if c.id in RULES]}


def update_campaign(db: Session, key: str, payload: CampaignPatch) -> dict:
    campaign = db.scalar(select(ReminderCampaign).where(ReminderCampaign.id == key).with_for_update())
    if campaign is None or key not in RULES:
        raise AppError("REMINDER_NOT_FOUND", "Campaign was not found.", status_code=404)
    if campaign.version != payload.expected_version:
        raise AppError("REMINDER_CHANGED", "Another administrator changed this rule. Refresh before saving.", status_code=409)
    if payload.push_enabled and key not in PUSH_CAMPAIGNS:
        raise AppError("INVALID_REMINDER_RULE", "Push delivery is not supported for this campaign.", status_code=422)
    if key == "agency_pro_expiry" and payload.threshold_days < 1:
        raise AppError("INVALID_REMINDER_RULE", "Pro expiry reminders need at least one day of advance notice.", status_code=422)
    if key == "agency_pro" and payload.cooldown_days < 14:
        raise AppError("INVALID_REMINDER_RULE", "Pro offers must be at least fourteen days apart.", status_code=422)
    if key == "traveler_discover" and payload.threshold_days < 50:
        raise AppError("INVALID_REMINDER_RULE", "Discovery reminders require at least fifty days without a booking.", status_code=422)
    if key == "guest_signup" and not 3 <= payload.threshold_count <= 50:
        raise AppError("INVALID_REMINDER_RULE", "Guest reminders require between three and fifty different trip views.", status_code=422)
    if key == "traveler_companions" and payload.threshold_count < 1:
        raise AppError("INVALID_REMINDER_RULE", "The completed trip threshold must be at least one.", status_code=422)
    before = campaign_json(campaign)
    changes = {}
    for field in ("enabled", "push_enabled", "priority", "cooldown_days", "max_impressions", "threshold_days", "threshold_count"):
        value = getattr(payload, field)
        if before[field] != value:
            changes[field] = {"from": before[field], "to": value}
            setattr(campaign, field, value)
    if changes:
        campaign.version += 1
        campaign.updated_by = payload.actor.strip()
        campaign.updated_at = clock()
        db.add(ReminderCampaignAudit(campaign_id=key, actor=payload.actor.strip(), changes=json.dumps(changes)))
    db.commit()
    return campaign_json(campaign)


def create_preview(db: Session, payload: PreviewRequest) -> dict:
    rule = RULES.get(payload.campaign_id)
    user = db.scalar(select(User).where(func.lower(User.email) == payload.email.strip().lower(),
        User.account_status == "active", User.deleted_at.is_(None)))
    if user is None:
        raise AppError("ACCOUNT_NOT_FOUND", "No active account has this email.", status_code=404)
    if rule is None or rule.role != user.account_type:
        raise AppError("INVALID_REMINDER_AUDIENCE", "Choose a reminder matching this account’s role. Guest previews are available in the debug app.", status_code=422)
    pref = preference(db, user)
    now = clock()
    # Keep previews bounded; a new preview replaces unviewed tests for this account.
    for old in db.scalars(select(ReminderDelivery).where(ReminderDelivery.user_id == user.id,
        ReminderDelivery.is_test.is_(True), ReminderDelivery.shown_at.is_(None), ReminderDelivery.expires_at > now)):
        old.dismissed = True
        if pref.reserved_delivery_id == old.id:
            pref.reserved_until = pref.reserved_delivery_id = None
    pref.preview_until = now + timedelta(minutes=30)
    delivery = ReminderDelivery(user_id=user.id, campaign_id=payload.campaign_id, scope_key=f"preview:{uuid4()}",
        action_path="/agency" if user.account_type == "agency_owner" else "/traveler", context_label=None,
        is_test=True, expires_at=now + timedelta(minutes=10))
    db.add(delivery)
    db.flush()
    _log(db, delivery, "preview_queued")
    db.add(ReminderCampaignAudit(campaign_id=payload.campaign_id, actor=payload.actor.strip(),
        changes=json.dumps({"preview_for_user_id": str(user.id)})))
    db.commit()
    return {"queued": True, "expires_at": delivery.expires_at, "preview_until": pref.preview_until}


def end_preview(db: Session, email: str, actor: str) -> dict:
    user = db.scalar(select(User).where(func.lower(User.email) == email.strip().lower(), User.deleted_at.is_(None)))
    if user is None:
        raise AppError("ACCOUNT_NOT_FOUND", "No account has this email.", status_code=404)
    pref = preference(db, user)
    pref.preview_until = None
    rows = list(db.scalars(select(ReminderDelivery).where(ReminderDelivery.user_id == user.id, ReminderDelivery.is_test.is_(True))
        .order_by(ReminderDelivery.created_at.desc()).limit(100)))
    for row in rows:
        if row.shown_at is None and not row.dismissed:
            row.dismissed = True
            _log(db, row, "preview_cancelled")
        if pref.reserved_delivery_id == row.id:
            pref.reserved_until = pref.reserved_delivery_id = None
    if rows:
        db.add(ReminderCampaignAudit(campaign_id=rows[0].campaign_id, actor=actor.strip(), changes=json.dumps({"preview_ended_for_user_id": str(user.id)})))
    db.commit()
    return {"ended": True}


def recent_history(db: Session, *, tests: bool, limit: int = 60) -> dict:
    rows = db.execute(select(ReminderEvent, ReminderDelivery, User.email).join(ReminderDelivery,
        ReminderDelivery.id == ReminderEvent.delivery_id).join(User, User.id == ReminderDelivery.user_id)
        .where(ReminderDelivery.is_test == tests).order_by(ReminderEvent.created_at.desc(), ReminderEvent.id).limit(limit))
    return {"items": [{"id": str(e.id), "campaign_id": d.campaign_id, "event": e.event, "email": email,
        "is_test": d.is_test, "created_at": e.created_at} for e, d, email in rows]}


def enqueue_discovery_reminders(db: Session, limit: int = 100) -> int:
    """Compatibility entry point for discovery-only callers."""
    from app.modules.reminders.push_reminders import enqueue_reminders
    return enqueue_reminders(db, limit, campaign_ids={"traveler_discover"})


def enqueue_scheduled_reminders(db: Session, limit: int = 100) -> int:
    from app.modules.reminders.push_reminders import enqueue_reminders
    return enqueue_reminders(db, limit)
