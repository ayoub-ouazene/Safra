from datetime import UTC, datetime

from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import AgencyProfile, TravelerProfile, User
from app.db.models_files import FileAsset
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


def _validate_profile_asset(db: Session, user: User, asset_id, purpose: str) -> None:
    asset = db.get(FileAsset, asset_id)
    if (asset is None or asset.uploaded_by_user_id != user.id or
            asset.purpose != purpose or asset.asset_status != "active" or
            not asset.mime_type.startswith("image/")):
        raise AppError("PROFILE_IMAGE_INVALID", "Choose an image uploaded by this account.", status_code=422)


def update_traveler_profile(db: Session, user: User, changes: TravelerProfileUpdate) -> TravelerProfile:
    profile = get_traveler_profile(db, user)
    data = changes.model_dump(exclude_unset=True)
    if "full_name" in data and data["full_name"] is not None:
        updated_name = data["full_name"].strip()
        if updated_name != profile.full_name:
            # A later manual edit supersedes the names read from the ID.
            profile.first_name_latin = None
            profile.last_name_latin = None
            profile.first_name_arabic = None
            profile.last_name_arabic = None
        profile.full_name = updated_name
    if "home_wilaya_code" in data:
        profile.home_wilaya_code = data["home_wilaya_code"]
    if "home_city" in data:
        profile.home_city = data["home_city"].strip() if data["home_city"] else None
    if "date_of_birth" in data:
        profile.date_of_birth = changes.date_of_birth
    if "avatar_asset_id" in data:
        if changes.avatar_asset_id is not None:
            _validate_profile_asset(db, user, changes.avatar_asset_id, "traveler_avatar")
        profile.avatar_asset_id = changes.avatar_asset_id
    if "phone_e164" in data and changes.phone_e164 != user.phone_e164:
        if (
            db.scalar(
                select(User.id).where(
                    User.phone_e164 == changes.phone_e164, User.id != user.id
                )
            )
            is not None
        ):
            raise AppError(
                "PHONE_IN_USE", "This phone number is already in use.", status_code=409
            )
        user.phone_e164 = changes.phone_e164
        user.phone_verified_at = None
    profile.updated_at = datetime.now(UTC)
    try:
        db.commit()
    except IntegrityError:
        db.rollback()
        if (
            changes.phone_e164
            and db.scalar(
                select(User.id).where(
                    User.phone_e164 == changes.phone_e164, User.id != user.id
                )
            )
            is not None
        ):
            raise AppError(
                "PHONE_IN_USE", "This phone number is already in use.", status_code=409
            )
        raise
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
        if key == "logo_asset_id" and value is not None:
            _validate_profile_asset(db, user, value, "agency_logo")
        if isinstance(value, str):
            value = value.strip()
        setattr(profile, key, value or None if key != "agency_name" and key != "contact_phone_e164" else value)
    profile.updated_at = datetime.now(UTC)
    db.commit()
    db.refresh(profile)
    return profile
