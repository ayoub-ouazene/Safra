from dataclasses import dataclass
from datetime import datetime
from enum import StrEnum
from uuid import UUID


class OtpPurpose(StrEnum):
    REGISTRATION = "registration"
    EMAIL_CHANGE = "email_change"


class OtpContextKind(StrEnum):
    REGISTRATION = "registration"
    ACCOUNT = "account"


@dataclass(frozen=True, repr=False)
class OtpContext:
    kind: OtpContextKind
    id: UUID


@dataclass(frozen=True, repr=False)
class OtpTarget:
    email: str
    purpose: OtpPurpose
    context: OtpContext | None = None


class DeliveryState(StrEnum):
    PENDING = "pending"
    ACCEPTED = "accepted"
    FAILED = "failed"
    UNCERTAIN = "uncertain"


@dataclass(frozen=True, repr=False)
class OtpReceipt:
    challenge_id: UUID
    expires_at: datetime
    resend_after: datetime
    delivery_state: DeliveryState


@dataclass(frozen=True, repr=False)
class VerifiedEmail:
    challenge_id: UUID
    target: OtpTarget
    verified_at: datetime


class OtpErrorCode(StrEnum):
    CONFIGURATION = "EMAIL_OTP_CONFIGURATION_ERROR"
    INVALID_REQUEST = "EMAIL_OTP_INVALID_REQUEST"
    INVALID_CHALLENGE = "EMAIL_OTP_INVALID_CHALLENGE"
    INVALID_CODE = "EMAIL_OTP_INVALID_CODE"
    EXPIRED = "EMAIL_OTP_EXPIRED"
    CONSUMED = "EMAIL_OTP_CONSUMED"
    INVALIDATED = "EMAIL_OTP_INVALIDATED"
    ACTIVE = "EMAIL_OTP_CHALLENGE_ACTIVE"
    ATTEMPTS_EXHAUSTED = "EMAIL_OTP_ATTEMPTS_EXHAUSTED"
    COOLDOWN = "EMAIL_OTP_RESEND_COOLDOWN"
    RATE_LIMITED = "EMAIL_OTP_RATE_LIMITED"
    DELIVERY_FAILED = "EMAIL_OTP_DELIVERY_FAILED"
    DELIVERY_UNCERTAIN = "EMAIL_OTP_DELIVERY_UNCERTAIN"
    PERSISTENCE = "EMAIL_OTP_PERSISTENCE_ERROR"


_MESSAGES = {
    OtpErrorCode.CONFIGURATION: "Email verification settings are missing or invalid.",
    OtpErrorCode.INVALID_REQUEST: "Email verification target or trusted request context is invalid.",
    OtpErrorCode.INVALID_CHALLENGE: "Email verification challenge is invalid or unavailable.",
    OtpErrorCode.INVALID_CODE: "Email verification code is incorrect or has an invalid format.",
    OtpErrorCode.EXPIRED: "Email verification challenge expired.",
    OtpErrorCode.CONSUMED: "Email verification challenge was already used.",
    OtpErrorCode.INVALIDATED: "Email verification challenge is no longer valid.",
    OtpErrorCode.ACTIVE: "An email verification challenge already exists for this request.",
    OtpErrorCode.ATTEMPTS_EXHAUSTED: "Email verification attempts are exhausted.",
    OtpErrorCode.COOLDOWN: "Wait before requesting another email verification code.",
    OtpErrorCode.RATE_LIMITED: "Email verification rate limit reached.",
    OtpErrorCode.DELIVERY_FAILED: "The email provider did not accept the verification message.",
    OtpErrorCode.DELIVERY_UNCERTAIN: "The email provider's acceptance could not be confirmed.",
    OtpErrorCode.PERSISTENCE: "Email verification storage is temporarily unavailable.",
}


class EmailOtpError(Exception):
    def __init__(
        self,
        code: OtpErrorCode,
        *,
        retry_after_seconds: int | None = None,
        receipt: OtpReceipt | None = None,
    ) -> None:
        self.code = code
        self.retry_after_seconds = retry_after_seconds
        self.receipt = receipt
        super().__init__(_MESSAGES[code])
