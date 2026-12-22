from uuid import UUID

from fastapi import APIRouter, BackgroundTasks, Depends, Query, status
from fastapi.responses import StreamingResponse
from sqlalchemy.orm import Session

from app.core.dependencies import require_account_type
from app.db.models import User
from app.db.session import get_db
from app.modules.memories.schemas import MemoriesLinkCheckResponse, MemoriesPhotosResponse, MemoriesPublishRequest, MemoriesResponse
from app.modules.memories.service import MemoriesService, check_public_access, parse_drive_folder_url
from app.modules.notifications.push_delivery import dispatch_pending_notifications

router = APIRouter(tags=["trip memories"])


@router.post("/agency/trips/{trip_id}/memories/check-link", response_model=MemoriesLinkCheckResponse)
def check_memories_link(trip_id: UUID, data: MemoriesPublishRequest, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    MemoriesService(db)._owned_trip(user.id, trip_id)
    folder_id, resource_key, canonical = parse_drive_folder_url(data.folder_url)
    return MemoriesLinkCheckResponse(folder_url=canonical, access_status=check_public_access(folder_id, resource_key))


@router.get("/agency/trips/{trip_id}/memories", response_model=MemoriesResponse)
def get_agency_memories(trip_id: UUID, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return MemoriesService(db).get_for_agency(user.id, trip_id)


@router.put("/agency/trips/{trip_id}/memories", response_model=MemoriesResponse)
def publish_memories(trip_id: UUID, data: MemoriesPublishRequest, background_tasks: BackgroundTasks, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    result = MemoriesService(db).publish(user.id, trip_id, data)
    background_tasks.add_task(dispatch_pending_notifications)
    return result


@router.delete("/agency/trips/{trip_id}/memories", status_code=status.HTTP_204_NO_CONTENT)
def remove_memories(trip_id: UUID, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    MemoriesService(db).remove(user.id, trip_id)


@router.get("/trips/{trip_id}/memories", response_model=MemoriesResponse)
def get_traveler_memories(trip_id: UUID, user: User = Depends(require_account_type("traveler")), db: Session = Depends(get_db)):
    return MemoriesService(db).get_for_traveler(user.id, trip_id)


@router.get("/trips/{trip_id}/memories/photos", response_model=MemoriesPhotosResponse)
def list_memories_photos(trip_id: UUID, page_token: str | None = Query(default=None, max_length=1024), user: User = Depends(require_account_type("traveler")), db: Session = Depends(get_db)):
    return MemoriesService(db).list_photos(user.id, trip_id, page_token)


@router.get("/trips/{trip_id}/memories/photos/{photo_id}/image")
def get_memories_photo(trip_id: UUID, photo_id: str, user: User = Depends(require_account_type("traveler")), db: Session = Depends(get_db)):
    media_type, chunks = MemoriesService(db).open_photo(user.id, trip_id, photo_id)
    return StreamingResponse(chunks, media_type=media_type, headers={
        "Cache-Control": "private, no-store",
        "X-Content-Type-Options": "nosniff",
    })
