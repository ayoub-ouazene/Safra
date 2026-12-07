from datetime import datetime, timezone
from uuid import uuid4

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.db.models import Notification
from app.db.models_notifications import PushDelivery, PushDevice


def add_notification(db: Session, notification: Notification) -> None:
    """Keep the inbox record and its push targets in the same transaction."""
    if notification.id is None:
        notification.id = uuid4()
    device_ids = list(db.scalars(select(PushDevice.id).where(
        PushDevice.user_id == notification.recipient_user_id,
        PushDevice.revoked_at.is_(None),
    )))
    notification.push_status = "queued" if device_ids else "skipped"
    db.add(notification)
    now = datetime.now(timezone.utc)
    for device_id in device_ids:
        db.add(PushDelivery(
            id=uuid4(), notification_id=notification.id, device_id=device_id,
            status="queued", attempts=0, next_attempt_at=now,
        ))
