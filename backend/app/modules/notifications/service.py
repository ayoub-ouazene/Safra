from datetime import datetime, timezone
from uuid import UUID, uuid4

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import Notification
from app.db.models_notifications import PushDevice
from app.modules.notifications.schemas import PushDeviceRequest


class NotificationService:
    def __init__(self, db: Session) -> None:
        self.db = db

    def list_notifications(self, user_id: UUID, unread_only: bool = False) -> list[Notification]:
        query = select(Notification).where(Notification.recipient_user_id == user_id).order_by(Notification.created_at.desc(), Notification.id)
        if unread_only:
            query = query.where(Notification.read_at.is_(None))
        return list(self.db.scalars(query))

    def mark_read(self, user_id: UUID, notification_id: UUID) -> Notification:
        notification = self.db.scalar(select(Notification).where(
            Notification.id == notification_id,
            Notification.recipient_user_id == user_id,
        ).with_for_update())
        if notification is None:
            raise AppError("NOTIFICATION_NOT_FOUND", "Notification was not found.", status_code=404)
        if notification.notification_type in ("contextual_reminder", "trip_discovery"):
            from app.modules.reminders.push_reminders import record_push_open
            record_push_open(self.db, notification)
        notification.read_at = notification.read_at or datetime.now(timezone.utc)
        self.db.commit()
        self.db.refresh(notification)
        return notification

    def mark_all_read(self, user_id: UUID) -> int:
        notifications = list(self.db.scalars(select(Notification).where(
            Notification.recipient_user_id == user_id,
            Notification.read_at.is_(None),
        ).with_for_update()))
        now = datetime.now(timezone.utc)
        for notification in notifications:
            notification.read_at = now
        self.db.commit()
        return len(notifications)

    def register_device(self, user_id: UUID, data: PushDeviceRequest) -> PushDevice:
        now = datetime.now(timezone.utc)
        device = self.db.scalar(select(PushDevice).where(PushDevice.fcm_token == data.fcm_token).with_for_update())
        if device is None:
            device = PushDevice(
                id=uuid4(), user_id=user_id, fcm_token=data.fcm_token,
                platform=data.platform, device_label=data.device_label,
                last_seen_at=now, created_at=now, updated_at=now,
            )
            self.db.add(device)
        else:
            if device.user_id != user_id:
                if device.revoked_at is None:
                    raise AppError("PUSH_DEVICE_CONFLICT", "This push token belongs to another account.", status_code=409)
                device.user_id = user_id
            device.platform = data.platform
            device.device_label = data.device_label
            device.last_seen_at = now
            device.updated_at = now
            device.revoked_at = None
        self.db.commit()
        self.db.refresh(device)
        return device

    def revoke_device(self, user_id: UUID, device_id: UUID) -> None:
        device = self.db.scalar(select(PushDevice).where(
            PushDevice.id == device_id,
            PushDevice.user_id == user_id,
        ).with_for_update())
        if device is None:
            raise AppError("PUSH_DEVICE_NOT_FOUND", "Push device was not found.", status_code=404)
        device.revoked_at = datetime.now(timezone.utc)
        device.updated_at = device.revoked_at
        self.db.commit()
