from uuid import UUID

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.core.dependencies import require_account_type
from app.db.models import User
from app.db.session import get_db
from app.modules.forms.schemas import AgencyFormResponse, FormDraftUpdate, FormResponse
from app.modules.forms.service import RegistrationFormService

router = APIRouter(tags=["registration-forms"])


@router.get("/agency/trips/{trip_id}/registration-form", response_model=AgencyFormResponse)
def get_agency_form(
    trip_id: UUID,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
):
    return RegistrationFormService(db).get_agency_form(user.id, trip_id)


@router.put("/agency/trips/{trip_id}/registration-form/draft", response_model=AgencyFormResponse)
def save_form_draft(
    trip_id: UUID,
    payload: FormDraftUpdate,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
):
    return RegistrationFormService(db).save_draft(user.id, trip_id, payload)


@router.post("/agency/trips/{trip_id}/registration-form/publish", response_model=AgencyFormResponse)
def publish_form_draft(
    trip_id: UUID,
    expected_revision: str | None = None,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
):
    return RegistrationFormService(db).publish_draft(user.id, trip_id, expected_revision)


@router.get("/trips/{trip_id}/registration-form", response_model=FormResponse)
def get_public_form(trip_id: UUID, db: Session = Depends(get_db)):
    return RegistrationFormService(db).get_public_form(trip_id)
