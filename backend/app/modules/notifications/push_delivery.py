"""Best-effort FCM dispatch from the transactional notification outbox."""

import json
from datetime import datetime, timedelta, timezone
from functools import lru_cache
from uuid import UUID

import firebase_admin
from firebase_admin import credentials, messaging
from sqlalchemy import or_, select

from app.core.config import get_settings
from app.db.models import Notification
from app.db.models_notifications import PushDelivery, PushDevice
from app.db.session import SessionLocal

MAX_ATTEMPTS = 5
LEASE = timedelta(minutes=5)
RETRY_DELAYS = (timedelta(minutes=1), timedelta(minutes=5), timedelta(minutes=30), timedelta(hours=2))


@lru_cache(maxsize=1)
def _firebase_app() -> firebase_admin.App | None:
    raw = get_settings().firebase_service_account_json
    if not raw:
        return None
    service_account = json.loads(raw)
    if service_account.get("type") != "service_account":
        raise ValueError("FIREBASE_SERVICE_ACCOUNT_JSON must contain a service account")
    return firebase_admin.initialize_app(credentials.Certificate(service_account), name="safra-push")


def _claim_due(limit: int) -> list[UUID]:
    now = datetime.now(timezone.utc)
    with SessionLocal() as db:
        rows = list(db.scalars(
            select(PushDelivery).where(or_(
                (PushDelivery.status.in_(("queued", "failed"))) & (PushDelivery.next_attempt_at <= now) & (PushDelivery.attempts < MAX_ATTEMPTS),
                (PushDelivery.status == "sending") & (PushDelivery.claimed_at <= now - LEASE),
            )).order_by(PushDelivery.next_attempt_at, PushDelivery.id).limit(limit).with_for_update(skip_locked=True)
        ))
        claimed = []
        for row in rows:
            if row.attempts >= MAX_ATTEMPTS:
                row.status = "failed"
                _update_parent(db, row.notification_id)
                continue
            row.status = "sending"
            row.attempts += 1
            row.claimed_at = now
            claimed.append(row.id)
        db.commit()
        return claimed


def _push_preview(value: str, max_bytes: int) -> str:
    encoded = value.encode("utf-8")
    if len(encoded) <= max_bytes:
        return value
    return encoded[:max_bytes - 3].decode("utf-8", errors="ignore") + "…"


def _message(notification: Notification, device: PushDevice) -> messaging.Message:
    data = {
        "notification_id": str(notification.id),
        "recipient_user_id": str(notification.recipient_user_id),
        "type": notification.notification_type,
    }
    for key, value in (
        ("trip_id", notification.related_trip_id),
        ("reservation_id", notification.related_reservation_id),
        ("announcement_id", notification.related_announcement_id),
    ):
        if value is not None:
            data[key] = str(value)
    ttl = None
    apns_headers = {"apns-collapse-id": str(notification.id)}
    if notification.notification_type in ("contextual_reminder", "trip_discovery"):
        payload = notification.data_json or {}
        # Only reviewed server-owned metadata is forwarded; localized_copy stays in the inbox record.
        for key in ("reminder_id", "campaign_id", "action_path", "expires_at", "context_label"):
            value = payload.get(key)
            if isinstance(value, str):
                data[key] = _push_preview(value, 600 if key == "context_label" else 400)
        try:
            expiration = datetime.fromisoformat(payload["expires_at"])
            if expiration.tzinfo is None:
                expiration = expiration.replace(tzinfo=timezone.utc)
            ttl = max(timedelta(), min(expiration - datetime.now(timezone.utc), timedelta(days=1)))
            apns_headers["apns-expiration"] = str(int(expiration.timestamp()))
        except (KeyError, TypeError, ValueError):
            # Delivery validation rejects invalid reminders before this serializer is called.
            ttl = timedelta()
    return messaging.Message(
        token=device.fcm_token,
        notification=messaging.Notification(
            title=_push_preview(notification.title, 256),
            body=_push_preview(notification.body, 1024),
        ),
        data=data,
        android=messaging.AndroidConfig(
            ttl=ttl,
            priority="high" if notification.notification_type == "contextual_reminder" else None,
            notification=messaging.AndroidNotification(
                channel_id="safra_notifications", tag=str(notification.id),
                icon="safra_notification_icon", color="#147D6B",
            ),
        ),
        apns=messaging.APNSConfig(headers=apns_headers),
    )


def _update_parent(db, notification_id: UUID) -> None:
    notification = db.get(Notification, notification_id)
    if notification is None:
        return
    rows = list(db.scalars(select(PushDelivery).where(PushDelivery.notification_id == notification_id)))
    if not rows or all(row.status == "skipped" for row in rows):
        notification.push_status = "skipped"
    elif any(row.status in ("queued", "sending") or (row.status == "failed" and row.attempts < MAX_ATTEMPTS) for row in rows):
        notification.push_status = "queued"
    elif any(row.status == "sent" for row in rows):
        notification.push_status = "sent"
    else:
        notification.push_status = "failed"
    notification.push_attempts = max((row.attempts for row in rows), default=0)
    notification.last_push_error = next((row.last_error for row in rows if row.last_error), None)


def _deliver(delivery_id: UUID, app: firebase_admin.App) -> None:
    with SessionLocal() as db:
        delivery = db.get(PushDelivery, delivery_id)
        if delivery is None or delivery.status != "sending":
            return
        notification = db.get(Notification, delivery.notification_id)
        device = db.get(PushDevice, delivery.device_id)
        if notification is None or device is None or device.revoked_at is not None or device.user_id != notification.recipient_user_id:
            delivery.status = "skipped"
            _update_parent(db, delivery.notification_id)
            db.commit()
            return
        if notification.notification_type in ("contextual_reminder", "trip_discovery"):
            from app.modules.reminders.push_reminders import notification_is_current
            try:
                current = notification_is_current(db, notification)
            except (ValueError, TypeError, KeyError, AttributeError):
                current = False
            if not current:
                delivery.status = "skipped"
                delivery.last_error = None
                _update_parent(db, delivery.notification_id)
                db.commit()
                return
        try:
            message = _message(notification, device)
            messaging.send(message, app=app)
        except Exception as error:
            # Keep credentials, device tokens and message bodies out of error storage.
            delivery.last_error = type(error).__name__[:160]
            delivery.status = "failed"
            if isinstance(error, messaging.UnregisteredError):
                device.revoked_at = datetime.now(timezone.utc)
                device.updated_at = device.revoked_at
                delivery.attempts = MAX_ATTEMPTS
            elif delivery.attempts < MAX_ATTEMPTS:
                delivery.next_attempt_at = datetime.now(timezone.utc) + RETRY_DELAYS[delivery.attempts - 1]
        else:
            delivery.status = "sent"
            delivery.sent_at = datetime.now(timezone.utc)
            delivery.last_error = None
        _update_parent(db, delivery.notification_id)
        db.commit()


def dispatch_pending_notifications(limit: int = 20) -> int:
    """Can run after an API response or from a scheduled endpoint."""
    app = _firebase_app()
    if app is None:
        return 0
    claimed = _claim_due(limit)
    for delivery_id in claimed:
        _deliver(delivery_id, app)
    return len(claimed)
