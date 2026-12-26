from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.db.models import User
from app.db.session import get_db
from app.modules.profiles.schemas import AgencyProfileResponse, AgencyProfileUpdate, AgencyVerificationReminderUpdate, AgencyVerificationStatusResponse, AgencyVerificationSubmissionRequest, IdentityResponse, PublicAgencyProfileResponse, TravelerProfileResponse, TravelerProfileUpdate
from app.modules.profiles.public_agency import public_agency_profile
from app.modules.profiles.service import get_agency_profile, get_identity, get_traveler_profile, update_agency_profile, update_traveler_profile
from app.modules.profiles.verification_service import verification_status, submit_verification, set_reminder_dismissed

router = APIRouter(tags=["profiles"])


@router.get("/agencies/{agency_id}/profile", response_model=PublicAgencyProfileResponse)
def public_agency_profile_route(
    agency_id: UUID,
    limit: int = Query(default=20, ge=1, le=50),
    offset: int = Query(default=0, ge=0),
    current_limit: int = Query(default=20, ge=1, le=50),
    current_offset: int = Query(default=0, ge=0),
    source_trip_id: UUID | None = None,
    db: Session = Depends(get_db),
):
    return public_agency_profile(
        db, agency_id, limit, offset, current_limit, current_offset, source_trip_id,
    )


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
        "plan_tier": agency.plan_tier, "plan_expires_at": agency.plan_expires_at,
        "owner_first_name_latin": agency.owner_first_name_latin,
        "owner_last_name_latin": agency.owner_last_name_latin,
        "owner_first_name_arabic": agency.owner_first_name_arabic,
        "owner_last_name_arabic": agency.owner_last_name_arabic,
        "owner_date_of_birth": agency.owner_date_of_birth,
        "contact_email": agency.contact_email, "contact_phone_e164": agency.contact_phone_e164,
        "wilaya_code": agency.wilaya_code, "city": agency.city, "address_text": agency.address_text,
        "description": agency.description, "website_url": agency.website_url,
        "facebook_url": agency.facebook_url, "instagram_url": agency.instagram_url,
        "verification_status": agency.verification_status,
        "review_note": verification_status(db, user)["review_note"] if agency.verification_status == "rejected" else None,
        "verification_reminders_dismissed": agency.verification_reminders_dismissed,
        "logo_asset_id": agency.logo_asset_id,
    }


@router.get("/agency/me", response_model=AgencyProfileResponse)
def agency_profile_route(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    agency = get_agency_profile(db, user)
    return {
        "agency_id": str(agency.id),
        "agency_name": agency.agency_name,
        "plan_tier": agency.plan_tier,
        "plan_expires_at": agency.plan_expires_at,
        "owner_first_name_latin": agency.owner_first_name_latin,
        "owner_last_name_latin": agency.owner_last_name_latin,
        "owner_first_name_arabic": agency.owner_first_name_arabic,
        "owner_last_name_arabic": agency.owner_last_name_arabic,
        "owner_date_of_birth": agency.owner_date_of_birth,
        "contact_email": agency.contact_email,
        "contact_phone_e164": agency.contact_phone_e164,
        "wilaya_code": agency.wilaya_code,
        "city": agency.city,
        "address_text": agency.address_text,
        "description": agency.description,
        "website_url": agency.website_url,
        "facebook_url": agency.facebook_url,
        "instagram_url": agency.instagram_url,
        "verification_status": agency.verification_status,
        "review_note": verification_status(db, user)["review_note"] if agency.verification_status == "rejected" else None,
        "verification_reminders_dismissed": agency.verification_reminders_dismissed,
        "logo_asset_id": agency.logo_asset_id,
    }


@router.get("/agency/me/verification", response_model=AgencyVerificationStatusResponse)
def agency_verification_route(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return verification_status(db, user)


@router.post("/agency/me/verification", response_model=AgencyVerificationStatusResponse)
def submit_agency_verification_route(
    payload: AgencyVerificationSubmissionRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return submit_verification(db, user, payload)


@router.patch("/agency/me/verification/reminder", response_model=AgencyVerificationStatusResponse)
def agency_verification_reminder_route(
    payload: AgencyVerificationReminderUpdate,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return set_reminder_dismissed(db, user, payload.dismissed)
