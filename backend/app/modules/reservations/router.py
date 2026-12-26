from uuid import UUID

from fastapi import APIRouter, BackgroundTasks, Depends, Query, Response, status
from sqlalchemy.orm import Session

from app.core.dependencies import require_account_type
from app.db.models import User
from app.db.session import get_db
from app.modules.reservations.schemas import (
    ConfirmedParticipantResponse,
    ReservationCreateRequest,
    ReservationDecisionRequest,
    ReservationListItem,
    ReservationResponse,
    ReservationPassesResponse,
    CheckinScanRequest,
    CheckinUndoRequest,
    CheckinResultResponse,
    CheckinSummaryResponse,
    OfflineCheckinOperation,
    OfflineCheckinResult,
    OfflineCheckinRoster,
    ReservationWithdrawalRequest,
)
from app.modules.reservations.service import ReservationService
from app.modules.reservations.history import TravelerTripHistoryResponse, traveler_trip_history
from app.modules.reservations.passes import passes_for_traveler
from app.modules.reservations.checkin import CheckinService
from app.modules.reservations.offline_checkin import OfflineCheckinService
from app.modules.notifications.push_delivery import dispatch_pending_notifications

router = APIRouter(tags=["reservations"])


@router.get("/agency/me/reservation-activity")
def agency_activity(user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)) -> dict:
    return ReservationService(db).dashboard(user.id)


@router.get("/me/trip-history", response_model=TravelerTripHistoryResponse)
def my_trip_history(
    limit: int = Query(default=20, ge=1, le=50),
    offset: int = Query(default=0, ge=0),
    user: User = Depends(require_account_type("traveler")),
    db: Session = Depends(get_db),
):
    return traveler_trip_history(db, user.id, limit, offset)


@router.post("/trips/{trip_id}/reservations", response_model=ReservationResponse, status_code=status.HTTP_201_CREATED)
def submit_reservation(
    trip_id: UUID,
    data: ReservationCreateRequest,
    background_tasks: BackgroundTasks,
    user: User = Depends(require_account_type("traveler")),
    db: Session = Depends(get_db),
) -> dict:
    result = ReservationService(db).submit(user.id, trip_id, data)
    background_tasks.add_task(dispatch_pending_notifications)
    return result


@router.get("/me/reservations", response_model=list[ReservationListItem])
def list_my_reservations(
    reservation_status: str | None = None,
    user: User = Depends(require_account_type("traveler")),
    db: Session = Depends(get_db),
) -> list[dict]:
    return ReservationService(db).list_for_traveler(user.id, reservation_status)


@router.get("/reservations/{reservation_id}", response_model=ReservationResponse)
def get_my_reservation(
    reservation_id: UUID,
    user: User = Depends(require_account_type("traveler")),
    db: Session = Depends(get_db),
) -> dict:
    return ReservationService(db).get_for_traveler(user.id, reservation_id)


@router.get("/reservations/{reservation_id}/passes", response_model=ReservationPassesResponse)
def get_my_reservation_passes(
    reservation_id: UUID,
    user: User = Depends(require_account_type("traveler")),
    db: Session = Depends(get_db),
) -> dict:
    return passes_for_traveler(db, user.id, reservation_id)


@router.patch("/reservations/{reservation_id}", response_model=ReservationResponse)
def edit_my_reservation(
    reservation_id: UUID,
    data: ReservationCreateRequest,
    background_tasks: BackgroundTasks,
    user: User = Depends(require_account_type("traveler")),
    db: Session = Depends(get_db),
) -> dict:
    result = ReservationService(db).edit(user.id, reservation_id, data)
    background_tasks.add_task(dispatch_pending_notifications)
    return result


@router.post("/reservations/{reservation_id}/withdraw", response_model=ReservationResponse)
def withdraw_my_reservation(
    reservation_id: UUID,
    data: ReservationWithdrawalRequest,
    background_tasks: BackgroundTasks,
    user: User = Depends(require_account_type("traveler")),
    db: Session = Depends(get_db),
) -> dict:
    result = ReservationService(db).withdraw(user.id, reservation_id, data.reason)
    background_tasks.add_task(dispatch_pending_notifications)
    return result


@router.get("/agency/trips/{trip_id}/reservations", response_model=list[ReservationListItem])
def list_agency_reservations(
    trip_id: UUID,
    reservation_status: str | None = None,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
) -> list[dict]:
    return ReservationService(db).list_for_agency(user.id, trip_id, reservation_status)


@router.get("/agency/reservations/{reservation_id}", response_model=ReservationResponse)
def get_agency_reservation(
    reservation_id: UUID,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
) -> dict:
    return ReservationService(db).get_for_agency(user.id, reservation_id)


@router.post("/agency/reservations/{reservation_id}/decision", response_model=ReservationResponse)
def decide_agency_reservation(
    reservation_id: UUID,
    data: ReservationDecisionRequest,
    background_tasks: BackgroundTasks,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
) -> dict:
    result = ReservationService(db).decide(user.id, reservation_id, data.decision, data.reason)
    background_tasks.add_task(dispatch_pending_notifications)
    return result


@router.get("/agency/trips/{trip_id}/participants", response_model=list[ConfirmedParticipantResponse])
def list_confirmed_participants(
    trip_id: UUID,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
) -> list[dict]:
    return ReservationService(db).list_confirmed_participants(user.id, trip_id)


@router.get("/agency/trips/{trip_id}/check-in", response_model=CheckinSummaryResponse)
def checkin_summary(
    trip_id: UUID,
    query: str | None = None,
    attendance: str | None = None,
    limit: int = 50,
    offset: int = 0,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
) -> dict:
    from fastapi import HTTPException
    if attendance not in (None, "checked_in", "not_checked_in") or not 1 <= limit <= 100 or offset < 0:
        raise HTTPException(status_code=422, detail="Invalid roster filters.")
    return CheckinService(db).summary(user.id, trip_id, query=query, status=attendance, limit=limit, offset=offset)


@router.post("/agency/trips/{trip_id}/check-in/start", response_model=CheckinSummaryResponse)
def start_checkin(trip_id: UUID, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)) -> dict:
    return CheckinService(db).start(user.id, trip_id)


@router.post("/agency/trips/{trip_id}/check-in/end", response_model=CheckinSummaryResponse)
def end_checkin(trip_id: UUID, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)) -> dict:
    return CheckinService(db).end(user.id, trip_id)


@router.post("/agency/trips/{trip_id}/check-in/scan", response_model=CheckinResultResponse)
def scan_checkin(trip_id: UUID, data: CheckinScanRequest, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)) -> dict:
    return CheckinService(db).scan(user.id, trip_id, data.code)


@router.get("/agency/trips/{trip_id}/check-in/offline-roster", response_model=OfflineCheckinRoster)
def prepare_offline_checkin(
    trip_id: UUID,
    response: Response,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
) -> dict:
    response.headers["Cache-Control"] = "no-store"
    return OfflineCheckinService(db).prepare(user.id, trip_id)


@router.post("/agency/trips/{trip_id}/check-in/offline-sync", response_model=OfflineCheckinResult)
def sync_offline_checkin(
    trip_id: UUID,
    data: OfflineCheckinOperation,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
) -> dict:
    return {"result": OfflineCheckinService(db).synchronize(user.id, trip_id, data)}


@router.post("/agency/trips/{trip_id}/check-in/participants/{participant_id}", response_model=CheckinResultResponse)
def manual_checkin(trip_id: UUID, participant_id: UUID, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)) -> dict:
    return CheckinService(db).manual(user.id, trip_id, participant_id)


@router.post("/agency/trips/{trip_id}/check-in/participants/{participant_id}/undo", response_model=CheckinResultResponse)
def undo_checkin(trip_id: UUID, participant_id: UUID, data: CheckinUndoRequest, user: User = Depends(require_account_type("agency_owner")), db: Session = Depends(get_db)) -> dict:
    return CheckinService(db).undo(user.id, trip_id, participant_id, data.reason)


@router.get("/agency/trips/{trip_id}/waiting-list", response_model=list[ReservationListItem])
def list_waiting_list(
    trip_id: UUID,
    user: User = Depends(require_account_type("agency_owner")),
    db: Session = Depends(get_db),
) -> list[dict]:
    return ReservationService(db).list_waiting_list(user.id, trip_id)
