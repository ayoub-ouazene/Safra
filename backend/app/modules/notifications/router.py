from uuid import UUID

from fastapi import APIRouter, Depends, Response, status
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
