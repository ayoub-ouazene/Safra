from typing import Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.db.session import get_db
from app.modules.reports.schemas import AgencyReportReviewRequest
from app.modules.reports.service import list_reports, report_details, review_report

# Mounted only inside the admin router, with its server API-key dependency.
router = APIRouter(prefix="/agency-reports")


@router.get("")
def inbox(status: Literal["all", "open", "reviewing", "resolved", "dismissed"] = "all",
          q: str = Query(default="", max_length=120), limit: int = Query(default=20, ge=1, le=100),
          offset: int = Query(default=0, ge=0), db: Session = Depends(get_db)):
    return list_reports(db, status, q, limit, offset)


@router.get("/{report_id}")
def detail(report_id: UUID, db: Session = Depends(get_db)):
    return report_details(db, report_id)


@router.patch("/{report_id}")
def review(report_id: UUID, payload: AgencyReportReviewRequest, db: Session = Depends(get_db)):
    return review_report(db, report_id, payload)
