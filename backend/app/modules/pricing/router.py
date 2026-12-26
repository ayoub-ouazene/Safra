"""Stateless Pro budget estimates. No trip, billing, or budget records are written."""
from datetime import datetime, timezone

from fastapi import APIRouter, Depends
from app.db.models import AgencyProfile
from app.modules.billing.access import active_pro_agency
from app.modules.pricing.calculator import EstimateRequest, calculate

router = APIRouter(prefix='/agency/pricing', tags=['agency pricing'])


@router.get('/access')
def access(agency: AgencyProfile = Depends(active_pro_agency)):
    expiry = agency.plan_expires_at
    if expiry is not None and expiry.tzinfo is None:
        expiry = expiry.replace(tzinfo=timezone.utc)
    return {'expires_at': expiry, 'server_now': datetime.now(timezone.utc)}


@router.post('/estimate')
def estimate(data: EstimateRequest, agency: AgencyProfile = Depends(active_pro_agency)):
    return calculate(data)
