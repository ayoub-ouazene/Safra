from fastapi import APIRouter, Depends
from sqlalchemy import select
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.db.models_reminders import ReminderCampaignAudit
from app.modules.reminders import service
from app.modules.reminders.schemas import CampaignPatch, PreviewRequest, PreviewTarget

# Included only below the private admin router's authentication dependency.
router = APIRouter(prefix="/reminders")


@router.get("")
def campaigns(db: Session = Depends(get_db)):
    return service.admin_campaigns(db)


@router.get("/history")
def history(tests: bool = False, db: Session = Depends(get_db)):
    return service.recent_history(db, tests=tests)


@router.get("/audit")
def audit(db: Session = Depends(get_db)):
    return {"items": [{"campaign_id": r.campaign_id, "actor": r.actor, "changes": r.changes,
        "created_at": r.created_at} for r in db.scalars(select(ReminderCampaignAudit)
        .order_by(ReminderCampaignAudit.created_at.desc(), ReminderCampaignAudit.id).limit(60))]}


@router.patch("/{campaign_id}")
def update(campaign_id: str, payload: CampaignPatch, db: Session = Depends(get_db)):
    return service.update_campaign(db, campaign_id, payload)


@router.post("/preview")
def preview(payload: PreviewRequest, db: Session = Depends(get_db)):
    return service.create_preview(db, payload)


@router.post("/end-preview")
def end_preview(payload: PreviewTarget, db: Session = Depends(get_db)):
    return service.end_preview(db, payload.email, payload.actor)
