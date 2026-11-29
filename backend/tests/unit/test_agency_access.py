from datetime import UTC, datetime, timedelta
from secrets import token_urlsafe
from uuid import uuid4

import jwt
import pytest
from test_auth_api import client as client  # noqa: PLC0414 - re-export the pytest fixture

from app.core.config import get_settings


@pytest.mark.parametrize("use_header", [False, True])
def test_protected_routes_require_bearer_even_with_obsolete_dev_settings(
    client, monkeypatch, use_header
):
    key = token_urlsafe(24)
    monkeypatch.setenv("ENVIRONMENT", "development")
    monkeypatch.setenv("DEV_AUTH_BYPASS_ENABLED", "true")
    monkeypatch.setenv("DEV_AUTH_BYPASS_KEY", key)
    monkeypatch.setenv("DEV_AUTH_BYPASS_REQUIRE_HEADER", "false")
    get_settings.cache_clear()
    headers = {"X-Safra-Dev-Auth": key} if use_header else {}
    for path in (
        "/agency/me",
        "/agency/trips",
        "/me/notifications",
        f"/files/{uuid4()}/access",
    ):
        response = client.get(f"/api/v1{path}", headers=headers)
        assert response.status_code == 401, path
        assert response.json()["error"]["code"] == "AUTH_REQUIRED"


def test_expired_access_token_is_rejected_before_agency_access(client):
    settings = get_settings()
    token = jwt.encode(
        {"sub": str(uuid4()), "exp": datetime.now(UTC) - timedelta(minutes=1)},
        settings.secret_key,
        algorithm=settings.access_token_algorithm,
    )
    response = client.get(
        "/api/v1/agency/me", headers={"Authorization": f"Bearer {token}"}
    )
    assert response.status_code == 401
    assert response.json()["error"]["code"] == "INVALID_ACCESS_TOKEN"
