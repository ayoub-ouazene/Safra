from datetime import datetime, timedelta, timezone
from uuid import UUID

from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import AgencyProfile, TravelerProfile, User
from app.db.models_reports import AgencyReport, AgencyReportReview
from app.modules.reports.schemas import AgencyReportCreate, AgencyReportReviewRequest


def submit_report(db: Session, user: User, agency_id: UUID, payload: AgencyReportCreate) -> AgencyReport:
    # Serialize per traveler so retries and the daily cap also hold concurrently.
    db.scalar(select(User.id).where(User.id == user.id).with_for_update())
    existing = db.scalar(select(AgencyReport).where(
        AgencyReport.reporter_user_id == user.id,
        AgencyReport.idempotency_key == payload.idempotency_key,
    ))
    if existing is not None:
        if (existing.agency_id, existing.category, existing.description) != (agency_id, payload.category, payload.description):
            raise AppError("REPORT_KEY_REUSED", "This submission key belongs to another report.", status_code=409)
        return existing
    agency = db.scalar(select(AgencyProfile).join(User, User.id == AgencyProfile.owner_user_id).where(
        AgencyProfile.id == agency_id, AgencyProfile.removed_at.is_(None),
        User.deleted_at.is_(None), User.account_status == "active",
    ))
    if agency is None:
        raise AppError("AGENCY_NOT_FOUND", "This agency is unavailable.", status_code=404)
    recent = db.scalar(select(func.count()).select_from(AgencyReport).where(
        AgencyReport.reporter_user_id == user.id,
        AgencyReport.created_at >= datetime.now(timezone.utc) - timedelta(days=1),
    )) or 0
    if recent >= 10:
        raise AppError("REPORT_LIMIT_REACHED", "You have reached the daily report limit. Please try again later.", status_code=429)
    report = AgencyReport(reporter_user_id=user.id, agency_id=agency_id, **payload.model_dump())
    db.add(report)
    db.commit()
    db.refresh(report)
    return report


def _query():
    return select(AgencyReport, AgencyProfile, User, TravelerProfile.full_name).join(
        AgencyProfile, AgencyProfile.id == AgencyReport.agency_id
    ).join(User, User.id == AgencyReport.reporter_user_id).outerjoin(
        TravelerProfile, TravelerProfile.user_id == User.id
    )


def _row(report: AgencyReport, agency: AgencyProfile, reporter: User, name: str | None) -> dict:
    return {
        "id": str(report.id), "agency_id": str(agency.id), "agency_name": agency.agency_name,
        "reporter_id": str(reporter.id), "reporter_name": name or "Traveler",
        "reporter_email": reporter.email, "category": report.category,
        "description": report.description, "status": report.status,
        "internal_note": report.internal_note, "version": report.version,
        "created_at": report.created_at, "updated_at": report.updated_at,
    }


def list_reports(db: Session, status: str, q: str, limit: int, offset: int) -> dict:
    query = _query()
    if status != "all":
        query = query.where(AgencyReport.status == status)
    if q.strip():
        pattern = f"%{q.strip()}%"
        query = query.where(or_(AgencyProfile.agency_name.ilike(pattern), User.email.ilike(pattern), TravelerProfile.full_name.ilike(pattern)))
    total = db.scalar(select(func.count()).select_from(query.subquery())) or 0
    rows = db.execute(query.order_by(AgencyReport.created_at.desc(), AgencyReport.id).limit(limit).offset(offset))
    items = []
    for row in rows:
        item = _row(*row)
        item["description"] = item["description"][:180]
        item.pop("internal_note")
        items.append(item)
    counts = dict(db.execute(select(AgencyReport.status, func.count()).group_by(AgencyReport.status)).all())
    return {"items": items, "total": total, "has_more": offset + len(items) < total, "counts": counts}


def report_details(db: Session, report_id: UUID) -> dict:
    row = db.execute(_query().where(AgencyReport.id == report_id)).first()
    if row is None:
        raise AppError("REPORT_NOT_FOUND", "Report was not found.", status_code=404)
    result = _row(*row)
    result["reviews"] = [{"status": r.status, "previous_status": r.previous_status, "note": r.note,
                          "reviewer": r.reviewer, "created_at": r.created_at} for r in db.scalars(
        select(AgencyReportReview).where(AgencyReportReview.report_id == report_id)
        .order_by(AgencyReportReview.created_at.desc(), AgencyReportReview.id)
    )]
    return result


def review_report(db: Session, report_id: UUID, payload: AgencyReportReviewRequest) -> dict:
    report = db.scalar(select(AgencyReport).where(AgencyReport.id == report_id).with_for_update())
    if report is None:
        raise AppError("REPORT_NOT_FOUND", "Report was not found.", status_code=404)
    if report.version != payload.expected_version:
        raise AppError("REPORT_CHANGED", "This report was updated by another reviewer. Refresh and try again.", status_code=409)
    if report.status != payload.status or report.internal_note != payload.note:
        db.add(AgencyReportReview(report_id=report.id, previous_status=report.status, status=payload.status,
                                 note=payload.note, reviewer=payload.reviewer))
        report.status = payload.status
        report.internal_note = payload.note
        report.version += 1
        report.updated_at = datetime.now(timezone.utc)
        db.commit()
    return report_details(db, report_id)
