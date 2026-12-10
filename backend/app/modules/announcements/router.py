from uuid import UUID

from fastapi import APIRouter, BackgroundTasks, Depends, status
from sqlalchemy.orm import Session

from app.core.dependencies import require_account_type
from app.db.models import User
from app.db.models_announcements import TripAnnouncement
from app.db.session import get_db
from app.modules.announcements.schemas import AnnouncementCreateRequest, AnnouncementResponse
from app.modules.announcements.service import AnnouncementService
from app.modules.notifications.push_delivery import dispatch_pending_notifications

router = APIRouter(tags=["announcements"])


@router.post("/agency/trips/{trip_id}/announcements", response_model=AnnouncementResponse, status_code=status.HTTP_201_CREATED)
def publish_announcement(
    trip_id: UUID,
    data: AnnouncementCreateRequest,
    background_tasks: BackgroundTasks,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
) -> TripAnnouncement:
    result = AnnouncementService(db).publish(user.id, trip_id, data)
    background_tasks.add_task(dispatch_pending_notifications)
    return result


@router.get("/agency/trips/{trip_id}/announcements", response_model=list[AnnouncementResponse])
def list_agency_announcements(
    trip_id: UUID,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
) -> list[TripAnnouncement]:
    return AnnouncementService(db).list_for_agency(user.id, trip_id)


@router.get("/trips/{trip_id}/announcements", response_model=list[AnnouncementResponse])
def list_traveler_announcements(
    trip_id: UUID,
    user: User = Depends(require_account_type("traveler")),
    db: Session = Depends(get_db),
) -> list[TripAnnouncement]:
    return AnnouncementService(db).list_for_traveler(user.id, trip_id)
