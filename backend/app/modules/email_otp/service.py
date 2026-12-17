from collections.abc import Callable
from dataclasses import replace
from datetime import UTC, datetime, timedelta
from hmac import compare_digest
from math import ceil
from typing import Protocol
from uuid import UUID, uuid4

from app.core.config import Settings
from app.db.models_email_otp import EmailOtpChallenge
from app.modules.email.schemas import EmailContent
from app.modules.email.service import (
    BrevoEmailService,
    EmailAcceptance,
    EmailDeliveryError,
    EmailErrorCode,
)
from app.modules.email.templates import render_verification_email
from app.modules.email_otp.contracts import (
    DeliveryState,
    EmailOtpError,
    OtpErrorCode,
    OtpReceipt,
    OtpTarget,
    VerifiedEmail,
)
from app.modules.email_otp.limits import (
    lock_rate_buckets,
    normalize_ip,
    remaining_seconds,
)
from app.modules.email_otp.security import (
    OtpPolicy,
    generate_code,
    key_tag,
    normalize_target,
    otp_digest,
    scope_key,
)
from sqlalchemy import func, select, text, update
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session, sessionmaker
from starlette.concurrency import run_in_threadpool

_AMBIGUOUS_EMAIL_ERRORS = {
    EmailErrorCode.NETWORK,
    EmailErrorCode.TIMEOUT,
    EmailErrorCode.PROVIDER_UNAVAILABLE,
    EmailErrorCode.INVALID_RESPONSE,
}
_VERIFIABLE_STATES = {DeliveryState.ACCEPTED, DeliveryState.UNCERTAIN}


class EmailSender(Protocol):
    def validate_configuration(self) -> None: ...

    async def send(
        self, *, recipient_email: str, content: EmailContent
    ) -> EmailAcceptance: ...


def _now_utc() -> datetime:
    return datetime.now(UTC)


def _as_utc(value: datetime) -> datetime:
    return value.replace(tzinfo=UTC) if value.tzinfo is None else value.astimezone(UTC)


def _parse_challenge_id(value: UUID | str) -> UUID:
    if isinstance(value, UUID):
        return value
    if isinstance(value, str) and len(value) == 36:
        try:
            return UUID(value)
        except ValueError:
            value = ""
    raise EmailOtpError(OtpErrorCode.INVALID_CHALLENGE)


def _lock_scope(db: Session, key: bytes) -> None:
    dialect = db.get_bind().dialect.name
    if dialect == "postgresql":
        lock_id = int.from_bytes(key[:8], "big", signed=True)
        db.execute(select(func.pg_advisory_xact_lock(lock_id)))
    elif dialect == "sqlite":
        db.execute(text("BEGIN IMMEDIATE"))
    else:
        raise EmailOtpError(OtpErrorCode.CONFIGURATION)


def _check_usable(
    challenge: EmailOtpChallenge, policy: OtpPolicy, now: datetime
) -> None:
    if challenge.superseded_at is not None or not compare_digest(
        challenge.key_tag, key_tag(policy.secret)
    ):
        raise EmailOtpError(OtpErrorCode.INVALIDATED)
    if challenge.consumed_at is not None:
        raise EmailOtpError(OtpErrorCode.CONSUMED)
    if now >= _as_utc(challenge.expires_at):
        raise EmailOtpError(OtpErrorCode.EXPIRED)
    if challenge.failed_attempts >= challenge.max_attempts:
        raise EmailOtpError(OtpErrorCode.ATTEMPTS_EXHAUSTED)


class EmailOtpService:
    def __init__(
        self,
        settings: Settings,
        sessions: sessionmaker[Session],
        *,
        mailer: EmailSender | None = None,
        clock: Callable[[], datetime] = _now_utc,
    ) -> None:
        self._settings = settings
        self._sessions = sessions
        self._mailer = BrevoEmailService(settings) if mailer is None else mailer
        self._clock = clock

    def _transaction[T](self, operation: Callable[[Session], T]) -> T:
        try:
            with self._sessions.begin() as db:
                return operation(db)
        except SQLAlchemyError:
            error = EmailOtpError(OtpErrorCode.PERSISTENCE)
        # SQLAlchemy exceptions can include bound parameters.
        raise error

    async def issue(
        self,
        target: OtpTarget,
        *,
        locale: str = "en",
        trusted_ip: str | None = None,
        expires_by: datetime | None = None,
    ) -> OtpReceipt:
        return await self._submit(target, locale, trusted_ip, expires_by=expires_by)

    async def resend(
        self,
        challenge_id: UUID | str,
        target: OtpTarget,
        *,
        locale: str = "en",
        trusted_ip: str | None = None,
    ) -> OtpReceipt:
        return await self._submit(
            target, locale, trusted_ip, _parse_challenge_id(challenge_id)
        )

    def validate_submission_configuration(self) -> None:
        self._submission_policy()

    def _submission_policy(self) -> OtpPolicy:
        policy = OtpPolicy.from_settings(self._settings)
        try:
            self._mailer.validate_configuration()
        except EmailDeliveryError:
            configuration_error = True
        else:
            configuration_error = False
        if configuration_error:
            raise EmailOtpError(OtpErrorCode.CONFIGURATION)
        return policy

    async def _submit(
        self,
        target: OtpTarget,
        locale: str,
        trusted_ip: str | None,
        previous_id: UUID | None = None,
        *,
        expires_by: datetime | None = None,
    ) -> OtpReceipt:
        target = normalize_target(target)
        if not isinstance(locale, str):
            raise EmailOtpError(OtpErrorCode.INVALID_REQUEST)
        policy = self._submission_policy()
        ip = normalize_ip(trusted_ip)
        receipt, code = await run_in_threadpool(
            self._transaction,
            lambda db: self._prepare(db, target, policy, ip, previous_id, expires_by),
        )
        minutes_left = max(
            1, ceil((receipt.expires_at - self._clock()).total_seconds() / 60)
        )
        content = render_verification_email(
            code=code, expiry_minutes=minutes_left, locale=locale
        )
        del code
        return await self._deliver(target.email, receipt, content)

    def _prepare(
        self,
        db: Session,
        target: OtpTarget,
        policy: OtpPolicy,
        trusted_ip: str | None,
        previous_id: UUID | None,
        expires_by: datetime | None,
    ) -> tuple[OtpReceipt, str]:
        key = scope_key(target)
        _lock_scope(db, key)
        current = db.scalar(
            select(EmailOtpChallenge).where(
                EmailOtpChallenge.scope_key == key,
                EmailOtpChallenge.superseded_at.is_(None),
            )
        )
        now = self._clock()
        self._check_predecessor(db, current, key, previous_id, policy, now)
        buckets = lock_rate_buckets(db, policy, target, trusted_ip, now, issuance=True)
        now = self._clock()
        replacement = current if previous_id is not None else None
        if replacement is not None:
            _check_usable(replacement, policy, now)

        challenge_id = uuid4()
        code = self._choose_code(db, target, policy, replacement)
        expires_at = (
            _as_utc(replacement.expires_at)
            if replacement is not None
            else now + timedelta(minutes=policy.expiry_minutes)
        )
        if expires_by is not None:
            expires_at = min(expires_at, expires_by)
        if now >= expires_at:
            raise EmailOtpError(OtpErrorCode.EXPIRED)
        resend_after = now + timedelta(seconds=policy.resend_seconds)
        if current is not None:
            current.superseded_at = now
            db.flush()  # Release the partial unique slot before inserting the replacement.
        context = target.context
        db.add(
            EmailOtpChallenge(
                id=challenge_id,
                root_id=replacement.root_id
                if replacement is not None
                else challenge_id,
                scope_key=key,
                email=target.email,
                purpose=target.purpose,
                context_kind=context.kind if context is not None else None,
                context_id=context.id if context is not None else None,
                digest=otp_digest(policy.secret, challenge_id, target, code),
                key_tag=key_tag(policy.secret),
                created_at=now,
                expires_at=expires_at,
                resend_after=resend_after,
                max_attempts=replacement.max_attempts
                if replacement is not None
                else policy.max_attempts,
                failed_attempts=replacement.failed_attempts
                if replacement is not None
                else 0,
                delivery_state=DeliveryState.PENDING,
            )
        )
        for bucket in buckets:
            bucket.hits += 1
        return OtpReceipt(
            challenge_id, expires_at, resend_after, DeliveryState.PENDING
        ), code

    @staticmethod
    def _check_predecessor(
        db: Session,
        current: EmailOtpChallenge | None,
        key: bytes,
        previous_id: UUID | None,
        policy: OtpPolicy,
        now: datetime,
    ) -> None:
        if previous_id is not None:
            predecessor = db.get(EmailOtpChallenge, previous_id)
            if predecessor is None or predecessor.scope_key != key:
                raise EmailOtpError(OtpErrorCode.INVALID_CHALLENGE)
            _check_usable(predecessor, policy, now)
            if current is None or current.id != previous_id:
                raise EmailOtpError(OtpErrorCode.INVALIDATED)
        elif current is not None and now < _as_utc(current.expires_at):
            raise EmailOtpError(
                OtpErrorCode.ACTIVE,
                retry_after_seconds=remaining_seconds(_as_utc(current.expires_at), now),
            )
        if current is not None and now < _as_utc(current.resend_after):
            raise EmailOtpError(
                OtpErrorCode.COOLDOWN,
                retry_after_seconds=remaining_seconds(
                    _as_utc(current.resend_after), now
                ),
            )

    @staticmethod
    def _choose_code(
        db: Session,
        target: OtpTarget,
        policy: OtpPolicy,
        previous: EmailOtpChallenge | None,
    ) -> str:
        if previous is None:
            return generate_code()
        earlier = db.execute(
            select(EmailOtpChallenge.id, EmailOtpChallenge.digest).where(
                EmailOtpChallenge.root_id == previous.root_id
            )
        ).all()
        while True:
            code = generate_code()
            if not any(
                compare_digest(
                    value, otp_digest(policy.secret, challenge_id, target, code)
                )
                for challenge_id, value in earlier
            ):
                return code

    async def _deliver(
        self, email: str, receipt: OtpReceipt, content: EmailContent
    ) -> OtpReceipt:
        try:
            await self._mailer.send(recipient_email=email, content=content)
        except EmailDeliveryError as error:
            state = (
                DeliveryState.UNCERTAIN
                if error.code in _AMBIGUOUS_EMAIL_ERRORS
                else DeliveryState.FAILED
            )
        else:
            state = DeliveryState.ACCEPTED
        receipt = replace(receipt, delivery_state=state)
        await run_in_threadpool(
            self._transaction, lambda db: self._record_delivery(db, receipt)
        )
        if state is DeliveryState.FAILED:
            raise EmailOtpError(OtpErrorCode.DELIVERY_FAILED, receipt=receipt)
        if state is DeliveryState.UNCERTAIN:
            raise EmailOtpError(OtpErrorCode.DELIVERY_UNCERTAIN, receipt=receipt)
        return receipt

    @staticmethod
    def _record_delivery(db: Session, receipt: OtpReceipt) -> None:
        updated_id = db.scalar(
            update(EmailOtpChallenge)
            .where(
                EmailOtpChallenge.id == receipt.challenge_id,
                EmailOtpChallenge.superseded_at.is_(None),
                EmailOtpChallenge.delivery_state == DeliveryState.PENDING,
            )
            .values(delivery_state=receipt.delivery_state)
            .returning(EmailOtpChallenge.id)
        )
        if updated_id is None:
            raise EmailOtpError(OtpErrorCode.INVALIDATED)

    def verify(
        self,
        challenge_id: UUID | str,
        target: OtpTarget,
        code: str,
        *,
        trusted_ip: str | None = None,
        on_verified: Callable[[Session, VerifiedEmail], None] | None = None,
    ) -> VerifiedEmail:
        """Consume a valid challenge and optionally apply a trusted database change in the same transaction."""
        policy = OtpPolicy.from_settings(self._settings)
        parsed_id = _parse_challenge_id(challenge_id)
        target = normalize_target(target)
        ip = normalize_ip(trusted_ip)
        result = self._transaction(
            lambda db: self._verify_challenge(
                db, parsed_id, target, code, policy, ip, on_verified
            )
        )
        # Commit rejected guesses before reporting failure to the caller.
        if isinstance(result, OtpErrorCode):
            raise EmailOtpError(result)
        return result

    def _verify_challenge(
        self,
        db: Session,
        challenge_id: UUID,
        target: OtpTarget,
        code: str,
        policy: OtpPolicy,
        ip: str | None,
        on_verified: Callable[[Session, VerifiedEmail], None] | None,
    ) -> VerifiedEmail | OtpErrorCode:
        key = scope_key(target)
        _lock_scope(db, key)
        challenge = db.get(EmailOtpChallenge, challenge_id)
        if challenge is None or challenge.scope_key != key:
            raise EmailOtpError(OtpErrorCode.INVALID_CHALLENGE)
        now = self._clock()
        _check_usable(challenge, policy, now)
        if challenge.delivery_state not in _VERIFIABLE_STATES:
            raise EmailOtpError(OtpErrorCode.INVALID_CHALLENGE)
        buckets = lock_rate_buckets(db, policy, target, ip, now, issuance=False)
        now = self._clock()
        _check_usable(challenge, policy, now)
        if (
            isinstance(code, str)
            and len(code) == 6
            and code.isascii()
            and code.isdecimal()
            and compare_digest(
                challenge.digest, otp_digest(policy.secret, challenge_id, target, code)
            )
        ):
            challenge.consumed_at = now
            result = VerifiedEmail(challenge_id, target, now)
            if on_verified is not None:
                db.flush()
                on_verified(db, result)
            return result

        challenge.failed_attempts += 1
        for bucket in buckets:
            bucket.hits += 1
        if challenge.failed_attempts >= challenge.max_attempts:
            return OtpErrorCode.ATTEMPTS_EXHAUSTED
        return OtpErrorCode.INVALID_CODE
