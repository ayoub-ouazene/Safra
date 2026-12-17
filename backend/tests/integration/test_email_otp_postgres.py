"""Concurrency checks for an explicitly configured disposable local PostgreSQL database."""

import asyncio
import os
from concurrent.futures import ThreadPoolExecutor
from datetime import UTC, datetime, timedelta
from threading import Barrier
from uuid import uuid4

import pytest
from app.core.config import Settings
from app.db.models_email_otp import EmailOtpChallenge, EmailOtpRateBucket
from app.modules.email.service import EmailAcceptance
from app.modules.email_otp.contracts import (
    DeliveryState,
    EmailOtpError,
    OtpErrorCode,
    OtpPurpose,
    OtpReceipt,
    OtpTarget,
    VerifiedEmail,
)
from app.modules.email_otp.service import EmailOtpService
from pydantic import SecretStr
from sqlalchemy import create_engine, func, select
from sqlalchemy.engine import make_url
from sqlalchemy.orm import sessionmaker
from sqlalchemy.schema import CreateSchema, DropSchema


@pytest.fixture
def postgres_otp():
    raw_url = os.getenv("SAFRA_OTP_TEST_POSTGRES_URL")
    if not raw_url:
        pytest.skip("Set SAFRA_OTP_TEST_POSTGRES_URL to a disposable local database")
    url = make_url(raw_url)
    if (
        url.drivername != "postgresql+psycopg"
        or url.host not in {"127.0.0.1", "::1", "localhost"}
        or not (url.database or "").startswith("safra_otp_test_")
        or url.query
    ):
        pytest.fail(
            "Use a loopback PostgreSQL URL and a database named safra_otp_test_*"
        )
    engine = create_engine(
        url, connect_args={"connect_timeout": 5}, hide_parameters=True
    )
    schema = f"otp_{uuid4().hex}"
    with engine.begin() as connection:
        connection.execute(CreateSchema(schema))
    try:
        isolated = engine.execution_options(schema_translate_map={None: schema})
        EmailOtpChallenge.__table__.create(isolated)
        EmailOtpRateBucket.__table__.create(isolated)
        yield sessionmaker(isolated)
    finally:
        with engine.begin() as connection:
            connection.execute(DropSchema(schema, cascade=True))
        engine.dispose()


class _Mailer:
    code: str

    def validate_configuration(self):
        return None

    async def send(self, *, recipient_email, content):
        self.code = content.text_content.split("\n\n")[3]
        return EmailAcceptance("<mock@relay.example.com>")


def _service(sessions, **settings):
    config = Settings(
        _env_file=None,
        database_url="sqlite://",
        secret_key="fake-jwt-key",
        email_otp_secret=SecretStr("only.for.tests.6d88871bb398bdedb3"),
        **settings,
    )
    mailer = _Mailer()
    now = [datetime(2026, 12, 17, 12, 15, tzinfo=UTC)]
    return (
        EmailOtpService(config, sessions, mailer=mailer, clock=lambda: now[0]),
        mailer,
        now,
    )


def _race(*actions):
    barrier = Barrier(len(actions), timeout=10)

    def run(action):
        barrier.wait()
        try:
            return action()
        except EmailOtpError as error:
            return error.code

    with ThreadPoolExecutor(max_workers=len(actions)) as executor:
        futures = [executor.submit(run, action) for action in actions]
        return [future.result(timeout=20) for future in futures]


def test_postgres_concurrent_issuance_has_one_current_challenge(postgres_otp):
    otp, _, _ = _service(postgres_otp)
    target = OtpTarget("first@example.com", OtpPurpose.REGISTRATION)

    def issue():
        return asyncio.run(otp.issue(target))

    results = _race(issue, issue, issue)
    assert sum(isinstance(result, OtpReceipt) for result in results) == 1
    assert results.count(OtpErrorCode.ACTIVE) == 2
    with postgres_otp() as db:
        assert db.scalar(select(func.count()).select_from(EmailOtpChallenge)) == 1
        assert sorted(db.scalars(select(EmailOtpRateBucket.hits)).all()) == [1, 1]


def test_postgres_global_quota_cannot_be_overspent_across_scopes(postgres_otp):
    otp, _, _ = _service(postgres_otp, email_otp_issue_global_limit_per_day=1)
    first = OtpTarget("first@example.com", OtpPurpose.REGISTRATION)
    second = OtpTarget("second@example.com", OtpPurpose.REGISTRATION)
    results = _race(
        lambda: asyncio.run(otp.issue(first)), lambda: asyncio.run(otp.issue(second))
    )
    assert sum(isinstance(result, OtpReceipt) for result in results) == 1
    assert results.count(OtpErrorCode.RATE_LIMITED) == 1


def test_postgres_concurrent_resends_supersede_the_original_once(postgres_otp):
    otp, _, now = _service(postgres_otp)
    target = OtpTarget("first@example.com", OtpPurpose.REGISTRATION)
    initial = asyncio.run(otp.issue(target))
    now[0] += timedelta(seconds=60)

    def resend():
        return asyncio.run(otp.resend(initial.challenge_id, target))

    results = _race(resend, resend)
    assert sum(isinstance(result, OtpReceipt) for result in results) == 1
    assert results.count(OtpErrorCode.INVALIDATED) == 1
    with postgres_otp() as db:
        original = db.get(EmailOtpChallenge, initial.challenge_id)
        assert original.superseded_at == now[0]
        assert (
            len(
                db.scalars(
                    select(EmailOtpChallenge).where(
                        EmailOtpChallenge.superseded_at.is_(None)
                    )
                ).all()
            )
            == 1
        )


def test_postgres_concurrent_correct_submissions_consume_once(postgres_otp):
    otp, mailer, _ = _service(postgres_otp)
    target = OtpTarget("first@example.com", OtpPurpose.REGISTRATION)
    receipt = asyncio.run(otp.issue(target))
    callbacks = []

    def verify():
        return otp.verify(
            receipt.challenge_id,
            target,
            mailer.code,
            on_verified=lambda db, result: callbacks.append(result),
        )

    results = _race(verify, verify, verify)
    assert (
        sum(isinstance(result, VerifiedEmail) for result in results)
        == len(callbacks)
        == 1
    )
    assert results.count(OtpErrorCode.CONSUMED) == 2


def test_postgres_concurrent_wrong_submissions_preserve_attempts(postgres_otp):
    otp, mailer, _ = _service(postgres_otp, email_otp_max_attempts=3)
    target = OtpTarget("first@example.com", OtpPurpose.REGISTRATION)
    receipt = asyncio.run(otp.issue(target))
    wrong = f"{(int(mailer.code) + 1) % 1_000_000:06}"

    def verify_wrong():
        return otp.verify(receipt.challenge_id, target, wrong)

    results = _race(verify_wrong, verify_wrong, verify_wrong, verify_wrong)
    assert results.count(OtpErrorCode.INVALID_CODE) == 2
    assert results.count(OtpErrorCode.ATTEMPTS_EXHAUSTED) == 2
    with postgres_otp() as db:
        assert db.get(EmailOtpChallenge, receipt.challenge_id).failed_attempts == 3
        assert sorted(db.scalars(select(EmailOtpRateBucket.hits)).all()) == [1, 1, 3]


def test_postgres_verify_and_resend_have_a_single_winner(postgres_otp):
    otp, mailer, now = _service(postgres_otp)
    target = OtpTarget("first@example.com", OtpPurpose.REGISTRATION)
    receipt = asyncio.run(otp.issue(target))
    original_code = mailer.code
    now[0] += timedelta(seconds=60)
    resent, verified = _race(
        lambda: asyncio.run(otp.resend(receipt.challenge_id, target)),
        lambda: otp.verify(receipt.challenge_id, target, original_code),
    )
    if isinstance(resent, OtpReceipt):
        assert verified == OtpErrorCode.INVALIDATED
    else:
        assert resent == OtpErrorCode.CONSUMED
        assert isinstance(verified, VerifiedEmail)


def test_postgres_delayed_provider_result_cannot_update_superseded_challenge(
    postgres_otp, monkeypatch
):
    otp, mailer, now = _service(postgres_otp)
    target = OtpTarget("first@example.com", OtpPurpose.REGISTRATION)
    original_send = mailer.send

    async def scenario():
        started = asyncio.Event()
        release = asyncio.Event()

        async def delayed_send(**kwargs):
            started.set()
            await release.wait()
            return await original_send(**kwargs)

        monkeypatch.setattr(mailer, "send", delayed_send)
        pending_delivery = asyncio.create_task(otp.issue(target))
        await asyncio.wait_for(started.wait(), timeout=5)
        with postgres_otp() as db:
            previous_id = db.scalar(select(EmailOtpChallenge.id))
        now[0] += timedelta(seconds=60)
        monkeypatch.setattr(mailer, "send", original_send)
        replacement = await otp.resend(previous_id, target)
        release.set()
        with pytest.raises(EmailOtpError) as raised:
            await asyncio.wait_for(pending_delivery, timeout=5)
        assert raised.value.code == OtpErrorCode.INVALIDATED
        with postgres_otp() as db:
            assert (
                db.get(EmailOtpChallenge, previous_id).delivery_state
                == DeliveryState.PENDING
            )
            assert db.get(EmailOtpChallenge, previous_id).superseded_at == now[0]
            assert (
                db.get(EmailOtpChallenge, replacement.challenge_id).delivery_state
                == DeliveryState.ACCEPTED
            )

    asyncio.run(scenario())
