"""Private dashboard API. The key is used only by the dashboard server."""

from datetime import UTC, datetime, timedelta
from hmac import compare_digest
from uuid import UUID, uuid4

from fastapi import APIRouter, Depends, Header
from pydantic import BaseModel, Field
from sqlalchemy import func, select, update
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import AppError
from app.db.models import AgencyProfile, Notification, TravelerProfile, User, UserSession
from app.db.models_notifications import PushDevice
from app.db.models_agency_verification import AgencyVerificationDocument, AgencyVerificationSubmission
from app.db.models_files import FileAsset
from app.db.models_reservations import Reservation
from app.db.models_reservations import ACTIVE_RESERVATION_STATUSES
from app.db.models_trips import Trip
from app.db.session import get_db
from app.modules.files.service import CloudinaryFileService, PRIVATE_URL_TTL_SECONDS
from app.modules.notifications.enqueue import add_notification
from app.modules.reports.admin import router as reports_admin_router
from app.modules.reminders.admin import router as reminders_admin_router

router = APIRouter(prefix="/admin", tags=["admin"])


def _admin_key(x_safra_admin_key: str | None = Header(default=None)) -> None:
    configured = get_settings().admin_dashboard_api_key
    if configured is None or not configured.get_secret_value() or not x_safra_admin_key or not compare_digest(
        configured.get_secret_value(), x_safra_admin_key
    ):
        raise AppError("ADMIN_AUTH_REQUIRED", "Admin access is required.", status_code=401)


router.include_router(reports_admin_router, dependencies=[Depends(_admin_key)])
router.include_router(reminders_admin_router, dependencies=[Depends(_admin_key)])


def _latest_submissions(db: Session) -> dict[UUID, AgencyVerificationSubmission]:
    result = {}
    for submission in db.scalars(select(AgencyVerificationSubmission).order_by(
        AgencyVerificationSubmission.submitted_at.desc(), AgencyVerificationSubmission.id.desc()
    )):
        result.setdefault(submission.agency_id, submission)
    return result


def _disable_user(db: Session, user: User, now: datetime, *, remove: bool) -> None:
    user.account_status = "deactivated" if remove else "suspended"
    user.deleted_at = now if remove else None
    user.password_session_version = uuid4()
    user.updated_at = now
    db.execute(update(UserSession).where(UserSession.user_id == user.id, UserSession.revoked_at.is_(None)).values(revoked_at=now))
    db.execute(update(PushDevice).where(PushDevice.user_id == user.id, PushDevice.revoked_at.is_(None)).values(revoked_at=now))


def _remove_trip(db: Session, trip: Trip, now: datetime) -> None:
    if trip.removed_at is not None:
        return
    ends_at = trip.ends_at
    if ends_at and not ends_at.tzinfo:
        ends_at = ends_at.replace(tzinfo=UTC)
    if trip.status == "published" and ends_at and ends_at > now:
        agency = db.get(AgencyProfile, trip.agency_id)
        for reservation in db.scalars(select(Reservation).where(
            Reservation.trip_id == trip.id,
            Reservation.status.in_(ACTIVE_RESERVATION_STATUSES),
        )):
            add_notification(db, Notification(
                id=uuid4(), recipient_user_id=reservation.booker_user_id,
                notification_type="trip_cancelled", title="Trip unavailable",
                body=f"{agency.agency_name if agency else 'The agency'}'s trip '{trip.title}' is no longer available.",
                data_json={"trip_id": str(trip.id), "reservation_id": str(reservation.id)},
                related_trip_id=trip.id, related_reservation_id=reservation.id, created_at=now,
            ))
    trip.removed_at = now
    if trip.status == "published":
        trip.status = "cancelled"
    trip.updated_at = now


def _agency_row(agency: AgencyProfile, owner: User, submission: AgencyVerificationSubmission | None) -> dict:
    return {
        "id": str(agency.id), "name": agency.agency_name, "email": owner.email,
        "contact_email": agency.contact_email, "phone": agency.contact_phone_e164,
        "city": agency.city, "wilaya": agency.wilaya_code,
        "status": "removed" if agency.removed_at else agency.verification_status, "plan": agency.plan_tier,
        "removed_at": agency.removed_at.isoformat() if agency.removed_at else None,
        "created_at": agency.created_at.isoformat(),
        "submitted_at": submission.submitted_at.isoformat() if submission else None,
    }


@router.get("/overview", dependencies=[Depends(_admin_key)])
def overview(db: Session = Depends(get_db)) -> dict:
    since = datetime.now(UTC) - timedelta(days=30)
    count = lambda model, *filters: db.scalar(select(func.count()).select_from(model).where(*filters)) or 0
    return {
        "travelers": count(User, User.account_type == "traveler", User.deleted_at.is_(None)),
        "agencies": count(AgencyProfile, AgencyProfile.removed_at.is_(None)),
        "pending_agencies": count(AgencyProfile, AgencyProfile.removed_at.is_(None), AgencyProfile.verification_status == "under_review"),
        "verified_agencies": count(AgencyProfile, AgencyProfile.removed_at.is_(None), AgencyProfile.verification_status == "verified"),
        "pro_agencies": count(AgencyProfile, AgencyProfile.removed_at.is_(None), AgencyProfile.plan_tier == "pro"),
        "trips": count(Trip, Trip.removed_at.is_(None)),
        "published_trips": count(Trip, Trip.removed_at.is_(None), Trip.status == "published"),
        "reservations": count(Reservation),
        "new_travelers_30d": count(User, User.account_type == "traveler", User.deleted_at.is_(None), User.created_at >= since),
        "new_agencies_30d": count(AgencyProfile, AgencyProfile.removed_at.is_(None), AgencyProfile.created_at >= since),
        "new_trips_30d": count(Trip, Trip.removed_at.is_(None), Trip.created_at >= since),
        "trip_statuses": {status: total for status, total in db.execute(
            select(Trip.status, func.count()).where(Trip.removed_at.is_(None)).group_by(Trip.status)
        )},
    }


@router.get("/agencies", dependencies=[Depends(_admin_key)])
def agencies(status: str | None = None, q: str = "", db: Session = Depends(get_db)) -> list[dict]:
    query = select(AgencyProfile, User).join(User, User.id == AgencyProfile.owner_user_id)
    if status == "removed":
        query = query.where(AgencyProfile.removed_at.is_not(None))
    elif status and status != "all":
        query = query.where(AgencyProfile.verification_status == status, AgencyProfile.removed_at.is_(None))
    if q.strip():
        query = query.where(AgencyProfile.agency_name.ilike(f"%{q.strip()[:80]}%"))
    latest = _latest_submissions(db)
    return [_agency_row(agency, owner, latest.get(agency.id)) for agency, owner in db.execute(
        query.order_by(AgencyProfile.created_at.desc()).limit(200)
    )]


@router.get("/agencies/{agency_id}", dependencies=[Depends(_admin_key)])
def agency_detail(agency_id: UUID, db: Session = Depends(get_db)) -> dict:
    agency = db.get(AgencyProfile, agency_id)
    if agency is None:
        raise AppError("AGENCY_NOT_FOUND", "Agency was not found.", status_code=404)
    owner = db.get(User, agency.owner_user_id)
    submissions = list(db.scalars(select(AgencyVerificationSubmission).where(
        AgencyVerificationSubmission.agency_id == agency_id
    ).order_by(AgencyVerificationSubmission.submitted_at.desc()).limit(20)))
    documents = list(db.execute(select(AgencyVerificationDocument, FileAsset).join(
        FileAsset, FileAsset.id == AgencyVerificationDocument.file_asset_id
    ).where(AgencyVerificationDocument.submission_id.in_([s.id for s in submissions])))) if submissions else []
    by_submission: dict[UUID, list[dict]] = {}
    for document, asset in documents:
        by_submission.setdefault(document.submission_id, []).append({
            "id": str(document.id), "kind": document.kind, "file_id": str(asset.id),
            "filename": asset.original_filename, "mime_type": asset.mime_type,
            "size_bytes": asset.size_bytes,
        })
    return {
        **_agency_row(agency, owner, submissions[0] if submissions else None),
        "address": agency.address_text, "description": agency.description,
        "website": agency.website_url,
        "owner_name": " ".join(filter(None, [agency.owner_first_name_latin, agency.owner_last_name_latin])),
        "trip_count": db.scalar(select(func.count()).select_from(Trip).where(Trip.agency_id == agency_id)) or 0,
        "submissions": [{
            "id": str(item.id), "status": item.status,
            "submitted_at": item.submitted_at.isoformat(),
            "reviewed_at": item.reviewed_at.isoformat() if item.reviewed_at else None,
            "review_note": item.review_note,
            "documents": by_submission.get(item.id, []),
        } for item in submissions],
    }


class ReviewRequest(BaseModel):
    submission_id: UUID
    decision: str
    note: str = Field(default="", max_length=2000)


@router.post("/agencies/{agency_id}/review", dependencies=[Depends(_admin_key)])
def review_agency(agency_id: UUID, request: ReviewRequest, db: Session = Depends(get_db)) -> dict:
    if request.decision not in {"verify", "reject"}:
        raise AppError("INVALID_DECISION", "Choose verify or reject.", status_code=422)
    if request.decision == "reject" and not request.note.strip():
        raise AppError("REVIEW_NOTE_REQUIRED", "Explain why the documents were rejected.", status_code=422)
    agency = db.scalar(select(AgencyProfile).where(AgencyProfile.id == agency_id).with_for_update())
    if agency is None:
        raise AppError("AGENCY_NOT_FOUND", "Agency was not found.", status_code=404)
    if agency.removed_at is not None:
        raise AppError("AGENCY_REMOVED", "This agency has been removed.", status_code=409)
    latest = db.scalar(select(AgencyVerificationSubmission).where(
        AgencyVerificationSubmission.agency_id == agency_id
    ).order_by(AgencyVerificationSubmission.submitted_at.desc()).limit(1).with_for_update())
    if agency.verification_status != "under_review" or latest is None or latest.status != "under_review":
        raise AppError("REVIEW_NOT_PENDING", "This agency has no pending review.", status_code=409)
    now = datetime.now(UTC)
    if latest.id != request.submission_id:
        raise AppError("SUBMISSION_CHANGED", "Reload and inspect the latest submission.", status_code=409)
    latest.status = "verified" if request.decision == "verify" else "rejected"
    latest.reviewed_at = now
    latest.review_note = request.note.strip() or None
    agency.verification_status = latest.status
    agency.verified_at = now if request.decision == "verify" else None
    agency.updated_at = now
    db.commit()
    return {"status": agency.verification_status, "reviewed_at": now.isoformat()}


class AccountAction(BaseModel):
    action: str


@router.post("/accounts/{user_id}/moderate", dependencies=[Depends(_admin_key)])
def moderate_account(user_id: UUID, request: AccountAction, db: Session = Depends(get_db)) -> dict:
    if request.action not in {"suspend", "activate", "remove"}:
        raise AppError("INVALID_ACTION", "Choose suspend, activate, or remove.", status_code=422)
    user = db.scalar(select(User).where(User.id == user_id).with_for_update())
    if user is None:
        raise AppError("ACCOUNT_NOT_FOUND", "Account was not found.", status_code=404)
    if user.deleted_at is not None:
        raise AppError("ACCOUNT_REMOVED", "This account has already been removed.", status_code=409)
    now = datetime.now(UTC)
    if request.action == "activate":
        if user.account_status != "suspended":
            raise AppError("ACCOUNT_STATE_CONFLICT", "Only suspended accounts can be activated.", status_code=409)
        user.account_status = "active"
        user.updated_at = now
    else:
        if request.action == "suspend" and user.account_status != "active":
            raise AppError("ACCOUNT_STATE_CONFLICT", "Only active accounts can be suspended.", status_code=409)
        if request.action == "remove" and user.account_type == "agency_owner":
            agency = db.scalar(select(AgencyProfile).where(AgencyProfile.owner_user_id == user.id).with_for_update())
            if agency is not None and agency.removed_at is None:
                _remove_agency(db, agency, now)
        if user.deleted_at is None:
            _disable_user(db, user, now, remove=request.action == "remove")
    db.commit()
    return {"status": "removed" if user.deleted_at else user.account_status}


def _remove_agency(db: Session, agency: AgencyProfile, now: datetime) -> None:
    for trip in list(db.scalars(select(Trip).where(Trip.agency_id == agency.id, Trip.removed_at.is_(None)).with_for_update())):
        _remove_trip(db, trip, now)
    agency.removed_at = now
    agency.updated_at = now
    owner = db.get(User, agency.owner_user_id)
    if owner is not None and owner.deleted_at is None:
        _disable_user(db, owner, now, remove=True)


@router.post("/agencies/{agency_id}/remove", dependencies=[Depends(_admin_key)])
def remove_agency(agency_id: UUID, db: Session = Depends(get_db)) -> dict:
    agency = db.scalar(select(AgencyProfile).where(AgencyProfile.id == agency_id).with_for_update())
    if agency is None:
        raise AppError("AGENCY_NOT_FOUND", "Agency was not found.", status_code=404)
    if agency.removed_at is not None:
        raise AppError("AGENCY_REMOVED", "This agency has already been removed.", status_code=409)
    now = datetime.now(UTC)
    _remove_agency(db, agency, now)
    db.commit()
    return {"status": "removed", "removed_at": now.isoformat()}


@router.post("/trips/{trip_id}/remove", dependencies=[Depends(_admin_key)])
def remove_trip(trip_id: UUID, db: Session = Depends(get_db)) -> dict:
    trip = db.scalar(select(Trip).where(Trip.id == trip_id).with_for_update())
    if trip is None:
        raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
    if trip.removed_at is not None:
        raise AppError("TRIP_REMOVED", "This trip has already been removed.", status_code=409)
    now = datetime.now(UTC)
    _remove_trip(db, trip, now)
    db.commit()
    return {"status": "removed", "removed_at": now.isoformat()}


@router.get("/documents/{file_id}/access", dependencies=[Depends(_admin_key)])
def document_access(file_id: UUID, db: Session = Depends(get_db)) -> dict:
    row = db.execute(select(FileAsset).join(
        AgencyVerificationDocument, AgencyVerificationDocument.file_asset_id == FileAsset.id
    ).join(AgencyVerificationSubmission, AgencyVerificationSubmission.id == AgencyVerificationDocument.submission_id)
        .where(FileAsset.id == file_id, FileAsset.purpose == "agency_verification", FileAsset.asset_status == "active")
        .limit(1)).scalar_one_or_none()
    if row is None:
        raise AppError("DOCUMENT_NOT_FOUND", "Verification document was not found.", status_code=404)
    service = CloudinaryFileService(db)
    from time import time
    url = service._document_url(row.object_key, row.mime_type, int(time()) + PRIVATE_URL_TTL_SECONDS)
    return {"url": url}


@router.get("/accounts", dependencies=[Depends(_admin_key)])
def accounts(kind: str = "all", q: str = "", db: Session = Depends(get_db)) -> list[dict]:
    query = select(User)
    if kind in {"traveler", "agency_owner"}:
        query = query.where(User.account_type == kind)
    if q.strip():
        query = query.where(User.email.ilike(f"%{q.strip()[:80]}%"))
    users = list(db.scalars(query.order_by(User.created_at.desc()).limit(200)))
    names = dict(db.execute(select(TravelerProfile.user_id, TravelerProfile.full_name).where(
        TravelerProfile.user_id.in_([user.id for user in users])
    )).all()) if users else {}
    return [{"id": str(user.id), "email": user.email, "name": names.get(user.id),
             "type": user.account_type, "status": "removed" if user.deleted_at else user.account_status,
             "removed_at": user.deleted_at.isoformat() if user.deleted_at else None,
             "created_at": user.created_at.isoformat(),
             "last_login_at": user.last_login_at.isoformat() if user.last_login_at else None} for user in users]


@router.get("/trips", dependencies=[Depends(_admin_key)])
def trips(status: str = "all", q: str = "", db: Session = Depends(get_db)) -> list[dict]:
    query = select(Trip, AgencyProfile, User).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).join(
        User, User.id == AgencyProfile.owner_user_id
    )
    if status == "removed":
        query = query.where(Trip.removed_at.is_not(None))
    elif status != "all":
        query = query.where(Trip.status == status, Trip.removed_at.is_(None))
    if q.strip():
        query = query.where(Trip.title.ilike(f"%{q.strip()[:80]}%"))
    now = datetime.now(UTC)
    return [{"id": str(trip.id), "title": trip.title, "agency": agency.agency_name,
             "status": "removed" if trip.removed_at else trip.status,
             "removed_at": trip.removed_at.isoformat() if trip.removed_at else None,
             "publicly_available": (
                 trip.status == "published" and trip.removed_at is None and agency.removed_at is None
                 and owner.deleted_at is None and owner.account_status == "active"
                 and (trip.starts_at if trip.starts_at.tzinfo else trip.starts_at.replace(tzinfo=UTC)) > now
             ),
             "capacity": trip.capacity,
             "price": str(trip.price_per_person_dzd),
             "starts_at": trip.starts_at.isoformat() if trip.starts_at else None,
             "ends_at": trip.ends_at.isoformat() if trip.ends_at else None,
             "created_at": trip.created_at.isoformat()} for trip, agency, owner in db.execute(
        query.order_by(Trip.created_at.desc()).limit(200)
    )]
