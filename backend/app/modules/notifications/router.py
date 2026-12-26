from uuid import UUID
import logging
import secrets

from fastapi import APIRouter, Depends, HTTPException, Request, Response, status
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.db.models import Notification, User
from app.db.models_notifications import PushDevice
from app.db.session import get_db
from app.modules.notifications.schemas import (
    NotificationResponse,
    PushDeviceRequest,
    PushDeviceResponse,
)
from app.modules.notifications.service import NotificationService
from app.modules.notifications.push_delivery import dispatch_pending_notifications
from app.core.config import get_settings

router = APIRouter(tags=["notifications"])


@router.get("/me/notifications", response_model=list[NotificationResponse])
def list_notifications(
    unread_only: bool = False,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> list[Notification]:
    return NotificationService(db).list_notifications(user.id, unread_only)


@router.patch("/me/notifications/{notification_id}/read", response_model=NotificationResponse)
def mark_notification_read(
    notification_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Notification:
    return NotificationService(db).mark_read(user.id, notification_id)


@router.post("/me/notifications/read-all")
def mark_all_notifications_read(
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> dict[str, int]:
    return {"updated_count": NotificationService(db).mark_all_read(user.id)}


@router.put("/me/push-devices", response_model=PushDeviceResponse)
def register_push_device(
    data: PushDeviceRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> PushDevice:
    return NotificationService(db).register_device(user.id, data)


@router.delete("/me/push-devices/{device_id}", status_code=status.HTTP_204_NO_CONTENT)
def revoke_push_device(
    device_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
) -> Response:
    NotificationService(db).revoke_device(user.id, device_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/internal/push-dispatch", include_in_schema=False)
def dispatch_push_queue(request: Request, db: Session = Depends(get_db)) -> dict[str, int]:
    secret = get_settings().cron_secret
    supplied = request.headers.get("authorization", "")
    if not secret or not secrets.compare_digest(supplied, f"Bearer {secret}"):
        raise HTTPException(status_code=401, detail="Unauthorized")
    from app.modules.billing.service import expire_agency_plans
    expire_agency_plans(db)
    # Sweep abandoned shares even if the phone was powered off or disconnected.
    from datetime import datetime, timezone
    from sqlalchemy import delete
    from app.db.models_reservations import TripLocationShare
    try:
        db.execute(delete(TripLocationShare).where(TripLocationShare.expires_at <= datetime.now(timezone.utc)))
        db.commit()
    except Exception:
        db.rollback()
        logging.getLogger(__name__).warning("location_cleanup_failed")
    from app.modules.reminders.service import enqueue_scheduled_reminders
    try:
        enqueue_scheduled_reminders(db)
    except Exception as error:
        # Optional discovery must never stop reservation and account push delivery.
        db.rollback()
        logging.getLogger(__name__).warning("reminder_scheduler_failed error_type=%s", type(error).__name__)
    return {"processed": dispatch_pending_notifications(limit=100)}
