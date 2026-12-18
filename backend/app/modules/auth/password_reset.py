import asyncio
import logging
import re
import secrets
from collections.abc import Callable
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from hashlib import sha256
from urllib.parse import urlsplit
from uuid import UUID, uuid4

from app.core.config import Settings
from app.core.errors import AppError
from app.core.security import hash_password
from app.db.models import User, UserSession
from app.db.models_email_otp import EmailOtpRateBucket
from app.db.models_password_reset import PasswordResetToken
from app.modules.email.password_reset_template import render_password_reset_email
from app.modules.email.service import (
    EMAIL_SEND_TIMEOUT_SECONDS,
    BrevoEmailService,
    EmailDeliveryError,
    normalize_email_address,
)
from app.modules.email_otp.contracts import EmailOtpError
from app.modules.email_otp.limits import lock_buckets, normalize_ip
from app.modules.email_otp.security import rate_key
from pydantic import HttpUrl
from sqlalchemy import func, select, update
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session, sessionmaker
from starlette.concurrency import run_in_threadpool

_EXPIRY_MINUTES = 15
_COOLDOWN = timedelta(seconds=60)
_EMAIL_LIMIT_PER_HOUR = 5
_IP_LIMIT_PER_HOUR = 20
_GLOBAL_LIMIT_PER_DAY = 300
_RESPONSE_FLOOR_SECONDS = EMAIL_SEND_TIMEOUT_SECONDS + 2.0
_TOKEN_FORMAT = re.compile(r"[A-Za-z0-9_-]{43}")
_RATE_OPERATION = "password-reset-request"
_LOG = logging.getLogger(__name__)


def _trusted_origin(raw: str) -> str | None:
    if not raw or any(char.isspace() or ord(char) < 32 for char in raw):
        return None
    if any(char in raw for char in "?#\\"):
        return None
    try:
        parsed = urlsplit(raw)
        if (
            parsed.scheme != "https"
            or not parsed.hostname
            or parsed.username is not None
            or parsed.path not in ("", "/")
        ):
            return None
        return str(HttpUrl(raw)).removesuffix("/")
    except ValueError:
        return None


def _digest(token: str) -> str:
    return sha256(token.encode("ascii")).hexdigest()


def _eligible(user: User | None) -> bool:
    return (
        user is not None
        and user.account_type in ("traveler", "agency_owner")
        and user.account_status == "active"
        and user.deleted_at is None
        and user.email_verified_at is not None
        and bool(user.email)
        and bool(user.password_hash)
    )


def _invalidate_tokens(db: Session, user_id: UUID, now: datetime) -> None:
    db.execute(
        update(PasswordResetToken)
        .where(
            PasswordResetToken.user_id == user_id,
            PasswordResetToken.consumed_at.is_(None),
        )
        .values(consumed_at=now)
    )


def _invalid_token() -> AppError:
    return AppError(
        "PASSWORD_RESET_TOKEN_INVALID",
        "This password reset link is invalid or expired. Request a new link.",
    )


@dataclass(frozen=True)
class _ResetRecipient:
    user_id: UUID
    verified_at: datetime
    session_version: UUID | None
    requested_at: datetime


class PasswordResetService:
    def __init__(
        self,
        settings: Settings,
        sessions: sessionmaker[Session],
        *,
        mailer: BrevoEmailService | None = None,
        clock: Callable[[], datetime] = lambda: datetime.now(UTC),
    ) -> None:
        self._sessions = sessions
        self._mailer = mailer if mailer is not None else BrevoEmailService(settings)
        self._clock = clock
        self._origin = _trusted_origin(settings.password_reset_website_origin)
        self._rate_secret = settings.secret_key.encode()

    async def request(self, email: str, locale: str, peer: str | None) -> None:
        loop = asyncio.get_running_loop()
        deadline = loop.time() + _RESPONSE_FLOOR_SECONDS
        try:
            await self._issue(email, locale, peer)
        except EmailDeliveryError as error:
            _LOG.warning(
                "password_reset_delivery_failed", extra={"code": error.code.value}
            )
        except SQLAlchemyError:
            _LOG.error("password_reset_issuance_database_error")
        await asyncio.sleep(max(0, deadline - loop.time()))

    async def _issue(self, email: str, locale: str, peer: str | None) -> None:
        canonical = normalize_email_address(email.strip().lower())
        if canonical is None or self._origin is None:
            return
        recipient = await run_in_threadpool(self._reserve_request, canonical, peer)
        if recipient is None:
            return

        token = secrets.token_urlsafe(32)
        content = render_password_reset_email(
            link=f"{self._origin}/reset-password#token={token}",
            expiry_minutes=_EXPIRY_MINUTES,
            locale=locale,
        )
        await self._mailer.send(recipient_email=canonical, content=content)
        await run_in_threadpool(
            self._activate_token, recipient, canonical, _digest(token)
        )

    def _reserve_request(self, email: str, peer: str | None) -> _ResetRecipient | None:
        try:
            ip = normalize_ip(peer)
        except EmailOtpError:
            ip = None

        try:
            with self._sessions.begin() as db:
                if not self._take_quota(db, email, ip):
                    return None
                user = db.scalar(select(User).where(func.lower(User.email) == email))
                if _eligible(user):
                    return _ResetRecipient(
                        user.id,
                        user.email_verified_at,
                        user.password_session_version,
                        self._clock(),
                    )
        except EmailOtpError:
            # A quota rejection rolls back the bucket writes and keeps the public response generic.
            return None
        return None

    def _take_quota(self, db: Session, email: str, ip: str | None) -> bool:
        def key(scope: str, identity: str) -> bytes:
            return rate_key(self._rate_secret, _RATE_OPERATION, scope, identity)

        cooldown_key = key("cooldown", email)
        # The per-address lock spans bucket boundaries, so the cooldown is a rolling interval.
        db.execute(
            select(
                func.pg_advisory_xact_lock(
                    int.from_bytes(cooldown_key[:8], signed=True)
                )
            )
        )
        now = self._clock()
        if (
            db.scalar(
                select(EmailOtpRateBucket.hits)
                .where(
                    EmailOtpRateBucket.key == cooldown_key,
                    EmailOtpRateBucket.window_ends_at > now,
                )
                .limit(1)
            )
            is not None
        ):
            return False

        hour_end = now.replace(minute=0, second=0, microsecond=0) + timedelta(hours=1)
        day_end = now.replace(hour=0, minute=0, second=0, microsecond=0) + timedelta(
            days=1
        )
        specs = [
            (key("email", email), hour_end, _EMAIL_LIMIT_PER_HOUR),
            (key("global", ""), day_end, _GLOBAL_LIMIT_PER_DAY),
        ]
        if ip is not None:
            specs.append((key("ip", ip), hour_end, _IP_LIMIT_PER_HOUR))
        for bucket in lock_buckets(db, specs, now):
            bucket.hits += 1
        db.add(
            EmailOtpRateBucket(key=cooldown_key, window_ends_at=now + _COOLDOWN, hits=1)
        )
        return True

    def _activate_token(
        self, recipient: _ResetRecipient, email: str, token_hash: str
    ) -> None:
        created_at = recipient.requested_at
        expires_at = created_at + timedelta(minutes=_EXPIRY_MINUTES)
        with self._sessions.begin() as db:
            user = db.get(User, recipient.user_id, with_for_update=True)
            now = self._clock()
            if (
                not _eligible(user)
                or user.email.lower() != email
                or user.email_verified_at != recipient.verified_at
                or user.password_session_version != recipient.session_version
                or expires_at <= now
            ):
                return
            if (
                db.scalar(
                    select(PasswordResetToken.id)
                    .where(
                        PasswordResetToken.user_id == user.id,
                        PasswordResetToken.created_at >= created_at,
                    )
                    .limit(1)
                )
                is not None
            ):
                return
            _invalidate_tokens(db, user.id, now)
            db.add(
                PasswordResetToken(
                    user_id=user.id,
                    delivery_channel="email",
                    token_hash=token_hash,
                    created_at=created_at,
                    expires_at=expires_at,
                )
            )

    def confirm(self, token: str, new_password: str) -> None:
        if not _TOKEN_FORMAT.fullmatch(token):
            raise _invalid_token()
        with self._sessions.begin() as db:
            live_token = (
                PasswordResetToken.token_hash == _digest(token),
                PasswordResetToken.delivery_channel == "email",
                PasswordResetToken.consumed_at.is_(None),
            )
            user_id = db.scalar(
                select(PasswordResetToken.user_id).where(
                    *live_token, PasswordResetToken.expires_at > self._clock()
                )
            )
            if user_id is None:
                raise _invalid_token()
            user = db.get(User, user_id, with_for_update=True)
            now = self._clock()
            if (
                not _eligible(user)
                or db.scalar(
                    select(PasswordResetToken.id).where(
                        *live_token,
                        PasswordResetToken.user_id == user_id,
                        PasswordResetToken.expires_at > now,
                    )
                )
                is None
            ):
                raise _invalid_token()

            user.password_hash = hash_password(new_password)
            user.password_session_version = uuid4()
            user.updated_at = now
            _invalidate_tokens(db, user.id, now)
            db.execute(
                update(UserSession)
                .where(UserSession.user_id == user.id, UserSession.revoked_at.is_(None))
                .values(revoked_at=now)
            )
