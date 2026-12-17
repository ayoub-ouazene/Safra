"""Verify Firebase Auth ID tokens for the Google provider."""

import json
import logging
from dataclasses import dataclass
from threading import Lock

import firebase_admin
from firebase_admin import auth, credentials
from firebase_admin.exceptions import FirebaseError

from app.core.config import get_settings
from app.core.errors import AppError
from app.modules.email.service import normalize_email_address


logger = logging.getLogger(__name__)
_app_lock = Lock()


@dataclass(frozen=True)
class GoogleIdentity:
    uid: str
    email: str

    @property
    def authoritative_email(self) -> bool:
        # Firebase ID tokens do not establish the Google OIDC hosted-domain claim.
        return self.email.endswith("@gmail.com")


def _firebase_app() -> firebase_admin.App:
    with _app_lock:
        try:
            return firebase_admin.get_app("safra-auth")
        except ValueError:
            return _initialize_firebase_app()


def _initialize_firebase_app() -> firebase_admin.App:
    raw = get_settings().firebase_service_account_json
    if not raw:
        raise AppError(
            "GOOGLE_AUTH_UNAVAILABLE",
            "Google sign-in is temporarily unavailable.",
            status_code=503,
        )
    try:
        service_account = json.loads(raw)
        if (
            not isinstance(service_account, dict)
            or service_account.get("type") != "service_account"
        ):
            raise ValueError("Invalid service account")
        return firebase_admin.initialize_app(
            credentials.Certificate(service_account), name="safra-auth"
        )
    except (ValueError, KeyError, TypeError) as exc:
        raise AppError(
            "GOOGLE_AUTH_UNAVAILABLE",
            "Google sign-in is temporarily unavailable.",
            status_code=503,
        ) from exc


def verify_google_token(id_token: str) -> GoogleIdentity:
    try:
        claims = auth.verify_id_token(
            id_token,
            app=_firebase_app(),
            check_revoked=True,
            clock_skew_seconds=30,
        )
    except AppError:
        raise
    except auth.ExpiredIdTokenError as exc:
        raise AppError(
            "INVALID_GOOGLE_TOKEN",
            "Google sign-in expired. Please try again.",
            status_code=401,
        ) from exc
    except (
        auth.RevokedIdTokenError,
        auth.UserDisabledError,
        auth.UserNotFoundError,
    ) as exc:
        raise AppError(
            "INVALID_GOOGLE_TOKEN", "Choose your Google account again.", status_code=401
        ) from exc
    except auth.CertificateFetchError as exc:
        logger.warning("Firebase certificate fetch failed: %s", type(exc).__name__)
        raise AppError(
            "GOOGLE_AUTH_UNAVAILABLE",
            "Google sign-in is temporarily unavailable.",
            status_code=503,
        ) from exc
    except (auth.InvalidIdTokenError, ValueError) as exc:
        reason = "clock" if "used too early" in str(exc).lower() else type(exc).__name__
        logger.warning("Firebase ID token rejected: %s", reason)
        raise AppError(
            "INVALID_GOOGLE_TOKEN",
            "Google sign-in could not be completed.",
            status_code=401,
        ) from exc
    except FirebaseError as exc:
        logger.warning("Firebase Auth verification failed: %s", type(exc).__name__)
        raise AppError(
            "GOOGLE_AUTH_UNAVAILABLE",
            "Google sign-in is temporarily unavailable.",
            status_code=503,
        ) from exc
    firebase = claims.get("firebase")
    provider = firebase.get("sign_in_provider") if isinstance(firebase, dict) else None
    email = claims.get("email")
    uid = claims.get("uid")
    if (
        provider != "google.com"
        or claims.get("email_verified") is not True
        or not isinstance(email, str)
        or not isinstance(uid, str)
    ):
        raise AppError(
            "INVALID_GOOGLE_TOKEN",
            "A verified Google account is required.",
            status_code=401,
        )
    normalized_email = normalize_email_address(email.strip().lower())
    if not uid.strip() or len(uid) > 128 or not normalized_email:
        raise AppError(
            "INVALID_GOOGLE_TOKEN",
            "A verified Google account is required.",
            status_code=401,
        )
    return GoogleIdentity(uid=uid, email=normalized_email)
