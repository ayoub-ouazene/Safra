from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

from sqlalchemy import select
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
from app.db.models import AgencyProfile, TravelerProfile, User, UserSession
from app.modules.auth.schemas import AgencyRegistration, TravelerRegistration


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


def login(db: Session, email: str, password: str) -> dict[str, object]:
    user = db.scalar(select(User).where(User.email == email.strip().lower(), User.deleted_at.is_(None)))
    if user is None or not verify_password(password, user.password_hash):
        raise AppError("INVALID_CREDENTIALS", "Email or password is incorrect.", status_code=401)
    if user.account_status != "active":
        raise AppError("ACCOUNT_SUSPENDED", "This account is not active.", status_code=403)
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

