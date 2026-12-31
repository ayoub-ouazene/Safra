from datetime import datetime
from decimal import Decimal
from typing import Annotated
from uuid import UUID

from app.core.dependencies import get_current_user, require_account_type
from app.core.errors import AppError
from app.db.models import User
from app.db.session import get_db
from app.modules.files.service import CloudinaryFileService
from app.modules.notifications.push_delivery import dispatch_pending_notifications
from app.modules.trips.published_updates import PublishedTripUpdates
from app.modules.trips.schemas import (
    AgencyTripResponse,
    NearbyTripFilters,
    NearbyTripResponse,
    PublishedTripDetails,
    PublishedTripUpdate,
    TripCover,
    TripCreate,
    TripResponse,
    TripSearchFilters,
    TripSearchResponse,
    TripUpdate,
)
from app.modules.trips.service import TripService
from fastapi import APIRouter, BackgroundTasks, Depends, File, Form, Header, Query, UploadFile
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from pydantic import ValidationError
from sqlalchemy.orm import Session

router = APIRouter(tags=["trips"])


def explore_traveler(
    exclude_joined: bool = False,
    credentials: HTTPAuthorizationCredentials | None = Depends(HTTPBearer(auto_error=False)),
    db: Session = Depends(get_db),
) -> User | None:
    if not exclude_joined:
        return None
    user = get_current_user(credentials, db)
    if user.account_type != "traveler":
        raise AppError("FORBIDDEN", "This filter is for travelers.", status_code=403)
    return user


@router.get("/trips", response_model=TripSearchResponse)
def list_public_trips(
    departure_wilaya_code: str | None = None,
    destination_wilaya_code: str | None = None,
    category_code: str | None = None,
    query: str | None = Query(default=None, min_length=1, max_length=120),
    sort_by: str = Query(default="starts_soon"),
    starts_after: datetime | None = None,
    starts_before: datetime | None = None,
    duration_days: int | None = Query(default=None, ge=1),
    min_price_dzd: Decimal | None = Query(default=None, ge=0),
    max_price_dzd: Decimal | None = Query(default=None, ge=0),
    available_only: bool = False,
    limit: int = Query(default=20, ge=1, le=100),
    offset: int = Query(default=0, ge=0),
    db: Session = Depends(get_db),
    traveler: User | None = Depends(explore_traveler),
):
    filters = TripSearchFilters(
        departure_wilaya_code=departure_wilaya_code,
        destination_wilaya_code=destination_wilaya_code,
        category_code=category_code,
        query=query,
        sort_by=sort_by,
        starts_after=starts_after,
        starts_before=starts_before,
        duration_days=duration_days,
        min_price_dzd=min_price_dzd,
        max_price_dzd=max_price_dzd,
        available_only=available_only,
        limit=limit,
        offset=offset,
    )
    return TripService(db).list_public_trips(filters, traveler_user_id=traveler.id if traveler else None)


@router.post("/trips/nearby", response_model=NearbyTripResponse)
def nearby_trips(filters: NearbyTripFilters, db: Session = Depends(get_db),
                 traveler: User | None = Depends(explore_traveler)):
    return TripService(db).list_public_trips(filters, traveler_user_id=traveler.id if traveler else None)


@router.get("/trips/{trip_id}")
def get_public_trip(trip_id: UUID, db: Session = Depends(get_db)):
    return TripService(db).public_trip_detail(trip_id)


@router.get("/agency/trips", response_model=list[AgencyTripResponse])
def list_agency_trips(include_undated: bool = False, include_deletion: bool = False, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return TripService(db).list_agency_trips(user.id, include_undated=include_undated, include_deletion=include_deletion)


@router.post("/agency/trips", response_model=TripResponse, status_code=201)
def create_trip(payload: TripCreate, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return TripService(db).create_draft(user.id, payload)


@router.post("/agency/trips/{trip_id}/template", response_model=TripResponse, status_code=201)
def use_as_template(trip_id: UUID, user: User = Depends(require_account_type("agency_owner")),
                    db: Session = Depends(get_db), idempotency_key: UUID | None = Header(default=None)):
    return TripService(db).from_template(user.id, trip_id, idempotency_key)


@router.patch("/agency/trips/{trip_id}", response_model=TripResponse)
def update_trip(trip_id: UUID, payload: TripUpdate, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return TripService(db).update_draft(user.id, trip_id, payload)


@router.post("/agency/trips/{trip_id}/publish", response_model=TripResponse)
def publish_trip(trip_id: UUID, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return TripService(db).publish(user.id, trip_id)


@router.get("/agency/trips/{trip_id}/published-details", response_model=PublishedTripDetails)
def read_published_details(
    trip_id: UUID,
    user: Annotated[User, Depends(require_account_type("agency_owner"))],
    db: Annotated[Session, Depends(get_db)],
):
    return PublishedTripUpdates(db).read(user.id, trip_id)


@router.patch("/agency/trips/{trip_id}/published-details", response_model=PublishedTripDetails)
def update_published_details(
    trip_id: UUID,
    payload: PublishedTripUpdate,
    background_tasks: BackgroundTasks,
    user: Annotated[User, Depends(require_account_type("agency_owner"))],
    db: Annotated[Session, Depends(get_db)],
):
    result, has_notifications = PublishedTripUpdates(db).update(user.id, trip_id, payload)
    if has_notifications:
        background_tasks.add_task(dispatch_pending_notifications)
    return result


@router.post("/agency/trips/{trip_id}/published-details/cover", response_model=PublishedTripDetails)
async def update_published_details_with_cover(
    trip_id: UUID,
    background_tasks: BackgroundTasks,
    changes: Annotated[str, Form(max_length=100_000)],
    image: Annotated[UploadFile, File()],
    user: Annotated[User, Depends(require_account_type("agency_owner"))],
    db: Annotated[Session, Depends(get_db)],
    replace_cover_id: Annotated[UUID | None, Form()] = None,
):
    try:
        payload = PublishedTripUpdate.model_validate_json(changes)
    except ValidationError as error:
        raise AppError("TRIP_INVALID_DETAILS", "The trip details are invalid.", status_code=422) from error

    updates = PublishedTripUpdates(db)
    try:
        trip, locked, _, notify = updates.apply(user.id, trip_id, payload, cover_change=True)
        await CloudinaryFileService(db).upload_image(
            user,
            image,
            purpose="trip_image",
            trip_id=trip_id,
            is_cover=True,
            replace_cover_id=replace_cover_id,
            published_details=True,
        )
    except Exception:
        db.rollback()
        raise
    if notify:
        background_tasks.add_task(dispatch_pending_notifications)
    return updates.details(trip, locked)


@router.delete("/agency/trips/{trip_id}", status_code=204)
def delete_trip(trip_id: UUID, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    TripService(db).delete_trip(user.id, trip_id)


@router.post("/agency/trips/{trip_id}/cancel", response_model=TripResponse)
def cancel_trip(trip_id: UUID, background_tasks: BackgroundTasks, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    result = TripService(db).cancel_trip(user.id, trip_id)
    background_tasks.add_task(dispatch_pending_notifications)
    return result


@router.get("/agency/trips/{trip_id}/cover", response_model=TripCover | None)
def get_agency_cover(
    trip_id: UUID,
    user: Annotated[User, Depends(require_account_type("agency_owner"))],
    db: Annotated[Session, Depends(get_db)],
):
    return TripService(db).get_cover(user.id, trip_id)
