"""Shared access check for agency Pro features."""
from datetime import datetime, timezone

from fastapi import Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.dependencies import require_account_type
from app.core.errors import AppError
from app.db.models import AgencyProfile, User
from app.db.session import get_db


def has_active_pro(agency: AgencyProfile) -> bool:
    expiry = agency.plan_expires_at
    if expiry is not None and expiry.tzinfo is None:
        expiry = expiry.replace(tzinfo=timezone.utc)
    return agency.plan_tier == 'pro' and (expiry is None or expiry > datetime.now(timezone.utc))


def active_pro_agency(
    user: User = Depends(require_account_type('agency_owner')),
    db: Session = Depends(get_db),
) -> AgencyProfile:
    agency = db.scalar(select(AgencyProfile).where(
        AgencyProfile.owner_user_id == user.id,
        AgencyProfile.removed_at.is_(None),
    ))
    if agency is None:
        raise AppError('AGENCY_NOT_FOUND', 'Agency not found.', status_code=404)
    if not has_active_pro(agency):
        raise AppError('PRO_REQUIRED', 'An active Pro plan is required.', status_code=403)
    return agency
