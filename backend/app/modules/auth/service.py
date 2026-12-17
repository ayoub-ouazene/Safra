from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

from sqlalchemy import func, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import AppError
from app.core.security import (
    create_access_token,
    hash_password,
    hash_refresh_token,
    new_refresh_token,
    verify_password,
)
from app.db.models import AgencyProfile, AuthIdentity, TravelerProfile, User, UserSession
from app.modules.auth.schemas import AgencyRegistration, GoogleAgencyRegistration, GoogleTravelerRegistration, TravelerRegistration
from app.modules.auth.google_identity import GoogleIdentity, verify_google_token


def _google_identity(db: Session, uid: str) -> AuthIdentity | None:
    return db.scalar(select(AuthIdentity).where(AuthIdentity.provider == "firebase_google", AuthIdentity.subject == uid))


def _user_with_email(db: Session, email: str) -> User | None:
    return db.scalar(select(User).where(func.lower(User.email) == email, User.deleted_at.is_(None)))


def _raise_google_email_conflict(user: User) -> None:
    if user.account_status != "active":
        raise AppError("ACCOUNT_SUSPENDED", "This account is not active.", status_code=403)
    if any(link.provider == "firebase_google" for link in user.auth_identities):
        raise AppError("GOOGLE_LINK_CONFLICT", "This Google account is linked to another Safra account.", status_code=409)
    if user.password_hash is None:
        raise AppError(
            "GOOGLE_LINK_UNAVAILABLE",
            "This email already belongs to a Safra account without a password. Contact support to recover it.",
            status_code=409,
        )
    raise AppError("GOOGLE_LINK_REQUIRED", "Sign in with your Safra password to link Google.", status_code=409)


def google_login(db: Session, id_token: str) -> dict[str, object]:
    identity = verify_google_token(id_token)
    link = _google_identity(db, identity.uid)
    if link is None:
        existing_user = _user_with_email(db, identity.email)
        if existing_user is not None:
            _raise_google_email_conflict(existing_user)
        raise AppError("GOOGLE_REGISTRATION_REQUIRED", "Complete your Safra profile to continue.", status_code=409)
    user = db.get(User, link.user_id)
    if user is None or user.deleted_at is not None or (user.email or "").lower() != identity.email:
        raise AppError("INVALID_GOOGLE_TOKEN", "Google account does not match this Safra account.", status_code=401)
    if user.account_status != "active":
        raise AppError("ACCOUNT_SUSPENDED", "This account is not active.", status_code=403)
    user.last_login_at = datetime.now(UTC)
    user.updated_at = user.last_login_at
    try:
        response = _issue_session(db, user)
        db.commit()
    except Exception:
        db.rollback()
        raise
    return response


def _new_google_user(db: Session, identity: GoogleIdentity, account_type: str) -> User:
    if _google_identity(db, identity.uid) is not None:
        raise AppError("ACCOUNT_ALREADY_EXISTS", "This Google account is already registered.", status_code=409)
    existing_user = _user_with_email(db, identity.email)
    if existing_user is not None:
        _raise_google_email_conflict(existing_user)
    now = datetime.now(UTC)
    user = User(id=uuid4(), account_type=account_type, email=identity.email, password_hash=None,
                account_status="active", created_at=now, updated_at=now)
    db.add(user)
    db.flush()
    db.add(AuthIdentity(user_id=user.id, provider="firebase_google", subject=identity.uid, created_at=now))
    return user


def google_register_traveler(db: Session, payload: GoogleTravelerRegistration) -> dict[str, object]:
    identity = verify_google_token(payload.id_token)
    if db.scalar(select(User.id).where(User.phone_e164 == payload.phone_e164)) is not None:
        raise AppError("ACCOUNT_ALREADY_EXISTS", "An account already uses these contact details.", status_code=409)
    try:
        user = _new_google_user(db, identity, "traveler")
        now = datetime.now(UTC)
        user.phone_e164 = payload.phone_e164
        db.add(TravelerProfile(user_id=user.id, full_name=payload.full_name,
                               home_wilaya_code=payload.home_wilaya_code, date_of_birth=payload.date_of_birth,
                               created_at=now, updated_at=now))
        response = _issue_session(db, user)
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise AppError("ACCOUNT_ALREADY_EXISTS", "An account already uses these contact details.", status_code=409) from exc
    except Exception:
        db.rollback()
        raise
    return response


def google_register_agency(db: Session, payload: GoogleAgencyRegistration) -> dict[str, object]:
    identity = verify_google_token(payload.id_token)
    try:
        user = _new_google_user(db, identity, "agency_owner")
        now = datetime.now(UTC)
        db.add(AgencyProfile(id=uuid4(), owner_user_id=user.id, agency_name=payload.agency_name.strip(),
                             contact_phone_e164=payload.contact_phone_e164, contact_email=identity.email,
                             wilaya_code=payload.wilaya_code, city=payload.city, address_text=payload.address_text,
                             description=payload.description, website_url=payload.website_url,
                             verification_status="unverified", created_at=now, updated_at=now))
        response = _issue_session(db, user)
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise AppError("ACCOUNT_ALREADY_EXISTS", "This Google account is already registered.", status_code=409) from exc
    except Exception:
        db.rollback()
        raise
    return response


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


def register_traveler(db: Session, payload: TravelerRegistration) -> dict[str, object]:
    if db.scalar(select(User.id).where(User.email == payload.email)) is not None:
        raise AppError("ACCOUNT_ALREADY_EXISTS", "An account already exists for this email.", status_code=409)
    if (
        db.scalar(select(User.id).where(User.phone_e164 == payload.phone_e164))
        is not None
    ):
        raise AppError(
            "ACCOUNT_ALREADY_EXISTS",
            "An account already uses these contact details.",
            status_code=409,
        )
    now = datetime.now(UTC)
    user = User(
        id=uuid4(),
        account_type="traveler",
        email=payload.email,
        phone_e164=payload.phone_e164,
        password_hash=hash_password(payload.password),
        account_status="active",
        created_at=now,
        updated_at=now,
    )
    db.add(user)
    try:
        db.flush()
        db.add(
            TravelerProfile(
                user_id=user.id,
                full_name=payload.full_name,
                home_wilaya_code=payload.home_wilaya_code,
                date_of_birth=payload.date_of_birth,
                created_at=now,
                updated_at=now,
            )
        )
        response = _issue_session(db, user)
        db.commit()
    except IntegrityError:
        db.rollback()
        if (
            db.scalar(
                select(User.id)
                .where(
                    (User.phone_e164 == payload.phone_e164)
                    | (User.email == payload.email)
                )
                .limit(1)
            )
            is not None
        ):
            raise AppError(
                "ACCOUNT_ALREADY_EXISTS",
                "An account already uses these contact details.",
                status_code=409,
            )
        raise
    except Exception:
        db.rollback()
        raise
    return response


def register_agency(db: Session, payload: AgencyRegistration) -> dict[str, object]:
    if db.scalar(select(User.id).where(User.email == payload.email)) is not None:
        raise AppError("ACCOUNT_ALREADY_EXISTS", "An account already exists for this email.", status_code=409)
    now = datetime.now(UTC)
    user = User(
        id=uuid4(), account_type="agency_owner", email=payload.email, password_hash=hash_password(payload.password),
        account_status="active", created_at=now, updated_at=now,
    )
    db.add(user)
    try:
        db.flush()
        db.add(AgencyProfile(
            id=uuid4(), owner_user_id=user.id, agency_name=payload.agency_name.strip(),
            contact_phone_e164=payload.contact_phone_e164, contact_email=payload.email,
            wilaya_code=payload.wilaya_code, city=payload.city, address_text=payload.address_text,
            description=payload.description, website_url=payload.website_url, verification_status="unverified",
            created_at=now, updated_at=now,
        ))
        response = _issue_session(db, user)
        db.commit()
    except Exception:
        db.rollback()
        raise
    return response


def login(db: Session, email: str, password: str, google_id_token: str | None = None) -> dict[str, object]:
    user = db.scalar(select(User).where(User.email == email.strip().lower(), User.deleted_at.is_(None)))
    if user is None or user.password_hash is None or not verify_password(password, user.password_hash):
        raise AppError("INVALID_CREDENTIALS", "Email or password is incorrect.", status_code=401)
    if user.account_status != "active":
        raise AppError("ACCOUNT_SUSPENDED", "This account is not active.", status_code=403)
    if google_id_token is not None:
        identity = verify_google_token(google_id_token)
        if identity.email != (user.email or "").lower():
            raise AppError("GOOGLE_EMAIL_MISMATCH", "Use the Google account with the same email address.", status_code=409)
        existing = _google_identity(db, identity.uid)
        if existing is not None and existing.user_id != user.id:
            raise AppError("GOOGLE_LINK_CONFLICT", "This Google account is linked to another Safra account.", status_code=409)
        if existing is None:
            db.add(AuthIdentity(user_id=user.id, provider="firebase_google", subject=identity.uid))
    user.last_login_at = datetime.now(UTC)
    user.updated_at = datetime.now(UTC)
    try:
        response = _issue_session(db, user)
        db.commit()
    except IntegrityError as exc:
        db.rollback()
        raise AppError("GOOGLE_LINK_CONFLICT", "Google linking could not be completed.", status_code=409) from exc
    except Exception:
        db.rollback()
        raise
    return response


def rotate_refresh_token(db: Session, raw_token: str) -> dict[str, object]:
    now = datetime.now(UTC)
    session = db.scalar(
        select(UserSession).where(
            UserSession.refresh_token_hash == hash_refresh_token(raw_token),
            UserSession.revoked_at.is_(None),
            UserSession.expires_at > now,
        ).with_for_update()
    )
    if session is None:
        raise AppError("INVALID_REFRESH_TOKEN", "Refresh token is invalid or expired.", status_code=401)
    user = db.scalar(select(User).where(User.id == session.user_id))
    if user is None or user.account_status != "active" or user.deleted_at is not None:
        session.revoked_at = now
        db.commit()
        raise AppError("ACCOUNT_SUSPENDED", "This account is not active.", status_code=403)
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
        select(UserSession).where(
            UserSession.refresh_token_hash == hash_refresh_token(raw_token),
            UserSession.revoked_at.is_(None),
        ).with_for_update()
    )
    if session is not None:
        session.revoked_at = now
        session.last_used_at = now
        db.commit()


def user_id_from_token_subject(subject: object) -> UUID:
    try:
        return UUID(str(subject))
    except (ValueError, TypeError, AttributeError) as exc:
        raise AppError("INVALID_ACCESS_TOKEN", "Access token is invalid.", status_code=401) from exc

