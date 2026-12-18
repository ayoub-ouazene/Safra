import hashlib
import secrets
from datetime import UTC, datetime, timedelta
from uuid import UUID

import jwt
from app.core.config import get_settings
from argon2 import PasswordHasher
from argon2.exceptions import InvalidHashError, VerificationError, VerifyMismatchError

_password_hasher = PasswordHasher()


def hash_password(password: str) -> str:
    return _password_hasher.hash(password)


def verify_password(password: str, password_hash: str) -> bool:
    try:
        return _password_hasher.verify(password_hash, password)
    except (InvalidHashError, VerificationError, VerifyMismatchError):
        return False


def hash_refresh_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def create_access_token(user_id: UUID, password_session_version: UUID | None = None) -> str:
    settings = get_settings()
    now = datetime.now(UTC)
    payload = {
        "sub": str(user_id),
        "iat": now,
        "exp": now + timedelta(minutes=settings.access_token_expire_minutes),
        "jti": secrets.token_urlsafe(16),
    }
    if password_session_version is not None:
        payload["pwd_ver"] = str(password_session_version)
    return jwt.encode(payload, settings.secret_key, algorithm=settings.access_token_algorithm)


def decode_access_token(token: str) -> dict[str, object]:
    settings = get_settings()
    return jwt.decode(token, settings.secret_key, algorithms=[settings.access_token_algorithm])


def new_refresh_token() -> str:
    return secrets.token_urlsafe(48)


def user_id_from_token_subject(subject: object) -> UUID:
    try:
        return UUID(str(subject))
    except (ValueError, TypeError, AttributeError) as exc:
        from app.core.errors import AppError

        raise AppError("INVALID_ACCESS_TOKEN", "Access token is invalid.", status_code=401) from exc
