"""Stateless Pro budget estimates. No trip, billing, or budget records are written."""
from datetime import datetime, timezone

from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.dependencies import require_account_type
from app.core.errors import AppError
from app.db.models import AgencyProfile, User
from app.db.session import get_db
from app.modules.pricing.calculator import EstimateRequest, calculate

router = APIRouter(prefix='/agency/pricing', tags=['agency pricing'])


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
    expiry = agency.plan_expires_at
    if expiry is not None and expiry.tzinfo is None:
        expiry = expiry.replace(tzinfo=timezone.utc)
    if agency.plan_tier != 'pro' or (expiry is not None and expiry <= datetime.now(timezone.utc)):
        raise AppError('PRO_REQUIRED', 'An active Pro plan is required.', status_code=403)
    return agency


@router.get('/access')
def access(agency: AgencyProfile = Depends(active_pro_agency)):
    expiry = agency.plan_expires_at
    if expiry is not None and expiry.tzinfo is None:
        expiry = expiry.replace(tzinfo=timezone.utc)
    return {'expires_at': expiry, 'server_now': datetime.now(timezone.utc)}


@router.post('/estimate')
def estimate(data: EstimateRequest, agency: AgencyProfile = Depends(active_pro_agency)):
    return calculate(data)
