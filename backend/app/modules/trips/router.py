from datetime import datetime
from decimal import Decimal
from typing import Annotated
from uuid import UUID

from app.core.dependencies import require_account_type
from app.db.models import User
from app.db.session import get_db
from app.modules.notifications.push_delivery import dispatch_pending_notifications
from app.modules.trips.published_updates import PublishedTripUpdates
from app.modules.trips.schemas import (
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
from fastapi import APIRouter, BackgroundTasks, Depends, Query
from sqlalchemy.orm import Session

router = APIRouter(tags=["trips"])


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
    return TripService(db).list_public_trips(filters)


@router.get("/trips/{trip_id}")
def get_public_trip(trip_id: UUID, db: Session = Depends(get_db)):
    return TripService(db).public_trip_detail(trip_id)


@router.get("/agency/trips", response_model=list[TripResponse])
def list_agency_trips(user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return TripService(db).list_agency_trips(user.id)


@router.post("/agency/trips", response_model=TripResponse, status_code=201)
def create_trip(payload: TripCreate, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return TripService(db).create_draft(user.id, payload)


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
