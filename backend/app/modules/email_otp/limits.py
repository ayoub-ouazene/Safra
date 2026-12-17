from collections.abc import Iterable
from datetime import datetime, timedelta
from hashlib import sha256
from ipaddress import IPv6Address, ip_address
from math import ceil

from app.db.models_email_otp import EmailOtpRateBucket
from app.modules.email_otp.contracts import EmailOtpError, OtpErrorCode, OtpTarget
from app.modules.email_otp.security import OtpPolicy, rate_key
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.dialects.sqlite import insert as sqlite_insert
from sqlalchemy.orm import Session

_GLOBAL_ISSUE_KEY = sha256(b"safra/email-otp/issue/global/v1").digest()


def remaining_seconds(until: datetime, now: datetime) -> int:
    return max(1, ceil((until - now).total_seconds()))


def normalize_ip(address: str | None) -> str | None:
    if address is None:
        return None
    if not isinstance(address, str) or "%" in address:
        raise EmailOtpError(OtpErrorCode.INVALID_REQUEST)
    try:
        ip = ip_address(address)
    except ValueError:
        ip = None
    if ip is None:
        raise EmailOtpError(OtpErrorCode.INVALID_REQUEST)
    if isinstance(ip, IPv6Address) and ip.ipv4_mapped is not None:
        return str(ip.ipv4_mapped)
    return str(ip)


def _bucket_specs(
    policy: OtpPolicy,
    target: OtpTarget,
    trusted_ip: str | None,
    now: datetime,
    *,
    issuance: bool,
) -> Iterable[tuple[bytes, datetime, int]]:
    hour_end = now.replace(minute=0, second=0, microsecond=0) + timedelta(hours=1)
    operation = "issue" if issuance else "failure"
    identity_limit = policy.issue_limit if issuance else policy.failure_limit
    ip_limit = policy.issue_ip_limit if issuance else policy.failure_ip_limit
    yield (
        rate_key(policy.secret, operation, "email", target.email),
        hour_end,
        identity_limit,
    )
    if target.context is not None:
        context = target.context
        yield (
            rate_key(policy.secret, operation, context.kind.value, str(context.id)),
            hour_end,
            identity_limit,
        )
    if trusted_ip is not None:
        yield rate_key(policy.secret, operation, "ip", trusted_ip), hour_end, ip_limit
    if issuance:
        day_end = now.replace(hour=0, minute=0, second=0, microsecond=0) + timedelta(
            days=1
        )
        yield _GLOBAL_ISSUE_KEY, day_end, policy.issue_global_limit


def lock_rate_buckets(
    db: Session,
    policy: OtpPolicy,
    target: OtpTarget,
    trusted_ip: str | None,
    now: datetime,
    *,
    issuance: bool,
) -> list[EmailOtpRateBucket]:
    return lock_buckets(
        db, _bucket_specs(policy, target, trusted_ip, now, issuance=issuance), now
    )


def lock_buckets(
    db: Session, specs: Iterable[tuple[bytes, datetime, int]], now: datetime
) -> list[EmailOtpRateBucket]:
    insert = pg_insert if db.get_bind().dialect.name == "postgresql" else sqlite_insert
    buckets = []
    # Every operation takes bucket locks in the same order across all challenge scopes.
    for key, window_end, limit in sorted(specs):
        statement = (
            insert(EmailOtpRateBucket)
            .values(key=key, window_ends_at=window_end, hits=0)
            .on_conflict_do_update(
                index_elements=[
                    EmailOtpRateBucket.key,
                    EmailOtpRateBucket.window_ends_at,
                ],
                set_={"hits": EmailOtpRateBucket.hits},
            )
            .returning(EmailOtpRateBucket)
        )
        bucket = db.scalars(statement).one()
        if bucket.hits >= limit:
            raise EmailOtpError(
                OtpErrorCode.RATE_LIMITED,
                retry_after_seconds=remaining_seconds(window_end, now),
            )
        buckets.append(bucket)
    return buckets
