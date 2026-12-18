"""Opt-in physical Android recovery test against the disposable loopback cluster."""

import argparse
import json
import os
import re
import secrets
import sys
import warnings
from datetime import UTC, date, datetime
from getpass import GetPassWarning, getpass
from pathlib import Path
from uuid import uuid4

import httpx
import psycopg
from alembic import command
from alembic.config import Config
from app.core.config import Settings
from app.core.security import hash_password
from app.modules.email.schemas import EmailContent
from app.modules.email.service import (
    BrevoEmailService,
    EmailAcceptance,
    EmailDeliveryError,
    EmailErrorCode,
    normalize_email_address,
)
from pydantic import SecretStr
from sqlalchemy import URL, select, update

BACKEND = Path(__file__).resolve().parents[1]
REPO = BACKEND.parent
MANUAL_KIT = BACKEND / "secrets/safra-23-phase1-manual"
SCRATCH = BACKEND / "secrets/safra-23-phase3"
HOST = "127.0.0.1"
POSTGRES_PORT = 55484
API_PORT = 8005
DATABASE = "safra_reset_app_links_stage"
PRODUCTION_ORIGIN = "https://safra-travel-dz.vercel.app"
_DNS_LABEL = r"[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?"


class FixtureMailer(BrevoEmailService):
    """Keep live test delivery limited to confirmed fixture mailboxes."""

    def __init__(self, settings: Settings, allowed: set[str]) -> None:
        super().__init__(settings)
        self.allowed = allowed

    async def send(
        self,
        *,
        recipient_email: str,
        content: EmailContent,
        recipient_name: str | None = None,
    ) -> EmailAcceptance:
        if normalize_email_address(recipient_email) not in self.allowed:
            raise EmailDeliveryError(EmailErrorCode.INVALID_RECIPIENT)
        return await super().send(
            recipient_email=recipient_email,
            content=content,
            recipient_name=recipient_name,
        )


def verify_staging_origin(raw: str) -> str:
    origin = raw.removesuffix("/")
    if origin == PRODUCTION_ORIGIN or not re.fullmatch(
        rf"https://{_DNS_LABEL}(?:\.{_DNS_LABEL})*\.[a-z]{{2,63}}", origin
    ):
        raise SystemExit(
            "Supply a separate public HTTPS staging origin with no port or path."
        )
    expected = json.loads(
        (REPO / "web/public/.well-known/assetlinks.json").read_text(encoding="utf-8")
    )
    try:
        response = httpx.get(
            f"{origin}/.well-known/assetlinks.json", timeout=10, follow_redirects=False
        )
        content_type = response.headers.get("Content-Type", "").split(";", 1)[0].lower()
        valid = (
            response.status_code == 200
            and content_type.strip() == "application/json"
            and response.json() == expected
        )
    except (httpx.HTTPError, ValueError):
        valid = False
    if not valid:
        raise SystemExit(
            "Staging must serve the release association as public HTTP 200 JSON without a redirect."
        )
    return origin


def fixture_mailbox(label: str, *, optional: bool = False) -> str:
    raw = input(label).strip().lower()
    if optional and not raw:
        return ""
    normalized = normalize_email_address(raw)
    if normalized is None:
        raise SystemExit("Enter a valid mailbox you control.")
    return normalized


def read_secret(prompt: str) -> str:
    with warnings.catch_warnings():
        warnings.simplefilter("error", GetPassWarning)
        try:
            return getpass(prompt)
        except GetPassWarning:
            raise SystemExit("Run live staging interactively in a terminal that can hide input.") from None


def prepare_database() -> str:
    if not (MANUAL_KIT / "postgres-password").is_file():
        raise SystemExit("Start the existing SAFRA-23 Phase 1 loopback kit first.")
    password = (MANUAL_KIT / "postgres-password").read_text(encoding="ascii").strip()
    # libpq client environment variables must not select another address or service.
    for name in list(os.environ):
        if name.upper().startswith("PG"):
            os.environ.pop(name)
    with psycopg.connect(
        host=HOST,
        hostaddr=HOST,
        port=POSTGRES_PORT,
        dbname="postgres",
        user="postgres",
        password=password,
        sslmode="disable",
        connect_timeout=3,
        autocommit=True,
    ) as connection:
        location = connection.execute(
            "SELECT host(inet_server_addr()), inet_server_port(), current_setting('data_directory')"
        ).fetchone()
        if location is None or (
            location[0],
            location[1],
            Path(location[2]).resolve(),
        ) != (HOST, POSTGRES_PORT, (MANUAL_KIT / "postgres").resolve()):
            raise SystemExit(
                "The database server is not the SAFRA-23 disposable cluster."
            )
        exists = connection.execute(
            "SELECT 1 FROM pg_database WHERE datname = %s", (DATABASE,)
        ).fetchone()
        if exists is None:
            connection.execute("CREATE DATABASE safra_reset_app_links_stage")
    return URL.create(
        "postgresql+psycopg",
        username="postgres",
        password=password,
        host=HOST,
        port=POSTGRES_PORT,
        database=DATABASE,
        query={"sslmode": "disable"},
    ).render_as_string(hide_password=False)


def firebase_test_credentials(path: Path | None) -> str:
    if path is None:
        return ""
    try:
        raw = path.read_text(encoding="utf-8-sig")
        project = json.loads(raw)["project_id"]
        config = json.loads(
            (REPO / "mobile/android/app/google-services.json").read_text(
                encoding="utf-8-sig"
            )
        )
        if project and project == config["project_info"]["project_id"]:
            return raw
    except (OSError, ValueError, KeyError, TypeError):
        pass
    raise SystemExit(
        "The Firebase test account must match the configured Android Firebase project."
    )


def seed_accounts(fixtures: dict[str, tuple[str, str]]) -> None:
    from app.db.models import AgencyProfile, TravelerProfile, User, UserSession
    from app.db.models_password_reset import PasswordResetToken
    from app.db.session import SessionLocal

    with SessionLocal.begin() as db:
        for role, (email, password) in fixtures.items():
            user = db.scalar(select(User).where(User.email == email).with_for_update())
            now = datetime.now(UTC)
            if user is not None:
                if user.account_type != role:
                    raise SystemExit(
                        "A fixture address already belongs to a different staging role."
                    )
                user.email_verified_at = now
                user.account_status = "active"
                user.deleted_at = None
                user.password_hash = hash_password(password)
                user.password_session_version = uuid4()
                db.execute(
                    update(UserSession)
                    .where(
                        UserSession.user_id == user.id, UserSession.revoked_at.is_(None)
                    )
                    .values(revoked_at=now)
                )
                db.execute(
                    update(PasswordResetToken)
                    .where(
                        PasswordResetToken.user_id == user.id,
                        PasswordResetToken.consumed_at.is_(None),
                    )
                    .values(consumed_at=now)
                )
                continue
            user = User(
                account_type=role,
                email=email,
                email_verified_at=now,
                password_hash=hash_password(password),
                account_status="active",
            )
            db.add(user)
            db.flush()
            if role == "traveler":
                db.add(
                    TravelerProfile(
                        user_id=user.id,
                        full_name="SAFRA-23 Test Traveler",
                        date_of_birth=date(1995, 6, 18),
                        home_wilaya_code="16",
                    )
                )
            else:
                db.add(
                    AgencyProfile(
                        owner_user_id=user.id,
                        agency_name="SAFRA-23 Test Agency",
                        contact_email=email,
                        contact_phone_e164="+213555230042",
                        wilaya_code="16",
                        verification_status="verified",
                        verified_at=now,
                    )
                )


def serve_stage(
    origin: str,
    fixtures: dict[str, tuple[str, str]],
    otp_mailbox: str,
    brevo_key: str,
    sender: str,
    firebase: str,
) -> None:
    import uvicorn

    database_url = prepare_database()
    SCRATCH.mkdir(parents=True, exist_ok=True)
    os.chdir(SCRATCH)
    os.environ.update(
        {
            "DATABASE_URL": database_url,
            "MIGRATION_DATABASE_URL": database_url,
            "API_V1_PREFIX": "/api/v1",
            "ENVIRONMENT": "development",
            "SECRET_KEY": secrets.token_urlsafe(48),
            "EMAIL_OTP_SECRET": secrets.token_urlsafe(48),
            "PASSWORD_RESET_WEBSITE_ORIGIN": origin,
            "BREVO_API_KEY": "",
            "BREVO_SENDER_EMAIL": "",
            "BREVO_SENDER_NAME": "",
            "CLOUDINARY_CLOUD_NAME": "",
            "CLOUDINARY_API_KEY": "",
            "CLOUDINARY_API_SECRET": "",
            "FIREBASE_SERVICE_ACCOUNT_JSON": firebase,
            "CRON_SECRET": "",
        }
    )
    command.upgrade(Config(str(BACKEND / "alembic.ini")), "head")

    from app.core.config import get_settings
    from app.db.session import SessionLocal
    from app.main import app
    from app.modules.auth.password_reset import PasswordResetService
    from app.modules.auth.registration import RegistrationService
    from app.modules.auth.router import (
        get_password_reset_service,
        get_registration_service,
    )
    from app.modules.email_otp.service import EmailOtpService

    seed_accounts(fixtures)
    settings = get_settings().model_copy(
        update={
            "brevo_api_key": SecretStr(brevo_key),
            "brevo_sender_email": sender,
            "brevo_sender_name": "Safra (test)",
        }
    )
    reset_mailer = FixtureMailer(settings, {email for email, _ in fixtures.values()})
    reset_mailer.validate_configuration()
    otp_mailer = FixtureMailer(settings, {otp_mailbox} if otp_mailbox else set())
    reset = PasswordResetService(settings, SessionLocal, mailer=reset_mailer)
    registration = RegistrationService(
        settings,
        SessionLocal,
        otp=EmailOtpService(settings, SessionLocal, mailer=otp_mailer),
    )
    app.dependency_overrides[get_password_reset_service] = lambda: reset
    app.dependency_overrides[get_registration_service] = lambda: registration
    print(
        f"Safra recovery staging is using {HOST}:{POSTGRES_PORT}/{DATABASE} and {origin}."
    )
    uvicorn.run(app, host=HOST, port=API_PORT, access_log=False, proxy_headers=False)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--origin", required=True, help="Public HTTPS staging website origin"
    )
    parser.add_argument(
        "--verify-only", action="store_true", help="Check HTTPS association only"
    )
    parser.add_argument(
        "--firebase-test-account",
        type=Path,
        help="Optional local Firebase test credential file",
    )
    args = parser.parse_args()
    origin = verify_staging_origin(args.origin)
    print(f"Verified staging association at {origin}/.well-known/assetlinks.json.")
    if args.verify_only:
        return
    if not sys.stdin.isatty():
        raise SystemExit("Run live staging interactively from PowerShell.")
    traveler = fixture_mailbox("Traveler test mailbox you control: ")
    agency = fixture_mailbox("Agency test mailbox you control: ")
    otp = fixture_mailbox(
        "Optional separate OTP registration mailbox you control (Enter to skip): ",
        optional=True,
    )
    if traveler == agency or otp in (traveler, agency):
        raise SystemExit(
            "Use a distinct address for each fixture and OTP registration."
        )
    print(
        "Only requests made after startup can send live Brevo mail to the listed fixture addresses."
    )
    if (
        input(
            "Type ENABLE STAGING EMAIL to confirm these mailboxes and live delivery: "
        )
        != "ENABLE STAGING EMAIL"
    ):
        raise SystemExit("Live delivery was not enabled.")

    password = read_secret("Starting password for both test fixtures (6–128 characters): ")
    if not 6 <= len(password) <= 128:
        raise SystemExit("Use a test password of 6–128 characters.")
    sender = fixture_mailbox("Brevo verified sender address: ")
    brevo_key = read_secret("Brevo test API key: ")
    if not brevo_key:
        raise SystemExit("A Brevo test API key is required.")
    serve_stage(
        origin,
        {"traveler": (traveler, password), "agency_owner": (agency, password)},
        otp,
        brevo_key,
        sender,
        firebase_test_credentials(args.firebase_test_account),
    )


if __name__ == "__main__":
    main()
