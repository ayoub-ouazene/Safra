from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator

from app.modules.forms.schemas import SUPPORTED_UPLOAD_MIME_TYPES


class UploadAuthorizationRequest(BaseModel):
    original_filename: str = Field(min_length=1, max_length=255)
    mime_type: str
    size_bytes: int = Field(gt=0, le=10 * 1024 * 1024)
    purpose: str
    trip_id: UUID | None = None
    reservation_id: UUID | None = None
    field_id: UUID | None = None
    prevent_overwrite: bool = False
    idempotency_key: UUID

    model_config = ConfigDict(extra="forbid")

    @field_validator("mime_type")
    @classmethod
    def validate_type(cls, value: str) -> str:
        normalized = value.lower().split(";", 1)[0].strip()
        if normalized not in SUPPORTED_UPLOAD_MIME_TYPES:
            raise ValueError("File type is not supported")
        return normalized

    @field_validator("purpose")
    @classmethod
    def validate_purpose(cls, value: str) -> str:
        if value not in {"trip_image", "reservation_upload", "traveler_avatar", "agency_logo", "agency_verification"}:
            raise ValueError("File purpose is not supported")
        return value


class UploadAuthorizationResponse(BaseModel):
    upload_url: str
    public_id: str
    signature: str
    timestamp: int
    api_key: str
    cloud_name: str
    resource_type: str
    delivery_type: str
    folder: str
    max_file_size_bytes: int


class UploadCompleteRequest(BaseModel):
    public_id: str = Field(min_length=1, max_length=512)
    resource_type: str = Field(pattern="^(image|raw)$")
    original_filename: str = Field(min_length=1, max_length=255)
    mime_type: str
    size_bytes: int = Field(gt=0, le=10 * 1024 * 1024)
    purpose: str
    signature: str = Field(min_length=1, max_length=128)
    upload_timestamp: int = Field(gt=0)
    trip_id: UUID | None = None
    reservation_id: UUID | None = None
    field_id: UUID | None = None
    prevent_overwrite: bool = False
    idempotency_key: UUID

    model_config = ConfigDict(extra="forbid")

    @field_validator("mime_type")
    @classmethod
    def validate_type(cls, value: str) -> str:
        normalized = value.lower().split(";", 1)[0].strip()
        if normalized not in SUPPORTED_UPLOAD_MIME_TYPES:
            raise ValueError("File type is not supported")
        return normalized


class ImageUploadResponse(BaseModel):
    file_id: UUID
    url: str
    public_id: str
    purpose: str
    mime_type: str
    size_bytes: int
    width_px: int | None = None
    height_px: int | None = None
    format_name: str | None = None
    visibility: str


class FileAccessResponse(BaseModel):
    file_id: UUID
    url: str
    expires_at: int | None
    visibility: str
