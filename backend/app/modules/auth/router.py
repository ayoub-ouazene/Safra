from fastapi import APIRouter, Depends, Response
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.db.models import User
from app.db.session import get_db
from app.modules.auth.schemas import AgencyRegistration, AuthResponse, LoginRequest, RefreshRequest, TravelerRegistration
from app.modules.auth.service import login, register_agency, register_traveler, revoke_refresh_token, rotate_refresh_token

router = APIRouter(prefix="/auth", tags=["authentication"])


@router.post("/register/traveler", response_model=AuthResponse, status_code=201)
def register_traveler_route(payload: TravelerRegistration, db: Session = Depends(get_db)) -> dict[str, object]:
    return register_traveler(db, payload)


@router.post("/register/agency", response_model=AuthResponse, status_code=201)
def register_agency_route(payload: AgencyRegistration, db: Session = Depends(get_db)) -> dict[str, object]:
    return register_agency(db, payload)


@router.post("/login", response_model=AuthResponse)
def login_route(payload: LoginRequest, db: Session = Depends(get_db)) -> dict[str, object]:
    return login(db, payload.email, payload.password)


@router.post("/refresh", response_model=AuthResponse)
def refresh_route(payload: RefreshRequest, db: Session = Depends(get_db)) -> dict[str, object]:
    return rotate_refresh_token(db, payload.refresh_token)


@router.post("/logout", status_code=204)
def logout_route(payload: RefreshRequest, db: Session = Depends(get_db)) -> Response:
    revoke_refresh_token(db, payload.refresh_token)
    return Response(status_code=204)


@router.get("/session")
def session_route(user: User = Depends(get_current_user)) -> dict[str, str]:
    return {"user_id": str(user.id), "account_type": user.account_type, "account_status": user.account_status}

