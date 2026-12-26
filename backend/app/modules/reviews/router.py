from datetime import datetime, timezone
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from pydantic import BaseModel, ConfigDict, Field
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.dependencies import require_account_type
from app.core.errors import AppError
from app.db.models import AgencyProfile, User
from app.db.models_reservations import AgencyReview, Reservation
from app.db.models_trips import Trip
from app.db.session import get_db

router = APIRouter(tags=["agency reviews"])


class ReviewInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)
    rating: int = Field(strict=True, ge=1, le=5)
    comment: str | None = Field(default=None, max_length=1500)


class ReviewView(BaseModel):
    model_config = ConfigDict(from_attributes=True)
    rating: int
    comment: str | None


class AgencyReviews(BaseModel):
    average: float | None
    total: int
    items: list[ReviewView]


def eligible_reservation(db: Session, user: User, reservation_id: UUID, *, lock: bool = False):
    query = (select(Reservation).join(Trip, Reservation.trip_id == Trip.id)
             .join(AgencyProfile, Trip.agency_id == AgencyProfile.id)
             .join(User, User.id == AgencyProfile.owner_user_id)
             .where(Reservation.id == reservation_id, Reservation.booker_user_id == user.id,
                    Reservation.status == "confirmed", Trip.ends_at <= datetime.now(timezone.utc),
                    Trip.status.in_(("published", "completed", "archived")), Trip.removed_at.is_(None),
                    AgencyProfile.removed_at.is_(None), User.deleted_at.is_(None), User.account_status == "active"))
    if db.scalar(query.with_for_update(of=[Reservation, Trip]) if lock else query) is None:
        raise AppError("REVIEW_NOT_ELIGIBLE", "An eligible completed reservation is required.", status_code=404)


@router.get("/me/reservations/{reservation_id}/agency-review", response_model=ReviewView | None)
def own_review(reservation_id: UUID, user: User = Depends(require_account_type("traveler")), db: Session = Depends(get_db)):
    eligible_reservation(db, user, reservation_id)
    return db.get(AgencyReview, reservation_id)


@router.put("/me/reservations/{reservation_id}/agency-review", response_model=ReviewView)
def save_review(reservation_id: UUID, payload: ReviewInput, user: User = Depends(require_account_type("traveler")),
                db: Session = Depends(get_db)):
    eligible_reservation(db, user, reservation_id, lock=True)
    review = db.get(AgencyReview, reservation_id)
    if review is None:
        review = AgencyReview(reservation_id=reservation_id)
        db.add(review)
    review.rating = payload.rating
    review.comment = payload.comment or None
    db.commit()
    return review


@router.get("/agencies/{agency_id}/reviews", response_model=AgencyReviews)
def public_reviews(agency_id: UUID, limit: int = Query(10, ge=1, le=50), offset: int = Query(0, ge=0),
                   db: Session = Depends(get_db)):
    visible = db.scalar(select(AgencyProfile.id).join(User, User.id == AgencyProfile.owner_user_id).where(
        AgencyProfile.id == agency_id, AgencyProfile.removed_at.is_(None),
        User.deleted_at.is_(None), User.account_status == "active"))
    if visible is None:
        raise AppError("AGENCY_NOT_FOUND", "Agency profile was not found.", status_code=404)
    reviews = (select(AgencyReview).join(Reservation, Reservation.id == AgencyReview.reservation_id)
               .join(Trip, Trip.id == Reservation.trip_id).where(Trip.agency_id == agency_id))
    total, average = db.execute(reviews.with_only_columns(func.count(), func.avg(AgencyReview.rating))).one()
    items = db.scalars(reviews.order_by(AgencyReview.created_at.desc(), AgencyReview.reservation_id)
                       .limit(limit).offset(offset)).all()
    return AgencyReviews(total=total, average=average, items=items)
