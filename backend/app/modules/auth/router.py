from dataclasses import dataclass
from typing import Annotated

from app.core.config import get_settings
from app.core.dependencies import get_current_user
from app.core.errors import AppError
from app.db.models import User
from app.db.session import SessionLocal, get_db
from app.modules.auth.password_reset import PasswordResetService
from app.modules.auth.registration import RegistrationService
from app.modules.auth.schemas import (
    AgencyRegistration,
    AuthResponse,
    GoogleAgencyRegistration,
    GoogleTokenRequest,
    GoogleTravelerRegistration,
    LoginRequest,
    PasswordResetConfirm,
    PasswordResetRequest,
    PasswordResetRequested,
    RefreshRequest,
    RegistrationResend,
    RegistrationStarted,
    RegistrationStatus,
    RegistrationVerification,
    TravelerRegistration,
)
from app.modules.auth.service import (
    google_login,
    google_register_agency,
    google_register_traveler,
    login,
    revoke_refresh_token,
    rotate_refresh_token,
)
from fastapi import APIRouter, Depends, Query, Request, Response
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy.exc import SQLAlchemyError
from sqlalchemy.orm import Session

router = APIRouter(prefix="/auth", tags=["authentication"])
_continuation = HTTPBearer(auto_error=False, scheme_name="RegistrationContinuation")


def get_registration_service() -> RegistrationService:
    return RegistrationService(get_settings(), SessionLocal)


Registration = Annotated[RegistrationService, Depends(get_registration_service)]


def get_password_reset_service() -> PasswordResetService:
    return PasswordResetService(get_settings(), SessionLocal)


PasswordRecovery = Annotated[PasswordResetService, Depends(get_password_reset_service)]


@router.post("/password-reset/request", status_code=202)
async def request_password_reset(
    payload: PasswordResetRequest,
    request: Request,
    response: Response,
    recovery: PasswordRecovery,
) -> PasswordResetRequested:
    response.headers["Cache-Control"] = "no-store"
    await recovery.request(
        payload.email, payload.locale, request.client.host if request.client else None
    )
    return PasswordResetRequested()


@router.post("/password-reset/confirm", status_code=204)
def confirm_password_reset(
    payload: PasswordResetConfirm, recovery: PasswordRecovery
) -> Response:
    try:
        recovery.confirm(payload.token, payload.new_password)
    except SQLAlchemyError:
        raise AppError(
            "DATABASE_UNAVAILABLE",
            "The data service is temporarily unavailable. Please retry.",
            status_code=503,
        ) from None
    return Response(status_code=204, headers={"Cache-Control": "no-store"})


def _start_request(
    request: Request, response: Response, registration: Registration
) -> str | None:
    response.headers["Cache-Control"] = "no-store"
    return registration.check_request_limit(
        request.client.host if request.client else None, starting=True
    )


@dataclass(frozen=True, repr=False)
class _RegistrationAccess:
    credential: str
    peer: str | None


def _continue_request(
    request: Request,
    response: Response,
    registration: Registration,
    authorization: Annotated[
        HTTPAuthorizationCredentials | None, Depends(_continuation)
    ],
) -> _RegistrationAccess:
    response.headers["Cache-Control"] = "no-store"
    peer = registration.check_request_limit(
        request.client.host if request.client else None, starting=False
    )
    return _RegistrationAccess(authorization.credentials if authorization else "", peer)


StartPeer = Annotated[str | None, Depends(_start_request)]
Continuation = Annotated[_RegistrationAccess, Depends(_continue_request)]
RegistrationLocale = Annotated[str, Query(max_length=32)]


@router.post("/register/traveler", status_code=202)
async def register_traveler_route(
    payload: TravelerRegistration,
    registration: Registration,
    peer: StartPeer,
    locale: RegistrationLocale = "en",
) -> RegistrationStarted:
    return await registration.start(payload, locale=locale, ip=peer)


@router.post("/register/agency", status_code=202)
async def register_agency_route(
    payload: AgencyRegistration,
    registration: Registration,
    peer: StartPeer,
    locale: RegistrationLocale = "en",
) -> RegistrationStarted:
    return await registration.start(payload, locale=locale, ip=peer)


@router.get("/registrations/{registration_id}")
def registration_status(
    registration_id: str, registration: Registration, access: Continuation
) -> RegistrationStatus:
    return registration.status(registration_id, access.credential)


@router.post("/registrations/{registration_id}/resend", status_code=202)
async def resend_registration_code(
    registration_id: str,
    payload: RegistrationResend,
    registration: Registration,
    access: Continuation,
) -> RegistrationStatus:
    return await registration.resend(
        registration_id, access.credential, payload.challenge_id, ip=access.peer
    )


@router.post(
    "/registrations/{registration_id}/verify",
    response_model=AuthResponse,
    status_code=201,
)
def verify_registration(
    registration_id: str,
    payload: RegistrationVerification,
    registration: Registration,
    access: Continuation,
) -> dict[str, object]:
    return registration.verify(
        registration_id,
        access.credential,
        payload.challenge_id,
        payload.code,
        ip=access.peer,
    )


@router.delete("/registrations/{registration_id}", status_code=204)
def cancel_registration(
    registration_id: str, registration: Registration, access: Continuation
) -> Response:
    registration.cancel(registration_id, access.credential)
    return Response(status_code=204, headers={"Cache-Control": "no-store"})


@router.post("/login", response_model=AuthResponse)
def login_route(
    payload: LoginRequest, db: Annotated[Session, Depends(get_db)]
) -> dict[str, object]:
    return login(db, payload.email, payload.password, payload.google_id_token)


@router.post("/google", response_model=AuthResponse)
def google_login_route(
    payload: GoogleTokenRequest, db: Annotated[Session, Depends(get_db)]
) -> dict[str, object]:
    return google_login(db, payload.id_token)


@router.post("/google/register/traveler", response_model=AuthResponse, status_code=201)
def google_register_traveler_route(
    payload: GoogleTravelerRegistration, db: Annotated[Session, Depends(get_db)]
) -> dict[str, object]:
    return google_register_traveler(db, payload)


@router.post("/google/register/agency", response_model=AuthResponse, status_code=201)
def google_register_agency_route(
    payload: GoogleAgencyRegistration, db: Annotated[Session, Depends(get_db)]
) -> dict[str, object]:
    return google_register_agency(db, payload)


@router.post("/refresh", response_model=AuthResponse)
def refresh_route(
    payload: RefreshRequest, db: Annotated[Session, Depends(get_db)]
) -> dict[str, object]:
    return rotate_refresh_token(db, payload.refresh_token)


@router.post("/logout", status_code=204)
def logout_route(
    payload: RefreshRequest, db: Annotated[Session, Depends(get_db)]
) -> Response:
    revoke_refresh_token(db, payload.refresh_token)
    return Response(status_code=204)


@router.get("/session")
def session_route(user: Annotated[User, Depends(get_current_user)]) -> dict[str, str]:
    session = {
        "user_id": str(user.id),
        "account_type": user.account_type,
        "account_status": user.account_status,
    }
    for identity in user.auth_identities:
        if identity.provider == "firebase_google":
            session["google_uid"] = identity.subject
            break
    return session
