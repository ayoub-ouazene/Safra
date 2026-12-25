from uuid import UUID
from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.core.dependencies import require_account_type
from app.db.models import User
from app.db.session import get_db
from app.modules.reports.schemas import AgencyReportCreate, AgencyReportReceipt
from app.modules.reports.service import submit_report

router = APIRouter(tags=["reports"])


@router.post("/agencies/{agency_id}/reports", response_model=AgencyReportReceipt, status_code=201)
def report_agency(agency_id: UUID, payload: AgencyReportCreate,
                  user: User = Depends(require_account_type("traveler")), db: Session = Depends(get_db)):
    return submit_report(db, user, agency_id, payload)
