import asyncio
import json
import logging
import traceback

import httpx
import pytest
from app.core.config import Settings
from app.modules.email import service as email_service
from app.modules.email.schemas import EmailContent
from app.modules.email.service import (
    BrevoEmailService,
    EmailDeliveryError,
    EmailErrorCode,
)
from pydantic import SecretStr

API_KEY = "test-key-not-a-real-credential"
RECIPIENT = "private-recipient@example.com"
CONTENT = EmailContent(
    subject="Test message",
    html_content="<p>Your code is 098765</p>",
    text_content="Your code is 098765",
)


@pytest.fixture
def settings():
    return Settings(
        _env_file=None,
        database_url="sqlite://",
        secret_key="test-only",
        brevo_api_key=SecretStr(API_KEY),
        brevo_sender_email="verified-sender@example.com",
        brevo_sender_name="Safra",
    )


def test_settings_are_optional_and_load_through_dotenv(tmp_path, monkeypatch):
    for name in ("BREVO_API_KEY", "BREVO_SENDER_EMAIL", "BREVO_SENDER_NAME"):
        monkeypatch.delenv(name, raising=False)
    monkeypatch.chdir(tmp_path)
    app_settings = {"database_url": "sqlite://", "secret_key": "test-only"}
    assert Settings(**app_settings).brevo_api_key is None

    (tmp_path / ".env").write_text(
        f"BREVO_API_KEY={API_KEY}\n"
        "BREVO_SENDER_EMAIL=verified-sender@example.com\n"
        "BREVO_SENDER_NAME=Safra\n",
        encoding="utf-8",
    )
    configured = Settings(**app_settings)
    assert configured.brevo_api_key.get_secret_value() == API_KEY
    assert configured.brevo_sender_email == "verified-sender@example.com"
    assert configured.brevo_sender_name == "Safra"
    assert API_KEY not in repr(configured)
    assert "brevo_api_key" not in configured.model_dump()
    assert API_KEY not in configured.model_dump_json()


def _unexpected_request(request):
    pytest.fail("The service should validate input before making any HTTP request.")


@pytest.mark.parametrize("name", [None, "ليلى"])
def test_send_submits_one_transactional_email(settings, name):
    calls = 0

    def accept(request):
        nonlocal calls
        calls += 1
        assert request.method == "POST"
        assert str(request.url) == "https://api.brevo.com/v3/smtp/email"
        assert request.headers["api-key"] == API_KEY
        assert request.headers["accept"] == "application/json"
        assert request.headers["content-type"] == "application/json"
        assert request.extensions["timeout"] == {
            "connect": 3.0,
            "read": 5.0,
            "write": 5.0,
            "pool": 5.0,
        }
        expected_recipient = {"email": RECIPIENT}
        if name is not None:
            expected_recipient["name"] = name
        assert json.loads(request.content) == {
            "sender": {"email": "verified-sender@example.com", "name": "Safra"},
            "to": [expected_recipient],
            "subject": CONTENT.subject,
            "htmlContent": CONTENT.html_content,
            "textContent": CONTENT.text_content,
        }
        return httpx.Response(201, json={"messageId": "<accepted@relay.example.com>"})

    service = BrevoEmailService(settings, transport=httpx.MockTransport(accept))
    result = asyncio.run(
        service.send(recipient_email=RECIPIENT, recipient_name=name, content=CONTENT)
    )
    assert result.message_id == "<accepted@relay.example.com>"
    assert calls == 1


@pytest.mark.parametrize(
    ("field", "value"),
    [
        ("brevo_api_key", None),
        ("brevo_api_key", SecretStr("")),
        ("brevo_api_key", SecretStr("invalid\nkey")),
        ("brevo_sender_email", ""),
        ("brevo_sender_email", "invalid address"),
        ("brevo_sender_name", ""),
        ("brevo_sender_name", "   "),
    ],
)
def test_missing_or_invalid_configuration(settings, field, value):
    service = BrevoEmailService(
        settings.model_copy(update={field: value}),
        transport=httpx.MockTransport(_unexpected_request),
    )
    with pytest.raises(EmailDeliveryError) as raised:
        asyncio.run(service.send(recipient_email=RECIPIENT, content=CONTENT))
    assert raised.value.code is EmailErrorCode.CONFIGURATION
    assert "BREVO_API_KEY" in str(raised.value)


@pytest.mark.parametrize(
    ("address", "name"),
    [
        ("invalid-address", None),
        ("Name <private-recipient@example.com>", None),
        ("private-recipient@example.com\r\n", None),
        (RECIPIENT, "Name\nInjected"),
        (None, None),
        (RECIPIENT, 42),
    ],
)
def test_invalid_recipient_does_not_send(settings, address, name):
    service = BrevoEmailService(
        settings, transport=httpx.MockTransport(_unexpected_request)
    )
    with pytest.raises(EmailDeliveryError) as raised:
        asyncio.run(
            service.send(recipient_email=address, recipient_name=name, content=CONTENT)
        )
    assert raised.value.code is EmailErrorCode.INVALID_RECIPIENT
    assert str(address) not in str(raised.value)


@pytest.mark.parametrize(
    ("failure", "expected_code"),
    [
        (httpx.ReadTimeout, EmailErrorCode.TIMEOUT),
        (httpx.ConnectError, EmailErrorCode.NETWORK),
        (httpx.DecodingError, EmailErrorCode.INVALID_RESPONSE),
    ],
)
def test_transport_failure_is_sanitized_and_never_retried(
    settings, failure, expected_code, caplog
):
    calls = 0

    def fail(request):
        nonlocal calls
        calls += 1
        private_details = (
            f"{API_KEY} {RECIPIENT} {CONTENT.html_content} {CONTENT.text_content}"
        )
        raise failure(private_details, request=request)

    service = BrevoEmailService(settings, transport=httpx.MockTransport(fail))
    with caplog.at_level(logging.DEBUG), pytest.raises(EmailDeliveryError) as raised:
        asyncio.run(service.send(recipient_email=RECIPIENT, content=CONTENT))
    error = raised.value
    assert error.code is expected_code
    assert error.provider_status is None
    assert error.__context__ is None
    assert calls == 1
    diagnostics = "".join(traceback.format_exception(error)) + caplog.text
    for private in (
        API_KEY,
        RECIPIENT,
        "098765",
        CONTENT.html_content,
        CONTENT.text_content,
    ):
        assert private not in diagnostics
    assert "098765" not in repr(CONTENT)


def test_entire_request_has_a_deadline(settings, monkeypatch):
    async def stalled_request(request):
        await asyncio.Future()

    monkeypatch.setattr(email_service, "EMAIL_SEND_TIMEOUT_SECONDS", 0)
    service = BrevoEmailService(
        settings, transport=httpx.MockTransport(stalled_request)
    )
    with pytest.raises(EmailDeliveryError) as raised:
        asyncio.run(service.send(recipient_email=RECIPIENT, content=CONTENT))
    assert raised.value.code is EmailErrorCode.TIMEOUT


@pytest.mark.parametrize(
    ("status", "expected_code"),
    [
        (302, EmailErrorCode.INVALID_RESPONSE),
        (400, EmailErrorCode.PROVIDER_REJECTED),
        (401, EmailErrorCode.PROVIDER_AUTH),
        (403, EmailErrorCode.PROVIDER_AUTH),
        (429, EmailErrorCode.RATE_LIMITED),
        (503, EmailErrorCode.PROVIDER_UNAVAILABLE),
    ],
)
def test_provider_error_uses_status_and_ignores_body(
    settings, status, expected_code, caplog
):
    calls = 0

    def reject(request):
        nonlocal calls
        calls += 1
        return httpx.Response(
            status,
            headers={"location": "https://other.example.com/"},
            json={"message": f"{API_KEY} {RECIPIENT} {CONTENT.html_content}"},
        )

    service = BrevoEmailService(settings, transport=httpx.MockTransport(reject))
    with caplog.at_level(logging.DEBUG), pytest.raises(EmailDeliveryError) as raised:
        asyncio.run(service.send(recipient_email=RECIPIENT, content=CONTENT))
    assert raised.value.code is expected_code
    assert raised.value.provider_status == status
    assert calls == 1
    diagnostics = repr(raised.value) + caplog.text
    for private in (API_KEY, RECIPIENT, "098765", CONTENT.html_content):
        assert private not in diagnostics


@pytest.mark.parametrize(
    ("status", "body"),
    [
        (200, b'{"messageId":"<id@relay.example.com>"}'),
        (201, b"not JSON"),
        (201, b"\xff"),
        (201, b'["id"]'),
        (201, b"{}"),
        (201, b'{"messageId":42}'),
        (201, b'{"messageId":" "}'),
    ],
)
def test_unexpected_acceptance_response(settings, status, body):
    transport = httpx.MockTransport(
        lambda request: httpx.Response(status, content=body)
    )
    service = BrevoEmailService(settings, transport=transport)
    with pytest.raises(EmailDeliveryError) as raised:
        asyncio.run(service.send(recipient_email=RECIPIENT, content=CONTENT))
    assert raised.value.code is EmailErrorCode.INVALID_RESPONSE
    assert raised.value.provider_status == status
    assert raised.value.__context__ is None
