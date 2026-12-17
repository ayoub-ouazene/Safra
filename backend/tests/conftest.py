from dataclasses import dataclass

import pytest
from pydantic import SecretStr


class RegistrationMailbox:
    def __init__(self):
        self.messages = {}
        self.failure = None

    def validate_configuration(self):
        return None

    async def send(self, *, recipient_email, content):
        from app.modules.email.service import EmailAcceptance, EmailDeliveryError

        self.messages[recipient_email] = content
        if self.failure is not None:
            raise EmailDeliveryError(self.failure)
        return EmailAcceptance("<registration-test@example.com>")

    def code(self, email):
        from app.modules.email.service import normalize_email_address

        address = normalize_email_address(email.strip().lower())
        return self.messages[address].text_content.split("\n\n")[3]


@dataclass
class _RegistrationOverride:
    service: object
    mailbox: RegistrationMailbox

    def __call__(self):
        return self.service


def install_registration(app, factory, *, clock=None):
    from app.core.config import get_settings
    from app.db.models_email_otp import EmailOtpChallenge, EmailOtpRateBucket
    from app.db.models_registration import PendingRegistration
    from app.modules.auth.registration import RegistrationService
    from app.modules.auth.router import get_registration_service
    from app.modules.email_otp.service import EmailOtpService

    engine = factory.kw["bind"]
    if engine.dialect.name == "sqlite":
        for model in (PendingRegistration, EmailOtpChallenge, EmailOtpRateBucket):
            model.__table__.create(engine, checkfirst=True)
    settings = get_settings().model_copy(
        update={
            "email_otp_secret": SecretStr("otp-test-only.PT8de0rK6twc3rja6sQ"),
            "email_otp_issue_limit_per_hour": 5,
            "email_otp_issue_global_limit_per_day": 300,
            "email_otp_issue_ip_limit_per_hour": 20,
            "email_otp_failure_limit_per_hour": 5,
            "email_otp_expiry_minutes": 10,
            "email_otp_resend_cooldown_seconds": 60,
            "email_otp_max_attempts": 5,
        }
    )
    mailbox = RegistrationMailbox()
    time_args = {"clock": clock} if clock is not None else {}
    otp = EmailOtpService(settings, factory, mailer=mailbox, **time_args)
    service = RegistrationService(settings, factory, otp=otp, **time_args)
    app.dependency_overrides[get_registration_service] = _RegistrationOverride(
        service, mailbox
    )
    return mailbox


def register_verified(client, role, json):
    from app.modules.auth.router import get_registration_service

    started = client.post(f"/api/v1/auth/register/{role}", json=json)
    if started.status_code != 202:
        return started
    body = started.json()
    mailbox = client.app.dependency_overrides[get_registration_service].mailbox
    return client.post(
        f"/api/v1/auth/registrations/{body['registration_id']}/verify",
        headers={"Authorization": "Bearer " + body["continuation_token"]},
        json={
            "challenge_id": body["challenge"]["challenge_id"],
            "code": mailbox.code(json["email"]),
        },
    )


@pytest.fixture(autouse=True)
def isolate_firebase_dispatch(monkeypatch):
    # TestClient executes background jobs, which otherwise use the real outbox
    # even when the request's database dependency is overridden with SQLite.
    from app.modules.notifications import push_delivery

    monkeypatch.setattr(push_delivery, "_firebase_app", lambda: None)
