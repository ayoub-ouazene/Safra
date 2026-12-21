from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.db.models import User
from app.db.session import get_db
from app.modules.profiles.schemas import AgencyProfileResponse, AgencyProfileUpdate, IdentityResponse, TravelerProfileResponse, TravelerProfileUpdate
from app.modules.profiles.service import get_agency_profile, get_identity, get_traveler_profile, update_agency_profile, update_traveler_profile

router = APIRouter(tags=["profiles"])


@router.get("/me", response_model=IdentityResponse)
def me_route(user: User = Depends(get_current_user)) -> dict[str, str]:
    return get_identity(user)


@router.get("/me/traveler-profile", response_model=TravelerProfileResponse)
def traveler_profile_route(
    user: User = Depends(get_current_user), db: Session = Depends(get_db)
):
    return get_traveler_profile(db, user)


@router.patch("/me/traveler-profile", response_model=TravelerProfileResponse)
def update_traveler_profile_route(
    payload: TravelerProfileUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return update_traveler_profile(db, user, payload)


@router.patch("/agency/me", response_model=AgencyProfileResponse)
def update_agency_profile_route(
    payload: AgencyProfileUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    agency = update_agency_profile(db, user, payload)
    return {
        "agency_id": str(agency.id), "agency_name": agency.agency_name,
        "contact_email": agency.contact_email, "contact_phone_e164": agency.contact_phone_e164,
        "wilaya_code": agency.wilaya_code, "city": agency.city, "address_text": agency.address_text,
        "description": agency.description, "website_url": agency.website_url,
        "verification_status": agency.verification_status,
        "logo_asset_id": agency.logo_asset_id,
    }


@router.get("/agency/me", response_model=AgencyProfileResponse)
def agency_profile_route(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    agency = get_agency_profile(db, user)
    return {
        "agency_id": str(agency.id),
        "agency_name": agency.agency_name,
        "contact_email": agency.contact_email,
        "contact_phone_e164": agency.contact_phone_e164,
        "wilaya_code": agency.wilaya_code,
        "city": agency.city,
        "address_text": agency.address_text,
        "description": agency.description,
        "website_url": agency.website_url,
        "verification_status": agency.verification_status,
        "logo_asset_id": agency.logo_asset_id,
    }
