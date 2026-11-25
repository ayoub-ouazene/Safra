from datetime import datetime, timezone

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import AgencyProfile, TravelerProfile, User
from app.modules.profiles.schemas import AgencyProfileUpdate, TravelerProfileUpdate


def get_identity(user: User) -> dict[str, str]:
    if user.email is None:
        raise AppError("ACCOUNT_PROFILE_INCOMPLETE", "An email address is required for the account.", status_code=409)
    return {
        "user_id": str(user.id),
        "account_type": user.account_type,
        "account_status": user.account_status,
        "email": user.email,
    }


def get_traveler_profile(db: Session, user: User) -> TravelerProfile:
    if user.account_type != "traveler":
        raise AppError("FORBIDDEN", "This account is not a traveler.", status_code=403)
    profile = db.scalar(select(TravelerProfile).where(TravelerProfile.user_id == user.id))
    if profile is None:
        raise AppError("PROFILE_NOT_FOUND", "Traveler profile was not found.", status_code=404)
    return profile


def update_traveler_profile(db: Session, user: User, changes: TravelerProfileUpdate) -> TravelerProfile:
    profile = get_traveler_profile(db, user)
    data = changes.model_dump(exclude_unset=True)
    if "full_name" in data and data["full_name"] is not None:
        profile.full_name = data["full_name"].strip()
    if "home_wilaya_code" in data:
        profile.home_wilaya_code = data["home_wilaya_code"]
    if "home_city" in data:
        profile.home_city = data["home_city"].strip() if data["home_city"] else None
    db.commit()
    db.refresh(profile)
    return profile


def get_agency_profile(db: Session, user: User) -> AgencyProfile:
    if user.account_type != "agency_owner":
        raise AppError("FORBIDDEN", "This account is not an agency owner.", status_code=403)
    profile = db.scalar(select(AgencyProfile).where(AgencyProfile.owner_user_id == user.id))
    if profile is None:
        raise AppError("PROFILE_NOT_FOUND", "Agency profile was not found.", status_code=404)
    return profile


def update_agency_profile(db: Session, user: User, changes: AgencyProfileUpdate) -> AgencyProfile:
    profile = get_agency_profile(db, user)
    for key, value in changes.model_dump(exclude_unset=True).items():
        if isinstance(value, str):
            value = value.strip()
        setattr(profile, key, value or None if key != "agency_name" and key != "contact_phone_e164" else value)
    profile.updated_at = datetime.now(timezone.utc)
    db.commit()
    db.refresh(profile)
    return profile
