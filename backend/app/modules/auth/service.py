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
from app.db.models import (
    AgencyProfile,
    AuthIdentity,
    TravelerProfile,
    User,
    UserSession,
)
from app.modules.auth.google_identity import GoogleIdentity, verify_google_token
from app.modules.auth.schemas import (
    AgencyRegistrationDetails,
    GoogleAgencyRegistration,
    GoogleTravelerRegistration,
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
    access_token = create_access_token(user.id, user.password_session_version)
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


def _constraint_matches(
    error: IntegrityError, postgres: set[str], sqlite: set[str]
) -> bool:
    diagnostic = getattr(error.orig, "diag", None)
    if getattr(diagnostic, "constraint_name", None) in postgres:
        return True
    # SQLite reports a column or expression index name for unique constraint failures.
    return str(error.orig) in sqlite


def _account_constraint(error: IntegrityError) -> bool:
    return _constraint_matches(
        error,
        {"uq_users_email_lower", "uq_users_phone"},
        {
            "UNIQUE constraint failed: users.email",
            "UNIQUE constraint failed: users.phone_e164",
            "UNIQUE constraint failed: index 'uq_users_email_lower'",
        },
    )


def _google_link_constraint(error: IntegrityError) -> bool:
    return _constraint_matches(
        error,
        {
            "auth_identities_provider_subject_key",
            "auth_identities_user_provider_key",
        },
        {
            "UNIQUE constraint failed: auth_identities.provider, auth_identities.subject",
            "UNIQUE constraint failed: auth_identities.user_id, auth_identities.provider",
        },
    )


def create_verified_email_account(
    db: Session,
    *,
    email: str,
    password_hash: str,
    details: TravelerRegistrationDetails | AgencyRegistrationDetails,
    verified_at: datetime,
) -> dict[str, object]:
    """Create the account and initial session inside the caller's OTP transaction."""
    user = _create_account(
        db,
        email=email,
        password_hash=password_hash,
        details=details,
        verified_at=verified_at,
    )
    return _issue_session(db, user)


def _create_account(
    db: Session,
    *,
    email: str,
    password_hash: str | None,
    details: TravelerRegistrationDetails | AgencyRegistrationDetails,
    verified_at: datetime,
) -> User:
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
        if not _account_constraint(error):
            raise
        raise _account_conflict() from None
    if isinstance(details, TravelerRegistrationDetails):
        db.add(
            TravelerProfile(
                user_id=user.id,
                full_name=details.full_name,
                first_name_latin=details.first_name,
                last_name_latin=details.last_name,
                first_name_arabic=details.first_name_arabic,
                last_name_arabic=details.last_name_arabic,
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
                owner_first_name_latin=details.owner_first_name_latin,
                owner_last_name_latin=details.owner_last_name_latin,
                owner_first_name_arabic=details.owner_first_name_arabic,
                owner_last_name_arabic=details.owner_last_name_arabic,
                owner_date_of_birth=details.owner_date_of_birth,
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
    return user


def login(
    db: Session, email: str, password: str, google_id_token: str | None = None
) -> dict[str, object]:
    normalized = email.strip().lower()
    active_records = select(User).where(User.deleted_at.is_(None))
    user = db.scalar(active_records.where(func.lower(User.email) == normalized))
    if user is None:
        canonical = normalize_email_address(normalized)
        if canonical is not None and canonical != normalized:
            user = db.scalar(active_records.where(func.lower(User.email) == canonical))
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
    password_hash = user.password_hash
    try:
        identity = (
            verify_google_token(google_id_token)
            if google_id_token is not None
            else None
        )
        user = db.get(User, user.id, populate_existing=True, with_for_update=True)
        if (
            user is None
            or user.deleted_at is not None
            or user.password_hash != password_hash
        ):
            raise AppError(
                "INVALID_CREDENTIALS",
                "Email or password is incorrect.",
                status_code=401,
            )
        if user.account_status != "active":
            raise AppError(
                "ACCOUNT_SUSPENDED", "This account is not active.", status_code=403
            )
        if identity is not None:
            _link_google(db, user, identity)
        response = _login_session(db, user)
        db.commit()
    except IntegrityError as error:
        db.rollback()
        if google_id_token is not None and _google_link_constraint(error):
            raise _link_conflict() from None
        raise
    except Exception:
        db.rollback()
        raise
    return response


_GOOGLE_PROVIDER = "firebase_google"


def _google_link(db: Session, uid: str) -> AuthIdentity | None:
    return db.scalar(
        select(AuthIdentity).where(
            AuthIdentity.provider == _GOOGLE_PROVIDER, AuthIdentity.subject == uid
        )
    )


def _user_with_email(db: Session, email: str) -> User | None:
    return db.scalar(select(User).where(func.lower(User.email) == email))


def _link_conflict() -> AppError:
    return AppError(
        "GOOGLE_LINK_CONFLICT",
        "This Google account is linked to another Safra account.",
        status_code=409,
    )


def _require_mailbox_verification() -> None:
    raise AppError(
        "GOOGLE_MAILBOX_VERIFICATION_REQUIRED",
        "Verify this email with a Safra code first.",
        status_code=409,
    )


def _raise_google_email_conflict(user: User, identity: GoogleIdentity) -> None:
    if user.deleted_at is not None:
        raise _account_conflict()
    if user.account_status != "active":
        raise AppError(
            "ACCOUNT_SUSPENDED", "This account is not active.", status_code=403
        )
    if any(link.provider == _GOOGLE_PROVIDER for link in user.auth_identities):
        raise _link_conflict()
    if user.password_hash is None:
        raise AppError(
            "GOOGLE_LINK_UNAVAILABLE",
            "This email already belongs to a Safra account without a password. Contact support to recover it.",
            status_code=409,
        )
    if user.email_verified_at is None and not identity.authoritative_email:
        _require_mailbox_verification()
    raise AppError(
        "GOOGLE_LINK_REQUIRED",
        "Sign in with your Safra password to link Google.",
        status_code=409,
    )


def _link_google(db: Session, user: User, identity: GoogleIdentity) -> None:
    if identity.email != normalize_email_address((user.email or "").lower()):
        raise AppError(
            "GOOGLE_EMAIL_MISMATCH",
            "Use the Google account with the same email address.",
            status_code=409,
        )
    existing = _google_link(db, identity.uid)
    if existing is not None:
        if existing.user_id != user.id:
            raise _link_conflict()
        return
    if user.email_verified_at is None:
        if not identity.authoritative_email:
            _require_mailbox_verification()
        user.email_verified_at = datetime.now(UTC)
    db.add(
        AuthIdentity(user_id=user.id, provider=_GOOGLE_PROVIDER, subject=identity.uid)
    )


def _login_session(db: Session, user: User) -> dict[str, object]:
    user.last_login_at = user.updated_at = datetime.now(UTC)
    return _issue_session(db, user)


def google_login(db: Session, id_token: str) -> dict[str, object]:
    identity = verify_google_token(id_token)
    link = _google_link(db, identity.uid)
    if link is None:
        existing = _user_with_email(db, identity.email)
        if existing is not None:
            _raise_google_email_conflict(existing, identity)
        if not identity.authoritative_email:
            _require_mailbox_verification()
        raise AppError(
            "GOOGLE_REGISTRATION_REQUIRED",
            "Complete your Safra profile to continue.",
            status_code=409,
        )
    # The established subject owns the account even if Google now returns a
    # different email. Changes to the Safra email require separate proof.
    user = db.get(User, link.user_id, populate_existing=True, with_for_update=True)
    if user is None or user.deleted_at is not None:
        raise AppError(
            "INVALID_GOOGLE_TOKEN",
            "Google account does not match this Safra account.",
            status_code=401,
        )
    if user.account_status != "active":
        raise AppError(
            "ACCOUNT_SUSPENDED", "This account is not active.", status_code=403
        )
    try:
        response = _login_session(db, user)
        db.commit()
    except Exception:
        db.rollback()
        raise
    return response


def _google_register(
    db: Session, payload: GoogleTravelerRegistration | GoogleAgencyRegistration
) -> dict[str, object]:
    identity = verify_google_token(payload.id_token)
    if _google_link(db, identity.uid) is not None:
        raise AppError(
            "GOOGLE_ALREADY_REGISTERED",
            "This Google account is already registered.",
            status_code=409,
        )
    existing = _user_with_email(db, identity.email)
    if existing is not None:
        _raise_google_email_conflict(existing, identity)
    if not identity.authoritative_email:
        _require_mailbox_verification()
    try:
        user = _create_account(
            db,
            email=identity.email,
            password_hash=None,
            details=payload,
            verified_at=datetime.now(UTC),
        )
        db.add(
            AuthIdentity(
                user_id=user.id, provider=_GOOGLE_PROVIDER, subject=identity.uid
            )
        )
        response = _login_session(db, user)
        db.commit()
    except IntegrityError as error:
        db.rollback()
        if _google_link_constraint(error):
            raise _link_conflict() from None
        raise
    except Exception:
        db.rollback()
        raise
    return response


def google_register_traveler(
    db: Session, payload: GoogleTravelerRegistration
) -> dict[str, object]:
    return _google_register(db, payload)


def google_register_agency(
    db: Session, payload: GoogleAgencyRegistration
) -> dict[str, object]:
    return _google_register(db, payload)


def rotate_refresh_token(db: Session, raw_token: str) -> dict[str, object]:
    token_hash = hash_refresh_token(raw_token)
    active_session = (
        UserSession.refresh_token_hash == token_hash,
        UserSession.revoked_at.is_(None),
    )
    user_id = db.scalar(
        select(UserSession.user_id).where(
            *active_session, UserSession.expires_at > datetime.now(UTC)
        )
    )
    if user_id is None:
        raise AppError(
            "INVALID_REFRESH_TOKEN",
            "Refresh token is invalid or expired.",
            status_code=401,
        )
    # Use the same lock order as password recovery before issuing a session.
    user = db.get(User, user_id, populate_existing=True, with_for_update=True)
    session = db.scalar(
        select(UserSession)
        .where(*active_session, UserSession.expires_at > datetime.now(UTC))
        .with_for_update()
    )
    if session is None:
        raise AppError(
            "INVALID_REFRESH_TOKEN",
            "Refresh token is invalid or expired.",
            status_code=401,
        )
    now = datetime.now(UTC)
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
