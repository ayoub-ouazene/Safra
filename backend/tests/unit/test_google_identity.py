from types import SimpleNamespace

import pytest

from app.core.errors import AppError
from app.modules.auth import google_identity


def test_google_token_requires_verified_google_provider(monkeypatch):
    monkeypatch.setattr(google_identity, "_firebase_app", lambda: object())
    calls = []

    def verify(token, *, app, check_revoked, clock_skew_seconds):
        calls.append((token, check_revoked, clock_skew_seconds))
        return {
            "uid": "firebase-uid",
            "email": " Test@Example.com ",
            "email_verified": True,
            "firebase": {"sign_in_provider": "google.com"},
        }

    monkeypatch.setattr(google_identity.auth, "verify_id_token", verify)
    identity = google_identity.verify_google_token("verified-token")
    assert identity.email == "test@example.com"
    assert calls == [("verified-token", True, 30)]

    def invalid_provider(token, *, app, check_revoked, clock_skew_seconds):
        return {
            "uid": "firebase-uid",
            "email": "test@example.com",
            "email_verified": True,
            "firebase": {"sign_in_provider": "password"},
        }

    monkeypatch.setattr(google_identity.auth, "verify_id_token", invalid_provider)
    with pytest.raises(AppError) as error:
        google_identity.verify_google_token("verified-token")
    assert error.value.code == "INVALID_GOOGLE_TOKEN"


@pytest.mark.parametrize("value", ["null", "[]", '"service_account"', "{bad json"])
def test_malformed_firebase_configuration_returns_unavailable(monkeypatch, value):
    monkeypatch.setattr(
        google_identity,
        "get_settings",
        lambda: SimpleNamespace(firebase_service_account_json=value),
    )
    with pytest.raises(AppError) as error:
        google_identity._initialize_firebase_app()
    assert error.value.status_code == 503
