from datetime import UTC, datetime
from uuid import uuid4

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import AgencyProfile, User
from app.db.models_agency_verification import (
    AgencyVerificationDocument,
    AgencyVerificationSubmission,
)
from app.db.models_files import FileAsset
from app.modules.profiles.schemas import AgencyVerificationSubmissionRequest


def _agency(db: Session, user: User, *, lock: bool = False) -> AgencyProfile:
    if user.account_type != "agency_owner":
        raise AppError("FORBIDDEN", "Only agency owners can manage verification.", status_code=403)
    query = select(AgencyProfile).where(AgencyProfile.owner_user_id == user.id)
    if lock:
        query = query.with_for_update()
    agency = db.scalar(query)
    if agency is None:
        raise AppError("PROFILE_NOT_FOUND", "Agency profile was not found.", status_code=404)
    return agency


def verification_status(db: Session, user: User) -> dict[str, object]:
    agency = _agency(db, user)
    latest = db.scalar(
        select(AgencyVerificationSubmission)
        .where(AgencyVerificationSubmission.agency_id == agency.id)
        .order_by(AgencyVerificationSubmission.submitted_at.desc(), AgencyVerificationSubmission.id.desc())
        .limit(1)
    )
    return {
        "status": agency.verification_status,
        "reminders_dismissed": agency.verification_reminders_dismissed,
        "submitted_at": latest.submitted_at.isoformat() if latest else None,
        "review_note": latest.review_note if latest and latest.status == "rejected" else None,
    }


def submit_verification(db: Session, user: User, payload: AgencyVerificationSubmissionRequest) -> dict[str, object]:
    agency = _agency(db, user, lock=True)
    if agency.verification_status == "verified":
        raise AppError("ALREADY_VERIFIED", "This agency is already verified.", status_code=409)
    if agency.verification_status == "under_review":
        raise AppError("VERIFICATION_PENDING", "The submitted documents are already under review.", status_code=409)
    identifiers = [item.file_asset_id for item in payload.documents]
    if len(set(identifiers)) != len(identifiers):
        raise AppError("DUPLICATE_DOCUMENT", "Each verification document must be unique.", status_code=422)
    for item in payload.documents:
        asset = db.get(FileAsset, item.file_asset_id)
        if (
            asset is None
            or asset.uploaded_by_user_id != user.id
            or asset.purpose != "agency_verification"
            or asset.visibility != "private"
            or asset.asset_status != "active"
        ):
            raise AppError("DOCUMENT_INVALID", "Choose a private document uploaded by this agency.", status_code=422)
    now = datetime.now(UTC)
    submission = AgencyVerificationSubmission(
        id=uuid4(), agency_id=agency.id, status="under_review", submitted_at=now,
    )
    db.add(submission)
    db.flush()
    for item in payload.documents:
        db.add(AgencyVerificationDocument(
            id=uuid4(), submission_id=submission.id,
            file_asset_id=item.file_asset_id, kind=item.kind,
        ))
    agency.verification_status = "under_review"
    agency.updated_at = now
    db.commit()
    return verification_status(db, user)


def set_reminder_dismissed(db: Session, user: User, dismissed: bool) -> dict[str, object]:
    agency = _agency(db, user, lock=True)
    agency.verification_reminders_dismissed = dismissed
    db.commit()
    return verification_status(db, user)
