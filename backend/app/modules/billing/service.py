"""Chargily Pay test checkouts and server-owned agency entitlements."""

import calendar
import hashlib
import hmac
from datetime import datetime, timezone
from urllib.parse import urlsplit
from uuid import UUID, uuid4

import httpx
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import AppError
from app.db.models import AgencyPlanCheckout, AgencyProfile, Notification
from app.modules.notifications.enqueue import add_notification

_API_BASE = "https://pay.chargily.net/test/api/v2"
_CHECKOUT_HOSTS = {"pay.chargily.dz", "pay.chargily.net"}


def _now() -> datetime:
    return datetime.now(timezone.utc)


def _utc(value: datetime) -> datetime:
    return value.replace(tzinfo=timezone.utc) if value.tzinfo is None else value.astimezone(timezone.utc)


def _add_period(start: datetime, period: str) -> datetime:
    months = 1 if period == "monthly" else 12
    month_index = start.year * 12 + start.month - 1 + months
    year, month_index = divmod(month_index, 12)
    month = month_index + 1
    return start.replace(year=year, month=month, day=min(start.day, calendar.monthrange(year, month)[1]))


def _secret() -> str:
    value = get_settings().chargily_secret_key
    key = value.get_secret_value().strip() if value else ""
    if not key.startswith("test_sk_"):
        raise AppError("BILLING_NOT_CONFIGURED", "Chargily Pay Test Mode is not configured.", status_code=503)
    return key


def _amount(period: str) -> int | None:
    settings = get_settings()
    return settings.chargily_pro_monthly_amount_dzd if period == "monthly" else settings.chargily_pro_yearly_amount_dzd


def _return_origin() -> str:
    origin = get_settings().chargily_return_origin.rstrip("/")
    parts = urlsplit(origin)
    if parts.scheme != "https" or not parts.hostname or parts.path or parts.query or parts.fragment or parts.username:
        raise AppError("BILLING_NOT_CONFIGURED", "The payment return address is invalid.", status_code=503)
    return origin


def _api(method: str, path: str, *, payload: dict | None = None) -> dict:
    try:
        with httpx.Client(timeout=15) as client:
            response = client.request(
                method, f"{_API_BASE}{path}", json=payload,
                headers={"Authorization": f"Bearer {_secret()}", "Accept": "application/json"},
            )
        response.raise_for_status()
        value = response.json()
        if not isinstance(value, dict):
            raise ValueError("Unexpected Chargily response")
        return value
    except (httpx.HTTPError, ValueError) as exc:
        raise AppError("BILLING_PROVIDER_UNAVAILABLE", "Could not connect to Chargily Pay. Try again.", status_code=502) from exc


def _agency(db: Session, owner_user_id: UUID, *, lock: bool = False) -> AgencyProfile:
    query = select(AgencyProfile).where(AgencyProfile.owner_user_id == owner_user_id)
    agency = db.scalar(query.with_for_update().execution_options(populate_existing=True) if lock else query)
    if agency is None:
        raise AppError("PROFILE_NOT_FOUND", "Agency profile was not found.", status_code=404)
    return agency


def _expire(db: Session, agency: AgencyProfile, now: datetime) -> bool:
    if agency.plan_tier != "pro" or agency.plan_expires_at is None or _utc(agency.plan_expires_at) > now:
        return False
    agency.plan_tier = "simple"
    agency.updated_at = now
    add_notification(db, Notification(
        id=uuid4(), recipient_user_id=agency.owner_user_id,
        notification_type="agency_plan_expired", title="Safra Pro has ended",
        body="Your Pro period has ended. Your agency is now on the Simple plan.",
        data_json={"plan": "simple"}, created_at=now,
    ))
    return True


def expire_agency_plans(db: Session) -> int:
    now = _now()
    agencies = list(db.scalars(select(AgencyProfile).where(
        AgencyProfile.plan_tier == "pro", AgencyProfile.plan_expires_at <= now,
    ).with_for_update(skip_locked=True)))
    changed = sum(_expire(db, agency, now) for agency in agencies)
    if changed:
        db.commit()
    return changed


def ensure_current_plan(db: Session, agency: AgencyProfile) -> AgencyProfile:
    now = _now()
    if agency.plan_tier != "pro" or agency.plan_expires_at is None or _utc(agency.plan_expires_at) > now:
        return agency
    db.refresh(agency, with_for_update=True)
    if _expire(db, agency, now):
        db.commit()
    return agency


def status(db: Session, owner_user_id: UUID) -> dict:
    agency = _agency(db, owner_user_id, lock=True)
    ensure_current_plan(db, agency)
    latest = db.scalar(select(AgencyPlanCheckout).where(
        AgencyPlanCheckout.agency_id == agency.id,
    ).order_by(AgencyPlanCheckout.created_at.desc()).limit(1))
    return {
        "plan": agency.plan_tier,
        "expires_at": agency.plan_expires_at if agency.plan_tier == "pro" else None,
        "monthly_amount_dzd": _amount("monthly"),
        "yearly_amount_dzd": _amount("yearly"),
        "checkout_status": latest.status if latest else None,
        "checkout_period": latest.period if latest else None,
        "checkout_id": latest.chargily_checkout_id if latest else None,
        "configured": bool(get_settings().chargily_secret_key and get_settings().chargily_secret_key.get_secret_value().startswith("test_sk_") and (_amount("monthly") or _amount("yearly"))),
    }


def create_checkout(db: Session, owner_user_id: UUID, period: str, locale: str) -> dict:
    if period not in {"monthly", "yearly"}:
        raise AppError("INVALID_BILLING_PERIOD", "Choose monthly or yearly.", status_code=422)
    amount = _amount(period)
    if amount is None:
        raise AppError("BILLING_PRICE_NOT_CONFIGURED", "The Pro price is not set yet.", status_code=503)
    _secret()
    agency = _agency(db, owner_user_id, lock=True)
    ensure_current_plan(db, agency)
    # Chargily can expire a hosted payment page while our local attempt still
    # says pending. Always create a fresh checkout for an explicit new tap.
    attempt_id = uuid4()
    origin = _return_origin()
    payload = {
        "amount": amount, "currency": "dzd",
        "success_url": f"{origin}/billing/return?result=success",
        "failure_url": f"{origin}/billing/return?result=failed",
        "description": f"Safra Pro {period}",
        "locale": locale if locale in {"en", "fr", "ar"} else "en",
        "metadata": {"attempt_id": str(attempt_id), "agency_id": str(agency.id), "period": period},
    }
    webhook_url = get_settings().chargily_webhook_url.strip()
    if webhook_url:
        parts = urlsplit(webhook_url)
        if parts.scheme != "https" or not parts.hostname or parts.username:
            raise AppError("BILLING_NOT_CONFIGURED", "The webhook address is invalid.", status_code=503)
        payload["webhook_endpoint"] = webhook_url
    checkout = _api("POST", "/checkouts", payload=payload)
    checkout_id = checkout.get("id")
    checkout_url = checkout.get("checkout_url")
    parts = urlsplit(checkout_url) if isinstance(checkout_url, str) else None
    if not isinstance(checkout_id, str) or not checkout_id or parts is None or parts.scheme != "https" or parts.hostname not in _CHECKOUT_HOSTS:
        raise AppError("BILLING_PROVIDER_UNAVAILABLE", "Chargily Pay returned an invalid checkout.", status_code=502)
    db.add(AgencyPlanCheckout(
        id=attempt_id, agency_id=agency.id, chargily_checkout_id=checkout_id,
        checkout_url=checkout_url, amount_dzd=amount, period=period, status="pending",
    ))
    db.commit()
    return {"checkout_id": checkout_id, "checkout_url": checkout_url}


def _apply_checkout(db: Session, attempt: AgencyPlanCheckout, checkout: dict) -> bool:
    attempt = db.scalar(select(AgencyPlanCheckout).where(
        AgencyPlanCheckout.id == attempt.id,
    ).with_for_update().execution_options(populate_existing=True))
    if attempt is None or checkout.get("id") != attempt.chargily_checkout_id:
        return False
    metadata = checkout.get("metadata")
    if not isinstance(metadata, dict) or metadata.get("attempt_id") != str(attempt.id):
        return False
    if checkout.get("livemode") not in (False, "false") or checkout.get("amount") != attempt.amount_dzd or checkout.get("currency") != "dzd":
        return False
    state = checkout.get("status")
    if state == "paid":
        if attempt.status == "paid":
            return True
        agency = db.scalar(select(AgencyProfile).where(AgencyProfile.id == attempt.agency_id).with_for_update().execution_options(populate_existing=True))
        if agency is None:
            return False
        now = _now()
        base = max(now, _utc(agency.plan_expires_at)) if agency.plan_tier == "pro" and agency.plan_expires_at else now
        agency.plan_tier = "pro"
        agency.plan_expires_at = _add_period(base, attempt.period)
        agency.updated_at = now
        attempt.status = "paid"
        attempt.paid_at = now
        return True
    if state in {"failed", "canceled", "cancelled", "expired"} and attempt.status == "pending":
        attempt.status = "failed"
    return False


def reconcile(db: Session, owner_user_id: UUID) -> dict:
    agency = _agency(db, owner_user_id)
    pending = list(db.scalars(select(AgencyPlanCheckout).where(
        AgencyPlanCheckout.agency_id == agency.id, AgencyPlanCheckout.status == "pending",
        AgencyPlanCheckout.chargily_checkout_id.is_not(None),
    ).order_by(AgencyPlanCheckout.created_at.desc()).limit(10)))
    for attempt in pending:
        checkout = _api("GET", f"/checkouts/{attempt.chargily_checkout_id}")
        _apply_checkout(db, attempt, checkout)
        db.commit()
    return status(db, owner_user_id)


def receive_webhook(db: Session, raw: bytes, signature: str | None) -> None:
    expected = hmac.new(_secret().encode(), raw, hashlib.sha256).hexdigest()
    if not signature or not hmac.compare_digest(signature, expected):
        raise AppError("INVALID_BILLING_SIGNATURE", "Invalid payment notification.", status_code=403)
    try:
        import json
        event = json.loads(raw)
    except (ValueError, UnicodeDecodeError) as exc:
        raise AppError("INVALID_BILLING_EVENT", "Invalid payment notification.", status_code=400) from exc
    if not isinstance(event, dict) or event.get("type") not in {"checkout.paid", "checkout.failed", "checkout.canceled"}:
        return
    checkout = event.get("data")
    if not isinstance(checkout, dict) or not isinstance(checkout.get("id"), str):
        return
    if event.get("livemode") not in (False, "false"):
        return
    attempt = db.scalar(select(AgencyPlanCheckout).where(
        AgencyPlanCheckout.chargily_checkout_id == checkout["id"],
    ))
    if attempt is None:
        return
    # Webhook payloads may omit currency and checkout-level livemode. Retrieve
    # the complete provider record before granting a paid entitlement.
    verified_checkout = _api("GET", f"/checkouts/{attempt.chargily_checkout_id}")
    _apply_checkout(db, attempt, verified_checkout)
    db.commit()
