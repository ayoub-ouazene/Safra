import asyncio
from dataclasses import dataclass, field
from enum import StrEnum

import httpx
from app.core.config import Settings
from app.modules.email.schemas import EmailContent
from email_validator import EmailNotValidError, validate_email

_SEND_URL = "https://api.brevo.com/v3/smtp/email"
_HTTP_TIMEOUT = httpx.Timeout(5.0, connect=3.0)
EMAIL_SEND_TIMEOUT_SECONDS = 10.0


class EmailErrorCode(StrEnum):
    CONFIGURATION = "EMAIL_CONFIGURATION_ERROR"
    INVALID_RECIPIENT = "EMAIL_INVALID_RECIPIENT"
    NETWORK = "EMAIL_NETWORK_ERROR"
    TIMEOUT = "EMAIL_TIMEOUT"
    PROVIDER_AUTH = "EMAIL_PROVIDER_AUTH_ERROR"
    RATE_LIMITED = "EMAIL_RATE_LIMITED"
    PROVIDER_REJECTED = "EMAIL_PROVIDER_REJECTED"
    PROVIDER_UNAVAILABLE = "EMAIL_PROVIDER_UNAVAILABLE"
    INVALID_RESPONSE = "EMAIL_INVALID_PROVIDER_RESPONSE"


_ERROR_MESSAGES = {
    EmailErrorCode.CONFIGURATION: (
        "Set a valid BREVO_API_KEY, BREVO_SENDER_EMAIL, and BREVO_SENDER_NAME to send email."
    ),
    EmailErrorCode.INVALID_RECIPIENT: "Provide a valid recipient email address and optional display name.",
    EmailErrorCode.NETWORK: "Could not communicate with the email provider.",
    EmailErrorCode.TIMEOUT: "The email provider request timed out.",
    EmailErrorCode.PROVIDER_AUTH: "The email provider denied access.",
    EmailErrorCode.RATE_LIMITED: "The email provider rate limit was reached.",
    EmailErrorCode.PROVIDER_REJECTED: "The email provider rejected the submission.",
    EmailErrorCode.PROVIDER_UNAVAILABLE: "The email provider is temporarily unavailable.",
    EmailErrorCode.INVALID_RESPONSE: "The email provider returned an unexpected response.",
}


class EmailDeliveryError(Exception):
    def __init__(
        self, code: EmailErrorCode, *, provider_status: int | None = None
    ) -> None:
        self.code = code
        self.provider_status = provider_status
        super().__init__(_ERROR_MESSAGES[code])


@dataclass(frozen=True)
class EmailAcceptance:
    """A receipt for provider acceptance of a submission."""

    message_id: str = field(repr=False)


def normalize_email_address(address: str) -> str | None:
    if not isinstance(address, str) or not address.isprintable():
        return None
    try:
        return validate_email(address.strip(), check_deliverability=False).normalized
    except EmailNotValidError:
        return None


def _read_message_id(response: httpx.Response) -> str | None:
    try:
        body = response.json()
    except (ValueError, RecursionError):
        return None
    message_id = body.get("messageId") if isinstance(body, dict) else None
    if isinstance(message_id, str) and message_id.isprintable() and message_id.strip():
        return message_id
    return None


class BrevoEmailService:
    """Submit transactional email one recipient at a time."""

    def __init__(
        self, settings: Settings, *, transport: httpx.AsyncBaseTransport | None = None
    ) -> None:
        self._settings = settings
        self._transport = transport

    def validate_configuration(self) -> None:
        self._credentials()

    def _credentials(self) -> tuple[str, str, str]:
        key = self._settings.brevo_api_key
        api_key = key.get_secret_value() if key is not None else ""
        sender_email = normalize_email_address(self._settings.brevo_sender_email)
        sender_name = self._settings.brevo_sender_name
        if (
            not api_key
            or not api_key.isascii()
            or not api_key.isprintable()
            or any(character.isspace() for character in api_key)
            or sender_email is None
            or not sender_name.strip()
            or not sender_name.isprintable()
        ):
            raise EmailDeliveryError(EmailErrorCode.CONFIGURATION)
        return api_key, sender_email, sender_name.strip()

    async def send(
        self,
        *,
        recipient_email: str,
        content: EmailContent,
        recipient_name: str | None = None,
    ) -> EmailAcceptance:
        api_key, sender_email, sender_name = self._credentials()
        address = normalize_email_address(recipient_email)
        if address is None or (
            recipient_name is not None
            and (
                not isinstance(recipient_name, str) or not recipient_name.isprintable()
            )
        ):
            raise EmailDeliveryError(EmailErrorCode.INVALID_RECIPIENT)
        recipient: dict[str, str | bool] = {"email": address}
        if recipient_name and recipient_name.strip():
            recipient["name"] = recipient_name.strip()
        if content.disable_tracking:
            recipient["contactPixelTrackingConsent"] = False
            recipient["removeTrackingPixel"] = True

        try:
            async with (
                asyncio.timeout(EMAIL_SEND_TIMEOUT_SECONDS),
                httpx.AsyncClient(
                    timeout=_HTTP_TIMEOUT,
                    transport=self._transport,
                    follow_redirects=False,
                ) as client,
            ):
                response = await client.post(
                    _SEND_URL,
                    headers={
                        "api-key": api_key,
                        "accept": "application/json",
                        "content-type": "application/json",
                    },
                    json={
                        "sender": {"email": sender_email, "name": sender_name},
                        "to": [recipient],
                        "subject": content.subject,
                        "htmlContent": content.html_content,
                        "textContent": content.text_content,
                    },
                )
        except (TimeoutError, httpx.TimeoutException):
            error_code = EmailErrorCode.TIMEOUT
        except httpx.DecodingError:
            error_code = EmailErrorCode.INVALID_RESPONSE
        except httpx.RequestError:
            error_code = EmailErrorCode.NETWORK
        else:
            return self._acceptance(response)
        # Transport exceptions can include private input. Keep them out of the service error chain.
        raise EmailDeliveryError(error_code)

    @staticmethod
    def _acceptance(response: httpx.Response) -> EmailAcceptance:
        status = response.status_code
        if status == 201:
            message_id = _read_message_id(response)
            if message_id is not None:
                return EmailAcceptance(message_id)
        if status in (401, 403):
            code = EmailErrorCode.PROVIDER_AUTH
        elif status == 429:
            code = EmailErrorCode.RATE_LIMITED
        elif 400 <= status < 500:
            code = EmailErrorCode.PROVIDER_REJECTED
        elif 500 <= status < 600:
            code = EmailErrorCode.PROVIDER_UNAVAILABLE
        else:
            code = EmailErrorCode.INVALID_RESPONSE
        raise EmailDeliveryError(code, provider_status=status)
