from datetime import datetime
from decimal import Decimal
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.core.dependencies import require_account_type
from app.db.models import User
from app.db.session import get_db
from app.modules.trips.schemas import TripCreate, TripResponse, TripSearchFilters, TripUpdate
from app.modules.trips.service import TripService

router = APIRouter(tags=["trips"])


@router.get("/trips")
def list_public_trips(
    departure_wilaya_code: str | None = None,
    destination_wilaya_code: str | None = None,
    category_code: str | None = None,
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
        departure_wilaya_code=departure_wilaya_code, destination_wilaya_code=destination_wilaya_code,
        category_code=category_code, starts_after=starts_after, starts_before=starts_before,
        duration_days=duration_days, min_price_dzd=min_price_dzd, max_price_dzd=max_price_dzd,
        available_only=available_only, limit=limit, offset=offset,
    )
    results = TripService(db).list_public_trips(filters)
    return [{"trip": row["trip"], "agency_name": row["agency_name"],
             "agency_verification_status": row["agency_verification_status"],
             "confirmed_seats": row["confirmed_seats"], "available_seats": row["available_seats"]}
            for row in results]


@router.get("/trips/{trip_id}")
def get_public_trip(trip_id: UUID, db: Session = Depends(get_db)):
    result = TripService(db).public_trip_detail(trip_id)
    return {"trip": result["trip"], "agency": {"name": result["agency_name"], "verification_status": result["agency_verification_status"]}}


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


@router.post("/agency/trips/{trip_id}/cancel", response_model=TripResponse)
def cancel_trip(trip_id: UUID, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return TripService(db).cancel_trip(user.id, trip_id)
