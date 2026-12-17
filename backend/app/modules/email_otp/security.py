import json
import secrets
from dataclasses import dataclass, field
from hashlib import sha256
from hmac import digest
from uuid import UUID

from app.core.config import Settings
from app.modules.email.service import normalize_email_address
from app.modules.email_otp.contracts import (
    EmailOtpError,
    OtpContext,
    OtpContextKind,
    OtpErrorCode,
    OtpPurpose,
    OtpTarget,
)


@dataclass(frozen=True)
class OtpPolicy:
    secret: bytes = field(repr=False)
    expiry_minutes: int
    resend_seconds: int
    max_attempts: int
    issue_limit: int
    issue_ip_limit: int
    issue_global_limit: int
    failure_limit: int
    failure_ip_limit: int

    @classmethod
    def from_settings(cls, settings: Settings) -> "OtpPolicy":
        otp_secret = settings.email_otp_secret
        value = otp_secret.get_secret_value() if otp_secret is not None else ""
        secret = value.encode("utf-8")
        brevo_key = settings.brevo_api_key
        if (
            len(secret) < 32
            or len(set(secret)) < 12
            or any(character.isspace() for character in value)
            or value == settings.secret_key
            or (brevo_key is not None and value == brevo_key.get_secret_value())
        ):
            raise EmailOtpError(OtpErrorCode.CONFIGURATION)

        policy = cls(
            secret=secret,
            expiry_minutes=_bounded_int(settings.email_otp_expiry_minutes, 1, 15),
            resend_seconds=_bounded_int(
                settings.email_otp_resend_cooldown_seconds, 30, 600
            ),
            max_attempts=_bounded_int(settings.email_otp_max_attempts, 1, 10),
            issue_limit=_bounded_int(settings.email_otp_issue_limit_per_hour, 1, 20),
            issue_ip_limit=_bounded_int(
                settings.email_otp_issue_ip_limit_per_hour, 1, 300
            ),
            issue_global_limit=_bounded_int(
                settings.email_otp_issue_global_limit_per_day, 1, 10_000
            ),
            failure_limit=_bounded_int(
                settings.email_otp_failure_limit_per_hour, 1, 30
            ),
            failure_ip_limit=_bounded_int(
                settings.email_otp_failure_ip_limit_per_hour, 1, 300
            ),
        )
        if policy.resend_seconds >= policy.expiry_minutes * 60:
            raise EmailOtpError(OtpErrorCode.CONFIGURATION)
        return policy


def _bounded_int(value: int | str, minimum: int, maximum: int) -> int:
    raw = str(value)
    if len(raw) > len(str(maximum)) or not raw.isascii() or not raw.isdecimal():
        raise EmailOtpError(OtpErrorCode.CONFIGURATION)
    number = int(raw)
    if not minimum <= number <= maximum:
        raise EmailOtpError(OtpErrorCode.CONFIGURATION)
    return number


def normalize_target(target: OtpTarget) -> OtpTarget:
    if not isinstance(target, OtpTarget):
        raise EmailOtpError(OtpErrorCode.INVALID_REQUEST)
    email = (
        normalize_email_address(target.email.lower())
        if isinstance(target.email, str)
        else None
    )
    context = target.context
    if target.purpose is OtpPurpose.REGISTRATION:
        expected_kind = OtpContextKind.REGISTRATION
    elif target.purpose is OtpPurpose.EMAIL_CHANGE and context is not None:
        expected_kind = OtpContextKind.ACCOUNT
    else:
        raise EmailOtpError(OtpErrorCode.INVALID_REQUEST)
    if email is None or (
        context is not None
        and (
            not isinstance(context, OtpContext)
            or context.kind is not expected_kind
            or not isinstance(context.id, UUID)
        )
    ):
        raise EmailOtpError(OtpErrorCode.INVALID_REQUEST)
    return OtpTarget(email, target.purpose, context)


def _target_parts(target: OtpTarget) -> tuple[str, str, str | None, str | None]:
    context = target.context
    return (
        target.email,
        target.purpose.value,
        context.kind.value if context else None,
        str(context.id) if context else None,
    )


def _encode(*parts: str | None) -> bytes:
    return json.dumps(parts, ensure_ascii=True, separators=(",", ":")).encode("ascii")


def scope_key(target: OtpTarget) -> bytes:
    return sha256(_encode("safra/email-otp/scope/v1", *_target_parts(target))).digest()


def otp_digest(
    secret: bytes, challenge_id: UUID, target: OtpTarget, code: str
) -> bytes:
    return digest(
        secret,
        _encode(
            "safra/email-otp/code/v1", str(challenge_id), *_target_parts(target), code
        ),
        "sha256",
    )


def key_tag(secret: bytes) -> bytes:
    return digest(secret, b"safra/email-otp/key-tag/v1", "sha256")[:16]


def rate_key(secret: bytes, operation: str, scope: str, identity: str) -> bytes:
    return digest(
        secret, _encode("safra/email-otp/rate/v1", operation, scope, identity), "sha256"
    )


def generate_code() -> str:
    return f"{secrets.randbelow(1_000_000):06d}"
