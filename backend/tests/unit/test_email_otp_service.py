import asyncio
import json
import logging
import traceback
from datetime import UTC, datetime, timedelta
from uuid import uuid4

import httpx
import pytest
from app.core.config import Settings
from app.db.models_email_otp import EmailOtpChallenge, EmailOtpRateBucket
from app.modules.email.service import (
    BrevoEmailService,
    EmailAcceptance,
    EmailDeliveryError,
    EmailErrorCode,
)
from app.modules.email_otp import security, service
from app.modules.email_otp.contracts import (
    DeliveryState,
    EmailOtpError,
    OtpContext,
    OtpContextKind,
    OtpErrorCode,
    OtpPurpose,
    OtpTarget,
)
from app.modules.email_otp.service import EmailOtpService
from pydantic import SecretStr
from sqlalchemy import create_engine, event, select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import sessionmaker

FAKE_OTP_SECRET = "unit.A8dfxGJIunw32mRszZoYZw44Ve69"
TARGET = OtpTarget("recipient@example.com", OtpPurpose.REGISTRATION)


class Clock:
    now = datetime(2026, 12, 17, 12, 4, tzinfo=UTC)

    def __call__(self):
        return self.now

    def advance(self, seconds):
        self.now += timedelta(seconds=seconds)


class Mailer:
    def __init__(self):
        self.messages = []
        self.configuration_error = False
        self.failure = None

    def validate_configuration(self):
        if self.configuration_error:
            raise EmailDeliveryError(EmailErrorCode.CONFIGURATION)

    async def send(self, *, recipient_email, content):
        self.messages.append((recipient_email, content))
        if self.failure is not None:
            raise EmailDeliveryError(self.failure)
        return EmailAcceptance("<test@example.com>")

    @property
    def code(self):
        return self.messages[-1][1].text_content.split("\n\n")[3]


@pytest.fixture
def setup_otp(tmp_path):
    engine = create_engine(f"sqlite:///{(tmp_path / 'otp.db').as_posix()}")
    EmailOtpChallenge.__table__.create(engine)
    EmailOtpRateBucket.__table__.create(engine)
    sessions = sessionmaker(engine)
    settings = Settings(
        _env_file=None,
        database_url="sqlite://",
        secret_key="jwt-test",
        email_otp_secret=SecretStr(FAKE_OTP_SECRET),
    )
    yield settings, sessions, Mailer(), Clock()
    engine.dispose()


def _service(setup_otp, **changes):
    settings, sessions, mailer, clock = setup_otp
    return EmailOtpService(
        settings.model_copy(update=changes), sessions, mailer=mailer, clock=clock
    )


def _expect(code, action, *args, **kwargs):
    with pytest.raises(EmailOtpError) as raised:
        action(*args, **kwargs)
    assert raised.value.code == code
    return raised.value


def _wrong(code):
    return f"{(int(code) + 1) % 1_000_000:06d}"


@pytest.mark.parametrize(
    ("number", "expected"), [(0, "000000"), (493, "000493"), (999999, "999999")]
)
def test_uses_secure_random_full_six_digit_range(monkeypatch, number, expected):
    def randbelow(upper):
        assert upper == 1_000_000
        return number

    monkeypatch.setattr(security.secrets, "randbelow", randbelow)
    assert security.generate_code() == expected


def test_issued_code_is_bound_by_hmac_consumed_once_and_never_persisted(
    setup_otp, monkeypatch, caplog
):
    settings, sessions, mailer, clock = setup_otp
    monkeypatch.setattr(service, "generate_code", lambda: "002467")
    otp = _service(setup_otp)
    with caplog.at_level(logging.DEBUG):
        receipt = asyncio.run(
            otp.issue(
                OtpTarget(" Recipient@EXAMPLE.com ", TARGET.purpose), locale="ar-DZ"
            )
        )
        assert receipt.delivery_state == DeliveryState.ACCEPTED
        assert receipt.expires_at == clock.now + timedelta(minutes=10)
        assert receipt.resend_after == clock.now + timedelta(seconds=60)
        assert mailer.messages[0][0] == TARGET.email
        assert '<html lang="ar" dir="rtl">' in mailer.messages[0][1].html_content
        with sessions() as db:
            challenge = db.get(EmailOtpChallenge, receipt.challenge_id)
            expected = security.otp_digest(
                FAKE_OTP_SECRET.encode(), receipt.challenge_id, TARGET, "002467"
            )
            assert len(challenge.digest) == 32 and challenge.digest == expected
            persisted = vars(challenge).values()
            assert all(
                "002467" not in str(value) and FAKE_OTP_SECRET not in str(value)
                for value in persisted
            )

        comparisons = []
        real_compare = service.compare_digest

        def compare(left, right):
            comparisons.append((left, right))
            return real_compare(left, right)

        monkeypatch.setattr(service, "compare_digest", compare)
        result = otp.verify(str(receipt.challenge_id), TARGET, mailer.code)
        assert result.target.email == TARGET.email and result.verified_at == clock.now
        assert (expected, expected) in comparisons
        error = _expect(
            OtpErrorCode.CONSUMED, otp.verify, receipt.challenge_id, TARGET, mailer.code
        )
    diagnostics = (
        caplog.text + repr(result) + repr(receipt) + repr(settings) + repr(error)
    )
    for sensitive in ("002467", TARGET.email, FAKE_OTP_SECRET):
        assert sensitive not in diagnostics
    assert "email_otp_secret" not in settings.model_dump()


def test_hmac_changes_with_every_bound_input():
    secret = FAKE_OTP_SECRET.encode()
    challenge_id = uuid4()
    first = OtpTarget(
        TARGET.email,
        OtpPurpose.REGISTRATION,
        OtpContext(OtpContextKind.REGISTRATION, uuid4()),
    )
    changed_targets = [
        OtpTarget(
            first.email,
            OtpPurpose.EMAIL_CHANGE,
            OtpContext(OtpContextKind.ACCOUNT, first.context.id),
        ),
        OtpTarget("different@example.com", first.purpose, first.context),
        OtpTarget(first.email, first.purpose, OtpContext(first.context.kind, uuid4())),
        TARGET,
    ]
    original = security.otp_digest(secret, challenge_id, first, "001023")
    assert original != security.otp_digest(secret, uuid4(), first, "001023")
    assert original != security.otp_digest(secret, challenge_id, first, "001024")
    assert all(
        original != security.otp_digest(secret, challenge_id, target, "001023")
        for target in changed_targets
    )


def test_otp_uses_phase_one_brevo_mailer_and_template(setup_otp, monkeypatch):
    settings, sessions, _, clock = setup_otp
    monkeypatch.setattr(service, "generate_code", lambda: "007616")
    settings = settings.model_copy(
        update={
            "brevo_api_key": SecretStr("test-brevo-key"),
            "brevo_sender_email": "sender@example.com",
            "brevo_sender_name": "Safra",
        }
    )
    calls = []

    def accept(request):
        calls.append(json.loads(request.content))
        return httpx.Response(201, json={"messageId": "<mock@relay.example.com>"})

    mailer = BrevoEmailService(settings, transport=httpx.MockTransport(accept))
    otp = EmailOtpService(settings, sessions, mailer=mailer, clock=clock)
    receipt = asyncio.run(otp.issue(TARGET, locale="fr"))
    assert len(calls) == 1
    assert calls[0]["subject"] == "Vérifiez votre adresse e-mail"
    assert calls[0]["to"] == [{"email": TARGET.email}]
    assert ">007616</strong>" in calls[0]["htmlContent"]
    assert "\n\n007616\n\n" in calls[0]["textContent"]
    assert (
        otp.verify(receipt.challenge_id, TARGET, "007616").target.email == TARGET.email
    )


def test_incorrect_code_commits_and_cannot_be_reset_by_resending(setup_otp):
    _, sessions, mailer, clock = setup_otp
    otp = _service(setup_otp, email_otp_max_attempts=3)
    initial = asyncio.run(otp.issue(TARGET))
    for bad_code in (_wrong(mailer.code), "١٢٣٤٥٦"):
        _expect(
            OtpErrorCode.INVALID_CODE,
            otp.verify,
            initial.challenge_id,
            TARGET,
            bad_code,
        )
    with sessions() as db:
        assert db.get(EmailOtpChallenge, initial.challenge_id).failed_attempts == 2
    clock.advance(60)
    replacement = asyncio.run(otp.resend(initial.challenge_id, TARGET))
    assert replacement.expires_at == initial.expires_at
    _expect(
        OtpErrorCode.ATTEMPTS_EXHAUSTED,
        otp.verify,
        replacement.challenge_id,
        TARGET,
        _wrong(mailer.code),
    )
    _expect(
        OtpErrorCode.ATTEMPTS_EXHAUSTED,
        otp.verify,
        replacement.challenge_id,
        TARGET,
        mailer.code,
    )
    clock.advance(60)
    _expect(
        OtpErrorCode.ATTEMPTS_EXHAUSTED,
        lambda: asyncio.run(otp.resend(replacement.challenge_id, TARGET)),
    )
    _expect(OtpErrorCode.ACTIVE, lambda: asyncio.run(otp.issue(TARGET)))
    with sessions() as db:
        assert db.get(EmailOtpChallenge, replacement.challenge_id).failed_attempts == 3


def test_expiration_at_boundary_and_no_lifetime_extension(setup_otp):
    _, _, mailer, clock = setup_otp
    otp = _service(setup_otp)
    initial = asyncio.run(otp.issue(TARGET))
    clock.advance(540)
    replacement = asyncio.run(otp.resend(initial.challenge_id, TARGET))
    assert initial.expires_at == replacement.expires_at
    assert "expires in 1 minute" in mailer.messages[-1][1].text_content
    clock.advance(60)
    _expect(
        OtpErrorCode.EXPIRED, otp.verify, replacement.challenge_id, TARGET, mailer.code
    )
    _expect(
        OtpErrorCode.EXPIRED,
        lambda: asyncio.run(otp.resend(replacement.challenge_id, TARGET)),
    )
    fresh = asyncio.run(otp.issue(TARGET))
    clock.advance(599)
    assert (
        otp.verify(fresh.challenge_id, TARGET, mailer.code).challenge_id
        == fresh.challenge_id
    )


def test_wrong_target_and_untrusted_context_cannot_verify_or_resend(setup_otp):
    _, sessions, mailer, clock = setup_otp
    otp = _service(setup_otp)
    context = OtpContext(OtpContextKind.REGISTRATION, uuid4())
    target = OtpTarget(TARGET.email, TARGET.purpose, context)
    receipt = asyncio.run(otp.issue(target))
    clock.advance(60)
    for mismatch in (
        OtpTarget("somebody@example.com", target.purpose, context),
        OtpTarget(target.email, target.purpose, OtpContext(context.kind, uuid4())),
        OtpTarget(
            target.email,
            OtpPurpose.EMAIL_CHANGE,
            OtpContext(OtpContextKind.ACCOUNT, context.id),
        ),
        TARGET,
    ):
        _expect(
            OtpErrorCode.INVALID_CHALLENGE,
            otp.verify,
            receipt.challenge_id,
            mismatch,
            mailer.code,
        )
        _expect(
            OtpErrorCode.INVALID_CHALLENGE,
            asyncio.run,
            otp.resend(receipt.challenge_id, mismatch),
        )
    _expect(
        OtpErrorCode.INVALID_CHALLENGE, otp.verify, "not-a-uuid", target, mailer.code
    )
    _expect(
        OtpErrorCode.INVALID_REQUEST,
        lambda: asyncio.run(
            otp.issue(OtpTarget(target.email, OtpPurpose.EMAIL_CHANGE, context))
        ),
    )
    _expect(
        OtpErrorCode.INVALID_REQUEST,
        lambda: asyncio.run(otp.issue(TARGET, trusted_ip="unknown")),
    )
    with sessions() as db:
        assert db.get(EmailOtpChallenge, receipt.challenge_id).failed_attempts == 0


def test_resend_waits_for_cooldown_and_excludes_all_codes_in_the_lineage(
    setup_otp, monkeypatch
):
    _, _, mailer, clock = setup_otp
    codes = iter(["000001", "000001", "000002", "000001", "000002", "000003"])
    monkeypatch.setattr(service, "generate_code", lambda: next(codes))
    otp = _service(setup_otp)
    initial = asyncio.run(otp.issue(TARGET))
    clock.advance(59)
    error = _expect(
        OtpErrorCode.COOLDOWN,
        lambda: asyncio.run(otp.resend(initial.challenge_id, TARGET)),
    )
    assert error.retry_after_seconds == 1
    clock.advance(1)
    first = asyncio.run(otp.resend(initial.challenge_id, TARGET))
    assert mailer.code == "000002"
    clock.advance(60)
    second = asyncio.run(otp.resend(first.challenge_id, TARGET))
    assert mailer.code == "000003"
    for stale in (initial, first):
        _expect(
            OtpErrorCode.INVALIDATED, otp.verify, stale.challenge_id, TARGET, "000001"
        )
    _expect(
        OtpErrorCode.INVALID_CODE, otp.verify, second.challenge_id, TARGET, "000001"
    )
    assert (
        otp.verify(second.challenge_id, TARGET, mailer.code).challenge_id
        == second.challenge_id
    )


@pytest.mark.parametrize("scope", ["email", "context", "ip", "global"])
def test_issuance_limits_persist_across_service_instances_and_reset_at_boundary(
    setup_otp, scope
):
    _, _, _, clock = setup_otp
    other = OtpTarget("other@example.com", OtpPurpose.REGISTRATION)
    first = TARGET
    second = other
    ip = None
    changes = {}
    if scope == "email":
        changes["email_otp_issue_limit_per_hour"] = 1
        second = OtpTarget(
            "RECIPIENT@example.com",
            TARGET.purpose,
            OtpContext(OtpContextKind.REGISTRATION, uuid4()),
        )
    elif scope == "context":
        changes["email_otp_issue_limit_per_hour"] = 1
        account = OtpContext(OtpContextKind.ACCOUNT, uuid4())
        first = OtpTarget(TARGET.email, OtpPurpose.EMAIL_CHANGE, account)
        second = OtpTarget(other.email, OtpPurpose.EMAIL_CHANGE, account)
    elif scope == "ip":
        changes["email_otp_issue_ip_limit_per_hour"] = 1
        ip = "192.0.2.10"
    else:
        changes["email_otp_issue_global_limit_per_day"] = 1

    asyncio.run(_service(setup_otp, **changes).issue(first, trusted_ip=ip))
    otp = _service(setup_otp, **changes)
    retry_ip = "::ffff:192.0.2.10" if ip else None
    error = _expect(
        OtpErrorCode.RATE_LIMITED,
        lambda: asyncio.run(otp.issue(second, trusted_ip=retry_ip)),
    )
    expected_retry = 43_200 - 240 if scope == "global" else 3_600 - 240
    assert error.retry_after_seconds == expected_retry
    clock.advance(expected_retry)
    assert (
        asyncio.run(otp.issue(second, trusted_ip=ip)).delivery_state
        == DeliveryState.ACCEPTED
    )


def test_verification_limits_across_fresh_challenges_and_ips(setup_otp):
    _, _, mailer, _ = setup_otp
    otp = _service(
        setup_otp,
        email_otp_failure_limit_per_hour=1,
        email_otp_failure_ip_limit_per_hour=1,
    )
    current = asyncio.run(otp.issue(TARGET))
    _expect(
        OtpErrorCode.INVALID_CODE,
        otp.verify,
        current.challenge_id,
        TARGET,
        _wrong(mailer.code),
        trusted_ip="192.0.2.2",
    )
    new_target = OtpTarget(
        TARGET.email, TARGET.purpose, OtpContext(OtpContextKind.REGISTRATION, uuid4())
    )
    new = asyncio.run(otp.issue(new_target))
    _expect(
        OtpErrorCode.RATE_LIMITED, otp.verify, new.challenge_id, new_target, mailer.code
    )
    another_target = OtpTarget("other@example.com", TARGET.purpose)
    another = asyncio.run(otp.issue(another_target))
    _expect(
        OtpErrorCode.RATE_LIMITED,
        otp.verify,
        another.challenge_id,
        another_target,
        mailer.code,
        trusted_ip="192.0.2.2",
    )


@pytest.mark.parametrize(
    ("provider_error", "expected_error", "state"),
    [
        (
            EmailErrorCode.CONFIGURATION,
            OtpErrorCode.DELIVERY_FAILED,
            DeliveryState.FAILED,
        ),
        (
            EmailErrorCode.PROVIDER_REJECTED,
            OtpErrorCode.DELIVERY_FAILED,
            DeliveryState.FAILED,
        ),
        (
            EmailErrorCode.PROVIDER_AUTH,
            OtpErrorCode.DELIVERY_FAILED,
            DeliveryState.FAILED,
        ),
        (
            EmailErrorCode.RATE_LIMITED,
            OtpErrorCode.DELIVERY_FAILED,
            DeliveryState.FAILED,
        ),
        (
            EmailErrorCode.TIMEOUT,
            OtpErrorCode.DELIVERY_UNCERTAIN,
            DeliveryState.UNCERTAIN,
        ),
        (
            EmailErrorCode.NETWORK,
            OtpErrorCode.DELIVERY_UNCERTAIN,
            DeliveryState.UNCERTAIN,
        ),
        (
            EmailErrorCode.PROVIDER_UNAVAILABLE,
            OtpErrorCode.DELIVERY_UNCERTAIN,
            DeliveryState.UNCERTAIN,
        ),
        (
            EmailErrorCode.INVALID_RESPONSE,
            OtpErrorCode.DELIVERY_UNCERTAIN,
            DeliveryState.UNCERTAIN,
        ),
    ],
)
def test_delivery_outcomes_use_persistent_attempts(
    setup_otp, provider_error, expected_error, state
):
    _, sessions, mailer, _ = setup_otp
    mailer.failure = provider_error
    otp = _service(setup_otp)
    error = _expect(expected_error, lambda: asyncio.run(otp.issue(TARGET)))
    assert error.__context__ is None
    assert error.receipt.delivery_state == state
    assert len(mailer.messages) == 1
    _expect(
        OtpErrorCode.COOLDOWN,
        lambda: asyncio.run(otp.resend(error.receipt.challenge_id, TARGET)),
    )
    with sessions() as db:
        assert (
            db.get(EmailOtpChallenge, error.receipt.challenge_id).delivery_state
            == state
        )
        assert (
            len(
                db.scalars(
                    select(EmailOtpRateBucket).where(EmailOtpRateBucket.hits == 1)
                ).all()
            )
            == 2
        )
    if state == DeliveryState.UNCERTAIN:
        assert (
            otp.verify(error.receipt.challenge_id, TARGET, mailer.code).target.email
            == TARGET.email
        )
    else:
        _expect(
            OtpErrorCode.INVALID_CHALLENGE,
            otp.verify,
            error.receipt.challenge_id,
            TARGET,
            mailer.code,
        )


def test_delayed_acceptance_cannot_reactivate_superseded_pending_challenge(
    setup_otp, monkeypatch
):
    _, sessions, mailer, clock = setup_otp
    otp = _service(setup_otp)
    send = mailer.send

    async def scenario():
        pending = asyncio.Event()
        release = asyncio.Event()

        async def delayed_send(**kwargs):
            pending.set()
            await release.wait()
            return await send(**kwargs)

        monkeypatch.setattr(mailer, "send", delayed_send)
        slow = asyncio.create_task(otp.issue(TARGET))
        await asyncio.wait_for(pending.wait(), timeout=5)
        with sessions() as db:
            previous = db.scalar(select(EmailOtpChallenge))
            assert previous.delivery_state == DeliveryState.PENDING
        _expect(
            OtpErrorCode.INVALID_CHALLENGE, otp.verify, previous.id, TARGET, "123456"
        )
        clock.advance(60)
        monkeypatch.setattr(mailer, "send", send)
        replacement = await otp.resend(previous.id, TARGET)
        replacement_code = mailer.code
        release.set()
        with pytest.raises(EmailOtpError) as raised:
            await asyncio.wait_for(slow, timeout=5)
        assert raised.value.code == OtpErrorCode.INVALIDATED
        _expect(OtpErrorCode.INVALIDATED, otp.verify, previous.id, TARGET, mailer.code)
        assert (
            otp.verify(replacement.challenge_id, TARGET, replacement_code).target.email
            == TARGET.email
        )

    asyncio.run(scenario())


def test_failed_replacement_does_not_restore_original_challenge(setup_otp):
    _, _, mailer, clock = setup_otp
    otp = _service(setup_otp, email_otp_issue_limit_per_hour=2)
    original = asyncio.run(otp.issue(TARGET))
    original_code = mailer.code
    clock.advance(60)
    mailer.failure = EmailErrorCode.PROVIDER_REJECTED
    error = _expect(
        OtpErrorCode.DELIVERY_FAILED,
        lambda: asyncio.run(otp.resend(original.challenge_id, TARGET)),
    )
    _expect(
        OtpErrorCode.INVALIDATED,
        otp.verify,
        original.challenge_id,
        TARGET,
        original_code,
    )
    _expect(
        OtpErrorCode.INVALID_CHALLENGE,
        otp.verify,
        error.receipt.challenge_id,
        TARGET,
        mailer.code,
    )
    clock.advance(60)
    _expect(
        OtpErrorCode.RATE_LIMITED,
        lambda: asyncio.run(otp.resend(error.receipt.challenge_id, TARGET)),
    )


def test_database_failure_rolls_back_supersession_and_quota(setup_otp, caplog):
    _, sessions, mailer, clock = setup_otp
    otp = _service(setup_otp)
    original = asyncio.run(otp.issue(TARGET))
    clock.advance(60)

    def reject(*args):
        raise IntegrityError(
            "synthetic statement", {"private": mailer.code}, Exception(FAKE_OTP_SECRET)
        )

    event.listen(EmailOtpChallenge, "before_insert", reject)
    try:
        with caplog.at_level(logging.DEBUG):
            error = _expect(
                OtpErrorCode.PERSISTENCE,
                lambda: asyncio.run(otp.resend(original.challenge_id, TARGET)),
            )
        assert error.__context__ is None
        diagnostics = "".join(traceback.format_exception(error)) + caplog.text
        assert FAKE_OTP_SECRET not in diagnostics and mailer.code not in diagnostics
    finally:
        event.remove(EmailOtpChallenge, "before_insert", reject)
    with sessions() as db:
        row = db.get(EmailOtpChallenge, original.challenge_id)
        assert row.superseded_at is None
        assert sorted(db.scalars(select(EmailOtpRateBucket.hits)).all()) == [1, 1]
    assert len(mailer.messages) == 1
    assert (
        otp.verify(original.challenge_id, TARGET, mailer.code).target.email
        == TARGET.email
    )


def test_consume_and_callback_share_rollback_and_commit(setup_otp):
    _, sessions, mailer, _ = setup_otp
    otp = _service(setup_otp)
    receipt = asyncio.run(otp.issue(TARGET))

    def check_consumption(db, result):
        assert db.get(EmailOtpChallenge, result.challenge_id).consumed_at is not None

    def reject(db, result):
        check_consumption(db, result)
        raise RuntimeError("application change failed")

    with pytest.raises(RuntimeError, match="application change failed"):
        otp.verify(receipt.challenge_id, TARGET, mailer.code, on_verified=reject)
    with sessions() as db:
        assert db.get(EmailOtpChallenge, receipt.challenge_id).consumed_at is None
    otp.verify(receipt.challenge_id, TARGET, mailer.code, on_verified=check_consumption)
    _expect(
        OtpErrorCode.CONSUMED, otp.verify, receipt.challenge_id, TARGET, mailer.code
    )


@pytest.mark.parametrize(
    "settings",
    [
        {"email_otp_secret": None},
        {"email_otp_secret": SecretStr("x" * 32)},
        {"email_otp_secret": SecretStr("too-short")},
        {"secret_key": FAKE_OTP_SECRET},
        {"brevo_api_key": SecretStr(FAKE_OTP_SECRET)},
        {"email_otp_expiry_minutes": "oops"},
        {"email_otp_expiry_minutes": "30"},
        {"email_otp_resend_cooldown_seconds": 0},
        {"email_otp_resend_cooldown_seconds": 600},
        {"email_otp_max_attempts": 0},
        {"email_otp_issue_global_limit_per_day": -1},
    ],
)
def test_otp_configuration_validated_on_use(setup_otp, settings):
    _, sessions, mailer, _ = setup_otp
    otp = _service(setup_otp, **settings)
    _expect(OtpErrorCode.CONFIGURATION, lambda: asyncio.run(otp.issue(TARGET)))
    _expect(OtpErrorCode.CONFIGURATION, otp.verify, uuid4(), TARGET, "000000")
    with sessions() as db:
        assert db.scalars(select(EmailOtpChallenge)).first() is None
    assert not mailer.messages


def test_bad_env_value_does_not_prevent_settings_load(monkeypatch):
    monkeypatch.setenv("EMAIL_OTP_EXPIRY_MINUTES", "oops")
    settings = Settings(_env_file=None, database_url="sqlite://", secret_key="jwt-test")
    assert settings.email_otp_expiry_minutes == "oops"


def test_mail_configuration_required_to_issue_but_not_to_verify_and_rotation_invalidates(
    setup_otp,
):
    _, _, mailer, _ = setup_otp
    otp = _service(setup_otp)
    receipt = asyncio.run(otp.issue(TARGET))
    mailer.configuration_error = True
    _expect(OtpErrorCode.CONFIGURATION, lambda: asyncio.run(otp.issue(TARGET)))
    rotated = _service(
        setup_otp, email_otp_secret=SecretStr("another.24fa9LSpHYbTXJd715NxwzKg")
    )
    _expect(
        OtpErrorCode.INVALIDATED,
        rotated.verify,
        receipt.challenge_id,
        TARGET,
        mailer.code,
    )
    assert (
        otp.verify(receipt.challenge_id, TARGET, mailer.code).challenge_id
        == receipt.challenge_id
    )
