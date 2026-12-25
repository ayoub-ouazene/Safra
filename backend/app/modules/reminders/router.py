from uuid import UUID
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from app.core.dependencies import get_current_user
from app.db.models import User
from app.db.session import get_db
from app.modules.reminders import service
from app.modules.reminders.schemas import FeatureUsed, Locale, PreferencesPatch, ReminderAction

router = APIRouter(tags=["reminders"])


@router.get("/reminders/catalog")
def catalog(locale: Locale = "en", db: Session = Depends(get_db)):
    return service.public_catalog(db, locale)


@router.get("/me/reminders/preferences")
def preferences(user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    result = service.preferences_json(service.preference(db, user))
    db.commit()
    return result


@router.patch("/me/reminders/preferences")
def update_preferences(payload: PreferencesPatch, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return service.save_preferences(db, user, payload)


@router.post("/me/reminders/claim")
def claim(locale: Locale = "en", preview_only: bool = False, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return service.claim_next(db, user, locale, preview_only=preview_only)


@router.post("/me/reminders/{delivery_id}/events")
def event(delivery_id: UUID, payload: ReminderAction, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return service.record_event(db, user, delivery_id, payload.event)


@router.post("/me/reminders/features")
def feature(payload: FeatureUsed, user: User = Depends(get_current_user), db: Session = Depends(get_db)):
    return service.feature_used(db, user, payload.feature)
