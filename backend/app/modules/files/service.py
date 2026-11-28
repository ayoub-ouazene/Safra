from datetime import datetime, timezone
import time
from uuid import UUID, uuid4

import cloudinary
import cloudinary.utils
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import AppError
from app.db.models import AgencyProfile, User
from app.db.models_files import FileAsset
from app.db.models_trips import Trip, TripMedia
from app.db.models_reservations import TripFormField, TripFormVersion
from app.modules.files.schemas import UploadAuthorizationRequest, UploadCompleteRequest
from app.modules.trips.catalog import validate_upload_policy

UPLOAD_TTL_SECONDS = 15 * 60
PRIVATE_URL_TTL_SECONDS = 5 * 60


class CloudinaryFileService:
    def __init__(self, db: Session) -> None:
        self.db = db
        self.settings = get_settings()
        if not all((self.settings.cloudinary_cloud_name, self.settings.cloudinary_api_key, self.settings.cloudinary_api_secret)):
            raise AppError("FILE_STORAGE_NOT_CONFIGURED", "File storage is not configured.", status_code=503)
        cloudinary.config(
            cloud_name=self.settings.cloudinary_cloud_name,
            api_key=self.settings.cloudinary_api_key,
            api_secret=self.settings.cloudinary_api_secret,
            secure=self.settings.cloudinary_secure,
        )

    def authorize_upload(self, user: User, request: UploadAuthorizationRequest) -> dict[str, object]:
        validate_upload_policy(request.mime_type, request.size_bytes, 1, request.size_bytes)
        if request.purpose == "trip_image":
            if user.account_type != "agency_owner" or request.trip_id is None:
                raise AppError("FILE_ACCESS_DENIED", "Trip images require an agency-owned trip.", status_code=403)
            self._owned_trip(user.id, request.trip_id)
        elif request.purpose == "reservation_upload":
            if user.account_type != "traveler" or request.trip_id is None or request.field_id is None:
                raise AppError("FILE_ACCESS_DENIED", "Reservation uploads require a traveler, trip, and file field.", status_code=403)
            self._validate_reservation_file_field(request.trip_id, request.field_id, request.mime_type)
        elif request.purpose == "traveler_avatar" and user.account_type != "traveler":
            raise AppError("FORBIDDEN", "Only travelers can upload an avatar.", status_code=403)
        elif request.purpose == "agency_logo" and user.account_type != "agency_owner":
            raise AppError("FORBIDDEN", "Only agency owners can upload an agency logo.", status_code=403)

        timestamp = int(time.time())
        public_id = f"{request.purpose}/{user.id}/{request.idempotency_key}"
        folder = self.settings.cloudinary_upload_folder.strip("/")
        tags = ["safra", request.purpose]
        delivery_type = "upload" if request.purpose == "trip_image" else "authenticated"
        resource_type = "image" if request.mime_type.startswith("image/") else "raw"
        params = {
            "folder": folder,
            "public_id": public_id,
            "tags": ",".join(tags),
            "timestamp": timestamp,
            "type": delivery_type,
            **({"context": f"trip_id={request.trip_id}|field_id={request.field_id}"} if request.purpose == "reservation_upload" else {}),
        }
        signature = cloudinary.utils.api_sign_request(params, self.settings.cloudinary_api_secret)
        return {
            "upload_url": f"https://api.cloudinary.com/v1_1/{self.settings.cloudinary_cloud_name}/{resource_type}/upload",
            "public_id": f"{folder}/{public_id}" if folder else public_id,
            "signature": signature,
            "timestamp": timestamp,
            "api_key": self.settings.cloudinary_api_key,
            "cloud_name": self.settings.cloudinary_cloud_name,
            "resource_type": resource_type,
            "delivery_type": delivery_type,
            "folder": folder,
            "max_file_size_bytes": 10 * 1024 * 1024,
        }

    def complete_upload(self, user: User, payload: UploadCompleteRequest) -> FileAsset:
        validate_upload_policy(payload.mime_type, payload.size_bytes, 1, payload.size_bytes)
        self._validate_authorized_upload(user, payload)
        existing = self.db.scalar(select(FileAsset).where(
            FileAsset.storage_provider == "cloudinary",
            FileAsset.bucket_name == self.settings.cloudinary_cloud_name,
            FileAsset.object_key == payload.public_id,
        ))
        if existing is not None:
            if existing.uploaded_by_user_id != user.id:
                raise AppError("FILE_ACCESS_DENIED", "This file belongs to another account.", status_code=403)
            return existing

        now = datetime.now(timezone.utc)
        asset = FileAsset(
            id=uuid4(),
            uploaded_by_user_id=user.id,
            storage_provider="cloudinary",
            bucket_name=self.settings.cloudinary_cloud_name,
            object_key=payload.public_id,
            original_filename=payload.original_filename,
            mime_type=payload.mime_type,
            size_bytes=payload.size_bytes,
            purpose=payload.purpose,
            visibility="public" if payload.purpose == "trip_image" else "private",
            asset_status="active",
            created_at=now,
        )
        self.db.add(asset)
        if payload.purpose == "trip_image":
            self.db.add(TripMedia(
                id=uuid4(),
                trip_id=payload.trip_id,
                file_asset_id=asset.id,
                sort_order=0,
                is_cover=True,
                alt_text=None,
                created_at=now,
            ))
        try:
            self.db.commit()
        except Exception:
            self.db.rollback()
            raise
        self.db.refresh(asset)
        return asset

    def access_file(self, user: User, file_id: UUID) -> dict[str, object]:
        asset = self.db.get(FileAsset, file_id)
        if asset is None or asset.asset_status != "active":
            raise AppError("FILE_NOT_FOUND", "File was not found.", status_code=404)
        if asset.visibility != "public" and not self._private_asset_authorized(user, asset):
            raise AppError("FILE_ACCESS_DENIED", "You are not allowed to access this file.", status_code=403)
        resource_type = "image" if asset.mime_type.startswith("image/") else "raw"
        delivery_type = "upload" if asset.visibility == "public" else "authenticated"
        expires_at = None if asset.visibility == "public" else int(time.time()) + PRIVATE_URL_TTL_SECONDS
        url = cloudinary.utils.cloudinary_url(
            asset.object_key,
            resource_type=resource_type,
            type=delivery_type,
            sign_url=asset.visibility != "public",
            secure=self.settings.cloudinary_secure,
            expires_at=expires_at,
        )[0]
        return {"file_id": asset.id, "url": url, "expires_at": expires_at, "visibility": asset.visibility}

    def _validate_authorized_upload(self, user: User, payload: UploadCompleteRequest) -> None:
        if int(time.time()) - payload.upload_timestamp > UPLOAD_TTL_SECONDS:
            raise AppError("UPLOAD_AUTHORIZATION_EXPIRED", "The upload authorization has expired.", status_code=409)
        expected_suffix = f"{payload.purpose}/{user.id}/{payload.idempotency_key}"
        folder = self.settings.cloudinary_upload_folder.strip("/")
        expected_public_id = f"{folder}/{expected_suffix}" if folder else expected_suffix
        if payload.public_id != expected_public_id:
            raise AppError("UPLOAD_AUTHORIZATION_INVALID", "The completed upload does not match its authorization.", status_code=409)
        if payload.purpose == "trip_image":
            if user.account_type != "agency_owner" or payload.trip_id is None:
                raise AppError("FILE_ACCESS_DENIED", "Trip images require an agency-owned trip.", status_code=403)
            self._owned_trip(user.id, payload.trip_id)
        elif payload.purpose == "reservation_upload":
            if user.account_type != "traveler" or payload.trip_id is None:
                raise AppError("FILE_ACCESS_DENIED", "Reservation uploads require a traveler and trip.", status_code=403)
            self._validate_reservation_file_field(payload.trip_id, payload.field_id, payload.mime_type)
        elif payload.purpose == "traveler_avatar" and user.account_type != "traveler":
            raise AppError("FORBIDDEN", "Only travelers can upload an avatar.", status_code=403)
        elif payload.purpose == "agency_logo" and user.account_type != "agency_owner":
            raise AppError("FORBIDDEN", "Only agency owners can upload an agency logo.", status_code=403)

        delivery_type = "upload" if payload.purpose == "trip_image" else "authenticated"
        signed_params = {
            "folder": folder,
            "public_id": expected_suffix,
            "tags": f"safra,{payload.purpose}",
            "timestamp": payload.upload_timestamp,
            "type": delivery_type,
            **({"context": f"trip_id={payload.trip_id}|field_id={payload.field_id}"} if payload.purpose == "reservation_upload" else {}),
        }
        expected_signature = cloudinary.utils.api_sign_request(signed_params, self.settings.cloudinary_api_secret)
        if payload.signature != expected_signature:
            raise AppError("UPLOAD_AUTHORIZATION_INVALID", "The upload signature is invalid.", status_code=409)

    def _validate_reservation_file_field(self, trip_id: UUID, field_id: UUID | None, mime_type: str) -> None:
        if field_id is None:
            raise AppError("FORM_FIELD_REQUIRED", "A file field is required for reservation uploads.", status_code=422)
        field = self.db.scalar(
            select(TripFormField)
            .join(TripFormVersion, TripFormVersion.id == TripFormField.form_version_id)
            .join(Trip, Trip.id == TripFormVersion.trip_id)
            .where(
                TripFormVersion.trip_id == trip_id,
                Trip.status == "published",
                TripFormVersion.is_current.is_(True),
                TripFormVersion.version_status == "published",
                TripFormField.id == field_id,
                TripFormField.is_active.is_(True),
                TripFormField.field_type == "file",
            )
        )
        if field is None:
            raise AppError("FORM_FIELD_INVALID", "The upload field is not an active file field for this trip.", status_code=422)
        if field.allowed_mime_types and mime_type not in field.allowed_mime_types:
            raise AppError("FILE_TYPE_NOT_ALLOWED", "This file type is not allowed by the registration field.", status_code=422)

    def _owned_trip(self, owner_id: UUID, trip_id: UUID) -> Trip:
        trip = self.db.scalar(
            select(Trip).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
                Trip.id == trip_id,
                AgencyProfile.owner_user_id == owner_id,
            )
        )
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        return trip

    def _private_asset_authorized(self, user: User, asset: FileAsset) -> bool:
        if asset.uploaded_by_user_id == user.id:
            return True
        if user.account_type != "agency_owner":
            return False
        agency_id = self.db.scalar(select(AgencyProfile.id).where(AgencyProfile.owner_user_id == user.id))
        if agency_id is None:
            return False
        return self.db.scalar(select(TripMedia.trip_id).join(Trip, Trip.id == TripMedia.trip_id).where(
            TripMedia.file_asset_id == asset.id,
            Trip.agency_id == agency_id,
        ).limit(1)) is not None
