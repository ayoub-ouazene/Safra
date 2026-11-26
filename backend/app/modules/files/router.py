from uuid import UUID

from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session

from app.core.dependencies import get_current_user
from app.db.models import User
from app.db.session import get_db
from app.modules.files.schemas import (
    FileAccessResponse,
    UploadAuthorizationRequest,
    UploadAuthorizationResponse,
    UploadCompleteRequest,
)
from app.modules.files.service import CloudinaryFileService

router = APIRouter(prefix="/files", tags=["files"])


@router.post("/presign-upload", response_model=UploadAuthorizationResponse)
def authorize_upload(
    payload: UploadAuthorizationRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return CloudinaryFileService(db).authorize_upload(user, payload)


@router.post("/complete-upload")
def complete_upload(
    payload: UploadCompleteRequest,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    asset = CloudinaryFileService(db).complete_upload(user, payload)
    return {"file_id": asset.id, "purpose": asset.purpose, "visibility": asset.visibility, "asset_status": asset.asset_status}


@router.get("/{file_id}/access", response_model=FileAccessResponse)
def access_file(
    file_id: UUID,
    user: User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    return CloudinaryFileService(db).access_file(user, file_id)
