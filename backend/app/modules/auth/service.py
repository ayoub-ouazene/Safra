from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

from app.core.config import get_settings
from app.core.errors import AppError
from app.core.security import (
    create_access_token,
    hash_refresh_token,
    new_refresh_token,
    verify_password,
)
from app.db.models import AgencyProfile, TravelerProfile, User, UserSession
from app.modules.auth.schemas import (
    AgencyRegistrationDetails,
    TravelerRegistrationDetails,
)
from app.modules.email.service import normalize_email_address
from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session


def _issue_session(db: Session, user: User) -> dict[str, object]:
    settings = get_settings()
    refresh_token = new_refresh_token()
    now = datetime.now(UTC)
    session = UserSession(
        user_id=user.id,
        refresh_token_hash=hash_refresh_token(refresh_token),
        expires_at=now + timedelta(days=settings.refresh_token_expire_days),
        created_at=now,
    )
    db.add(session)
    access_token = create_access_token(user.id)
    return {
        "access_token": access_token,
        "refresh_token": refresh_token,
        "token_type": "bearer",
        "expires_in": settings.access_token_expire_minutes * 60,
        "account_type": user.account_type,
    }


def _account_conflict() -> AppError:
    return AppError(
        "ACCOUNT_ALREADY_EXISTS",
        "An account already uses these contact details.",
        status_code=409,
    )


def check_registration_conflict(
    db: Session, email: str, traveler_phone: str | None
) -> None:
    conflict = func.lower(User.email) == email
    if traveler_phone is not None:
        conflict |= User.phone_e164 == traveler_phone
    if db.scalar(select(User.id).where(conflict).limit(1)) is not None:
        raise _account_conflict()


def _identity_constraint(error: IntegrityError) -> bool:
    diagnostic = getattr(error.orig, "diag", None)
    if getattr(diagnostic, "constraint_name", None) in {
        "uq_users_email_lower",
        "uq_users_phone",
    }:
        return True
    # SQLite reports a column or expression index name for unique constraint failures.
    return str(error.orig) in {
        "UNIQUE constraint failed: users.email",
        "UNIQUE constraint failed: users.phone_e164",
        "UNIQUE constraint failed: index 'uq_users_email_lower'",
    }


def create_verified_email_account(
    db: Session,
    *,
    email: str,
    password_hash: str,
    details: TravelerRegistrationDetails | AgencyRegistrationDetails,
    verified_at: datetime,
) -> dict[str, object]:
    """Create the account and initial session inside the caller's OTP transaction."""
    traveler = isinstance(details, TravelerRegistrationDetails)
    phone = (
        details.phone_e164 if isinstance(details, TravelerRegistrationDetails) else None
    )
    check_registration_conflict(db, email, phone)
    user = User(
        id=uuid4(),
        account_type="traveler" if traveler else "agency_owner",
        email=email,
        email_verified_at=verified_at,
        phone_e164=phone,
        password_hash=password_hash,
        account_status="active",
        created_at=verified_at,
        updated_at=verified_at,
    )
    db.add(user)
    try:
        db.flush()
    except IntegrityError as error:
        if not _identity_constraint(error):
            raise
        raise _account_conflict() from None
    if isinstance(details, TravelerRegistrationDetails):
        db.add(
            TravelerProfile(
                user_id=user.id,
                full_name=details.full_name,
                date_of_birth=details.date_of_birth,
                home_wilaya_code=details.home_wilaya_code,
                created_at=verified_at,
                updated_at=verified_at,
            )
        )
    else:
        db.add(
            AgencyProfile(
                id=uuid4(),
                owner_user_id=user.id,
                agency_name=details.agency_name,
                contact_phone_e164=details.contact_phone_e164,
                contact_email=email,
                wilaya_code=details.wilaya_code,
                city=details.city,
                address_text=details.address_text,
                description=details.description,
                website_url=details.website_url,
                verification_status="unverified",
                created_at=verified_at,
                updated_at=verified_at,
            )
        )
    return _issue_session(db, user)


def login(db: Session, email: str, password: str) -> dict[str, object]:
    normalized = email.strip().lower()
    active_records = select(User).where(User.deleted_at.is_(None))
    user = db.scalar(active_records.where(User.email == normalized))
    if user is None:
        canonical = normalize_email_address(normalized)
        if canonical is not None and canonical != normalized:
            user = db.scalar(active_records.where(User.email == canonical))
    if (
        user is None
        or not user.password_hash
        or not verify_password(password, user.password_hash)
    ):
        raise AppError(
            "INVALID_CREDENTIALS", "Email or password is incorrect.", status_code=401
        )
    if user.account_status != "active":
        raise AppError(
            "ACCOUNT_SUSPENDED", "This account is not active.", status_code=403
        )
    user.last_login_at = datetime.now(UTC)
    user.updated_at = datetime.now(UTC)
    try:
        response = _issue_session(db, user)
        db.commit()
    except Exception:
        db.rollback()
        raise
    return response


def rotate_refresh_token(db: Session, raw_token: str) -> dict[str, object]:
    now = datetime.now(UTC)
    session = db.scalar(
        select(UserSession)
        .where(
            UserSession.refresh_token_hash == hash_refresh_token(raw_token),
            UserSession.revoked_at.is_(None),
            UserSession.expires_at > now,
        )
        .with_for_update()
    )
    if session is None:
        raise AppError(
            "INVALID_REFRESH_TOKEN",
            "Refresh token is invalid or expired.",
            status_code=401,
        )
    user = db.scalar(select(User).where(User.id == session.user_id))
    if user is None or user.account_status != "active" or user.deleted_at is not None:
        session.revoked_at = now
        db.commit()
        raise AppError(
            "ACCOUNT_SUSPENDED", "This account is not active.", status_code=403
        )
    session.revoked_at = now
    session.last_used_at = now
    try:
        response = _issue_session(db, user)
        db.commit()
    except Exception:
        db.rollback()
        raise
    return response


def revoke_refresh_token(db: Session, raw_token: str) -> None:
    now = datetime.now(UTC)
    session = db.scalar(
        select(UserSession)
        .where(
            UserSession.refresh_token_hash == hash_refresh_token(raw_token),
            UserSession.revoked_at.is_(None),
        )
        .with_for_update()
    )
    if session is not None:
        session.revoked_at = now
        session.last_used_at = now
        db.commit()


def user_id_from_token_subject(subject: object) -> UUID:
    try:
        return UUID(str(subject))
    except (ValueError, TypeError, AttributeError) as exc:
        raise AppError(
            "INVALID_ACCESS_TOKEN", "Access token is invalid.", status_code=401
        ) from exc
