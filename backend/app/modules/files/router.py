from typing import Annotated
from uuid import UUID

from app.core.dependencies import get_current_user
from app.db.models import User
from app.db.session import get_db
from app.modules.files.schemas import (
    FileAccessResponse,
    ImageUploadResponse,
    UploadAuthorizationRequest,
    UploadAuthorizationResponse,
    UploadCompleteRequest,
)
from app.modules.files.service import CloudinaryFileService
from fastapi import APIRouter, Depends, File, Form, UploadFile
from sqlalchemy.orm import Session

router = APIRouter(prefix="/files", tags=["files"])


@router.post("/upload-image", response_model=ImageUploadResponse)
async def upload_image(
    image: UploadFile = File(..., description="Image binary"),  # noqa: B008
    purpose: str = Form(..., description="Image purpose"),
    trip_id: Annotated[UUID | None, Form(description="Owned trip ID for trip images")] = None,
    is_cover: bool = Form(default=False, description="Make this the trip cover image"),
    replace_cover_id: Annotated[UUID | None, Form(description="Current cover asset to replace")] = None,
    user: User = Depends(get_current_user),  # noqa: B008
    db: Session = Depends(get_db),  # noqa: B008
) -> ImageUploadResponse:
    return await CloudinaryFileService(db).upload_image(
        user,
        image,
        purpose=purpose,
        trip_id=trip_id,
        is_cover=is_cover,
        replace_cover_id=replace_cover_id,
    )


@router.post("/presign-upload", response_model=UploadAuthorizationResponse)
def authorize_upload(
    payload: UploadAuthorizationRequest,
    user: User = Depends(get_current_user),  # noqa: B008
    db: Session = Depends(get_db),  # noqa: B008
):
    return CloudinaryFileService(db).authorize_upload(user, payload)


@router.post("/complete-upload")
def complete_upload(
    payload: UploadCompleteRequest,
    user: User = Depends(get_current_user),  # noqa: B008
    db: Session = Depends(get_db),  # noqa: B008
):
    asset = CloudinaryFileService(db).complete_upload(user, payload)
    return {"file_id": asset.id, "purpose": asset.purpose, "visibility": asset.visibility, "asset_status": asset.asset_status}


@router.get("/{file_id}/access", response_model=FileAccessResponse)
def access_file(
    file_id: UUID,
    user: User = Depends(get_current_user),  # noqa: B008
    db: Session = Depends(get_db),  # noqa: B008
):
    return CloudinaryFileService(db).access_file(user, file_id)
