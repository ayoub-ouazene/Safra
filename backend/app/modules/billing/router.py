from typing import Literal

from fastapi import APIRouter, Depends, Header, Request
from pydantic import BaseModel
from sqlalchemy.orm import Session

from app.core.dependencies import require_account_type
from app.db.models import User
from app.db.session import get_db
from app.modules.billing import service

router = APIRouter(tags=["agency billing"])


class CheckoutRequest(BaseModel):
    period: Literal["monthly", "yearly"]
    locale: Literal["en", "fr", "ar"] = "en"


@router.get("/agency/billing/status")
def billing_status(user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return service.status(db, user.id)


@router.post("/agency/billing/checkouts")
def start_checkout(data: CheckoutRequest, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return service.create_checkout(db, user.id, data.period, data.locale)


@router.post("/agency/billing/reconcile")
def refresh_checkout(user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)):
    return service.reconcile(db, user.id)


@router.post("/billing/chargily/webhook", include_in_schema=False)
async def chargily_webhook(request: Request, signature: str | None = Header(default=None), db: Session = Depends(get_db)):
    raw = await request.body()
    if len(raw) > 64 * 1024:
        from fastapi import HTTPException
        raise HTTPException(status_code=413)
    service.receive_webhook(db, raw, signature)
    return {"received": True}
