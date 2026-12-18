import asyncio

import httpx
import pytest
from app.core.config import Settings
from app.modules.email.schemas import EmailContent
from app.modules.email.service import (
    BrevoEmailService,
    EmailAcceptance,
    EmailDeliveryError,
)
from scripts.run_password_recovery_stage import FixtureMailer, verify_staging_origin

STAGE = "https://staging.example.org"


def test_staging_preflight_requires_a_direct_public_association(monkeypatch):
    import json

    from scripts.run_password_recovery_stage import REPO

    body = json.loads(
        (REPO / "web/public/.well-known/assetlinks.json").read_text(encoding="utf-8")
    )
    replies = iter(
        [
            httpx.Response(200, json=body),
            httpx.Response(302, headers={"location": "https://example.org"}),
            httpx.Response(200, json=[]),
            httpx.Response(200, json=body, headers={"Content-Type": "text/html"}),
        ]
    )

    def get(url, *, timeout, follow_redirects):
        assert url == f"{STAGE}/.well-known/assetlinks.json"
        assert timeout == 10
        assert not follow_redirects
        return next(replies)

    monkeypatch.setattr(httpx, "get", get)
    assert verify_staging_origin(f"{STAGE}/") == STAGE
    for _ in range(3):
        with pytest.raises(SystemExit, match="public HTTP 200 JSON"):
            verify_staging_origin(STAGE)
    for origin in (
        "https://safra-travel-dz.vercel.app",
        "http://staging.example.org",
        f"{STAGE}/reset-password",
    ):
        with pytest.raises(SystemExit, match="separate public HTTPS staging origin"):
            verify_staging_origin(origin)


def test_stage_mailer_calls_provider_only_for_allowed_fixtures(monkeypatch):
    seen = []

    async def send(_, *, recipient_email, content, recipient_name):
        seen.append(recipient_email)
        return EmailAcceptance("mock-receipt")

    monkeypatch.setattr(BrevoEmailService, "send", send)
    mailer = FixtureMailer(
        Settings(
            _env_file=None,
            database_url="postgresql+psycopg://unused",
            secret_key="test",
        ),
        {"owned@example.com"},
    )
    message = EmailContent(
        subject="Test", text_content="Fixture", html_content="<p>Fixture</p>"
    )
    with pytest.raises(EmailDeliveryError):
        asyncio.run(mailer.send(recipient_email="other@example.com", content=message))
    asyncio.run(mailer.send(recipient_email="owned@example.com", content=message))
    assert seen == ["owned@example.com"]
