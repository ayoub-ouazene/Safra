from typing import Annotated

from app.core.errors import AppError
from app.core.security import decode_access_token, user_id_from_token_subject
from app.db.models import User
from app.db.session import get_db
from fastapi import Depends
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.orm import Session

_bearer = HTTPBearer(auto_error=False)


def get_current_user(
    credentials: Annotated[HTTPAuthorizationCredentials | None, Depends(_bearer)],
    db: Annotated[Session, Depends(get_db)],
) -> User:
    if credentials is None:
        raise AppError("AUTH_REQUIRED", "Authentication is required.", status_code=401)
    try:
        payload = decode_access_token(credentials.credentials)
        user_id = user_id_from_token_subject(payload.get("sub"))
    except AppError:
        raise
    except Exception as exc:
        raise AppError(
            "INVALID_ACCESS_TOKEN",
            "Access token is invalid or expired.",
            status_code=401,
        ) from exc
    user = db.scalar(select(User).where(User.id == user_id, User.deleted_at.is_(None)))
    if user is None:
        raise AppError(
            "AUTH_REQUIRED", "The account no longer exists.", status_code=401
        )
    if user.account_status != "active":
        raise AppError(
            "ACCOUNT_SUSPENDED", "This account is not active.", status_code=403
        )
    version = user.password_session_version
    if payload.get("pwd_ver") != (str(version) if version is not None else None):
        raise AppError(
            "INVALID_ACCESS_TOKEN",
            "Access token is invalid or expired.",
            status_code=401,
        )
    return user


def require_account_type(*allowed_types: str):
    def dependency(user: Annotated[User, Depends(get_current_user)]) -> User:
        if user.account_type not in allowed_types:
            raise AppError(
                "FORBIDDEN",
                "This account cannot access the requested resource.",
                status_code=403,
            )
        return user

    return dependency
