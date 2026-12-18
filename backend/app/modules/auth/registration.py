import re
from collections.abc import Callable
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from hashlib import sha256
from hmac import compare_digest
from secrets import token_urlsafe
from uuid import UUID, uuid4

from pydantic import TypeAdapter, ValidationError
from sqlalchemy import select, update
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session, sessionmaker
from starlette.concurrency import run_in_threadpool

from app.core.config import Settings
from app.core.errors import AppError
from app.core.security import hash_password
from app.db.models_email_otp import EmailOtpChallenge
from app.db.models_registration import PendingRegistration
from app.modules.auth.schemas import (
    AgencyRegistration,
    AgencyRegistrationDetails,
    RegistrationChallenge,
    RegistrationStarted,
    RegistrationStatus,
    TravelerRegistration,
    TravelerRegistrationBirthDate,
    TravelerRegistrationDetails,
)
from app.modules.auth.service import (
    check_registration_conflict,
    create_verified_email_account,
)
from app.modules.email.service import normalize_email_address
from app.modules.email_otp.contracts import (
    EmailOtpError,
    OtpContext,
    OtpContextKind,
    OtpErrorCode,
    OtpPurpose,
    OtpTarget,
    VerifiedEmail,
)
from app.modules.email_otp.limits import lock_buckets, normalize_ip
from app.modules.email_otp.security import rate_key, scope_key
from app.modules.email_otp.service import EmailOtpService

_LIFETIME = timedelta(minutes=20)
_CONTINUATION_PATTERN = re.compile(r"[A-Za-z0-9_-]{43}")
_DELIVERY_OUTCOMES = {OtpErrorCode.DELIVERY_FAILED, OtpErrorCode.DELIVERY_UNCERTAIN}
_TRAVELER_BIRTH_DATE = TypeAdapter(TravelerRegistrationBirthDate)


@dataclass(frozen=True, repr=False)
class _Attempt:
    status: RegistrationStatus
    target: OtpTarget
    locale: str


def _utc(value: datetime) -> datetime:
    return value.replace(tzinfo=UTC) if value.tzinfo is None else value.astimezone(UTC)


def _unavailable() -> AppError:
    return AppError(
        "REGISTRATION_UNAVAILABLE",
        "Registration is temporarily unavailable.",
        status_code=503,
    )


def _not_found() -> AppError:
    return AppError(
        "REGISTRATION_NOT_FOUND", "Registration is unavailable.", status_code=404
    )


def _target(pending: PendingRegistration) -> OtpTarget:
    return OtpTarget(
        pending.email,
        OtpPurpose.REGISTRATION,
        OtpContext(OtpContextKind.REGISTRATION, pending.id),
    )


def _has_invalid_traveler_birth_date(pending: PendingRegistration) -> bool:
    if pending.account_type != "traveler" or pending.role_data is None:
        return False
    try:
        _TRAVELER_BIRTH_DATE.validate_python(pending.role_data.get("date_of_birth"))
    except ValidationError:
        return True
    return False


def _inactive(state: str) -> AppError:
    if state == "completed":
        return AppError(
            "REGISTRATION_COMPLETED",
            "Registration is complete. Sign in to continue.",
            status_code=409,
        )
    return AppError(
        "REGISTRATION_ENDED",
        "This registration has ended. Start a new registration.",
        status_code=410,
    )


def _otp_error(error: EmailOtpError, *, resend: bool = False) -> AppError:
    details = {}
    if error.retry_after_seconds is not None:
        details["retry_after_seconds"] = error.retry_after_seconds
    if error.code in {OtpErrorCode.PERSISTENCE, OtpErrorCode.CONFIGURATION}:
        return _unavailable()
    if error.code == OtpErrorCode.RATE_LIMITED:
        return AppError(
            "REGISTRATION_RATE_LIMITED",
            "Too many registration requests.",
            status_code=429,
            details=details,
        )
    if error.code == OtpErrorCode.COOLDOWN:
        return AppError(
            "REGISTRATION_RESEND_COOLDOWN",
            "Wait before requesting another code.",
            status_code=429,
            details=details,
        )
    if error.code == OtpErrorCode.ATTEMPTS_EXHAUSTED:
        return AppError(
            "REGISTRATION_ATTEMPTS_EXHAUSTED",
            "No verification attempts remain.",
            status_code=429,
        )
    if error.code == OtpErrorCode.EXPIRED and resend:
        return _inactive("expired")
    if resend:
        return AppError(
            "REGISTRATION_CHALLENGE_CHANGED",
            "Refresh the registration before requesting another code.",
            status_code=409,
        )
    return AppError(
        "REGISTRATION_CODE_INVALID",
        "The verification code is invalid or no longer usable.",
        status_code=400,
    )


class RegistrationService:
    def __init__(
        self,
        settings: Settings,
        sessions: sessionmaker[Session],
        *,
        otp: EmailOtpService | None = None,
        clock: Callable[[], datetime] = lambda: datetime.now(UTC),
    ) -> None:
        self._settings = settings
        self._sessions = sessions
        self._otp = (
            otp if otp is not None else EmailOtpService(settings, sessions, clock=clock)
        )
        self._clock = clock

    def _transaction[T](self, operation: Callable[[Session], T]) -> T:
        try:
            with self._sessions.begin() as db:
                return operation(db)
        except SQLAlchemyError:
            failure = _unavailable()
        raise failure

    def check_request_limit(self, peer: str | None, *, starting: bool) -> str | None:
        """Charge public request budgets even when credentials or identifiers are invalid."""
        try:
            ip = normalize_ip(peer)
        except EmailOtpError:
            ip = None
        now = self._clock()
        end = now.replace(second=0, microsecond=0) + timedelta(minutes=1)
        operation = "registration-start" if starting else "registration-continue"
        global_limit, ip_limit = (120, 6) if starting else (600, 30)
        specs = [(sha256(operation.encode("ascii")).digest(), end, global_limit)]
        if ip is not None:
            key = rate_key(self._settings.secret_key.encode(), operation, "peer", ip)
            specs.append((key, end, ip_limit))

        def charge(db: Session) -> None:
            for bucket in lock_buckets(db, specs, now):
                bucket.hits += 1

        try:
            self._transaction(charge)
        except EmailOtpError as error:
            failure = _otp_error(error)
        else:
            return ip
        raise failure

    async def start(
        self,
        payload: TravelerRegistration | AgencyRegistration,
        *,
        locale: str,
        ip: str | None,
    ) -> RegistrationStarted:
        email = normalize_email_address(payload.email)
        if email is None:
            raise AppError(
                "REGISTRATION_EMAIL_INVALID",
                "Enter a valid email address.",
                status_code=422,
            )
        try:
            self._otp.validate_submission_configuration()
        except EmailOtpError:
            failure = _unavailable()
        else:
            failure = None
        if failure is not None:
            raise failure
        registration_id, credential = await run_in_threadpool(
            self._create, payload, email, locale
        )
        del payload
        attempt = await run_in_threadpool(self._read, registration_id, credential)
        status = await self._submit(
            attempt, credential, ip, previous_id=None, starting=True
        )
        return RegistrationStarted(**status.model_dump(), continuation_token=credential)

    def _create(
        self,
        payload: TravelerRegistration | AgencyRegistration,
        email: str,
        locale: str,
    ) -> tuple[UUID, str]:
        phone = (
            payload.phone_e164 if isinstance(payload, TravelerRegistration) else None
        )
        self._transaction(lambda db: check_registration_conflict(db, email, phone))
        credential = token_urlsafe(32)
        password_hash = hash_password(payload.password)
        now = self._clock()
        row = PendingRegistration(
            id=uuid4(),
            email=email,
            account_type="traveler"
            if isinstance(payload, TravelerRegistration)
            else "agency_owner",
            password_hash=password_hash,
            role_data=payload.model_dump(mode="json", exclude={"email", "password"}),
            continuation_digest=sha256(credential.encode("ascii")).digest(),
            locale=locale,
            created_at=now,
            expires_at=now + _LIFETIME,
        )
        registration_id = row.id
        self._transaction(lambda db: db.add(row))
        return registration_id, credential

    def _authorized(
        self,
        db: Session,
        registration_id: UUID | str,
        credential: str,
        *,
        lock: bool = False,
    ) -> PendingRegistration:
        if _CONTINUATION_PATTERN.fullmatch(credential) is None:
            raise _not_found()
        try:
            parsed_id = (
                registration_id
                if isinstance(registration_id, UUID)
                else UUID(registration_id)
            )
        except ValueError:
            parsed_id = None
        if parsed_id is None:
            raise _not_found()
        statement = select(PendingRegistration).where(
            PendingRegistration.id == parsed_id
        )
        if lock:
            statement = statement.with_for_update()
        row = db.scalar(statement)
        candidate = sha256(credential.encode("ascii")).digest()
        if row is None or not compare_digest(candidate, row.continuation_digest):
            raise _not_found()
        return row

    def _read(self, registration_id: UUID | str, credential: str) -> _Attempt:
        def read(db: Session) -> _Attempt:
            row = self._authorized(db, registration_id, credential)
            target = _target(row)
            now = self._clock()
            expires_at = _utc(row.expires_at)
            status = RegistrationStatus(
                registration_id=row.id,
                account_type=row.account_type,
                state="pending",
                expires_at=expires_at,
            )
            if row.completed_at is not None:
                status.state = "completed"
            elif row.cancelled_at is not None:
                status.state = "cancelled"
            elif now >= expires_at or _has_invalid_traveler_birth_date(row):
                status.state = "expired"
            else:
                challenge = db.scalar(
                    select(EmailOtpChallenge).where(
                        EmailOtpChallenge.scope_key == scope_key(target),
                        EmailOtpChallenge.superseded_at.is_(None),
                    )
                )
                status.resend_available = challenge is None
                if challenge is not None:
                    challenge_expiry = _utc(challenge.expires_at)
                    resend_after = _utc(challenge.resend_after)
                    status.challenge = RegistrationChallenge(
                        challenge_id=challenge.id,
                        expires_at=challenge_expiry,
                        resend_after=resend_after,
                        delivery_status=challenge.delivery_state,
                    )
                    if now >= challenge_expiry:
                        status.state = "expired"
                    else:
                        status.resend_available = (
                            now >= resend_after
                            and challenge.failed_attempts < challenge.max_attempts
                        )
            return _Attempt(status, target, row.locale)

        return self._transaction(read)

    def status(self, registration_id: str, credential: str) -> RegistrationStatus:
        return self._read(registration_id, credential).status

    async def resend(
        self,
        registration_id: str,
        credential: str,
        challenge_id: UUID | None,
        *,
        ip: str | None,
    ) -> RegistrationStatus:
        attempt = await run_in_threadpool(self._read, registration_id, credential)
        if attempt.status.state != "pending":
            raise _inactive(attempt.status.state)
        if challenge_id is None and attempt.status.challenge is not None:
            return attempt.status
        return await self._submit(attempt, credential, ip, previous_id=challenge_id)

    async def _submit(
        self,
        attempt: _Attempt,
        credential: str,
        ip: str | None,
        *,
        previous_id: UUID | None,
        starting: bool = False,
    ) -> RegistrationStatus:
        try:
            if previous_id is None:
                await self._otp.issue(
                    attempt.target,
                    locale=attempt.locale,
                    trusted_ip=ip,
                    expires_by=attempt.status.expires_at,
                )
            else:
                await self._otp.resend(
                    previous_id, attempt.target, locale=attempt.locale, trusted_ip=ip
                )
        except EmailOtpError as error:
            if (
                error.code not in _DELIVERY_OUTCOMES
                and error.code is not OtpErrorCode.ACTIVE
            ):
                failure = _otp_error(error, resend=not starting)
            else:
                failure = None
        else:
            failure = None
        if failure is not None:
            raise failure
        current = await run_in_threadpool(
            self._read, attempt.status.registration_id, credential
        )
        return current.status

    def verify(
        self,
        registration_id: str,
        credential: str,
        challenge_id: UUID,
        code: str,
        *,
        ip: str | None,
    ) -> dict[str, object]:
        attempt = self._read(registration_id, credential)
        if attempt.status.state != "pending":
            raise _inactive(attempt.status.state)
        response: dict[str, object] = {}

        def finish(db: Session, proof: VerifiedEmail) -> None:
            row = self._authorized(
                db, attempt.status.registration_id, credential, lock=True
            )
            if row.completed_at is not None:
                raise _inactive("completed")
            if row.cancelled_at is not None or self._clock() >= _utc(row.expires_at):
                raise _inactive("expired")
            if (
                proof.target != _target(row)
                or row.password_hash is None
                or row.role_data is None
            ):
                raise _unavailable()
            model = (
                TravelerRegistrationDetails
                if row.account_type == "traveler"
                else AgencyRegistrationDetails
            )
            try:
                details = model.model_validate(row.role_data)
            except ValidationError:
                details = None
            if details is None:
                raise _unavailable()
            response.update(
                create_verified_email_account(
                    db,
                    email=row.email,
                    password_hash=row.password_hash,
                    details=details,
                    verified_at=proof.verified_at,
                )
            )
            row.completed_at = proof.verified_at
            row.password_hash = None
            row.role_data = None

        try:
            self._otp.verify(
                challenge_id, attempt.target, code, trusted_ip=ip, on_verified=finish
            )
        except EmailOtpError as error:
            failure = (
                _inactive("completed")
                if error.code is OtpErrorCode.CONSUMED
                else _otp_error(error)
            )
        else:
            return response
        raise failure

    def cancel(self, registration_id: str, credential: str) -> None:
        def cancel_pending(db: Session) -> None:
            row = self._authorized(db, registration_id, credential, lock=True)
            if row.completed_at is not None:
                raise _inactive("completed")
            if row.cancelled_at is not None:
                return
            cancelled = db.scalar(
                update(PendingRegistration)
                .where(
                    PendingRegistration.id == row.id,
                    PendingRegistration.completed_at.is_(None),
                )
                .values(cancelled_at=self._clock(), role_data=None, password_hash=None)
                .returning(PendingRegistration.id)
            )
            if cancelled is None:
                raise _inactive("completed")

        self._transaction(cancel_pending)
