import logging
import time
from datetime import UTC, datetime
from io import BytesIO
from urllib.parse import urlencode
from urllib.request import urlopen
from uuid import UUID, uuid4

import cloudinary
import cloudinary.api
import cloudinary.exceptions
import cloudinary.uploader
import cloudinary.utils
from fastapi import UploadFile
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import AppError
from app.db.models import AgencyProfile, TravelerProfile, User
from app.db.models_files import FileAsset
from app.db.models_reservations import (
    Reservation,
    ReservationAnswer,
    ReservationAnswerFile,
    TripFormField,
    TripFormVersion,
)
from app.db.models_trips import Trip, TripMedia
from app.modules.files.schemas import (
    ImageUploadResponse,
    UploadAuthorizationRequest,
    UploadCompleteRequest,
)
from app.modules.trips.catalog import validate_upload_policy
from app.modules.trips.published_updates import PublishedTripUpdates

UPLOAD_TTL_SECONDS = 15 * 60
PRIVATE_URL_TTL_SECONDS = 5 * 60
IMAGE_MAX_BYTES = 10 * 1024 * 1024
IMAGE_MIME_TYPES = {"image/jpeg", "image/png", "image/webp"}
_logger = logging.getLogger("safra.files")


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

    async def upload_image(
        self,
        user: User,
        upload: UploadFile,
        *,
        purpose: str,
        trip_id: UUID | None = None,
        is_cover: bool = False,
        replace_cover_id: UUID | None = None,
        published_details: bool = False,
    ) -> ImageUploadResponse:
        mime_type = (upload.content_type or "").lower().split(";", 1)[0].strip()
        if mime_type not in IMAGE_MIME_TYPES:
            raise AppError("FILE_TYPE_NOT_ALLOWED", "Only JPEG, PNG, and WEBP images are supported.", status_code=422)
        if purpose not in {"trip_image", "agency_logo", "traveler_avatar"}:
            raise AppError("FILE_PURPOSE_INVALID", "This image purpose is not supported.", status_code=422)
        existing_cover = None
        if replace_cover_id is not None and (purpose != "trip_image" or not is_cover):
            raise AppError(
                "INVALID_COVER",
                "Replacement applies only to trip covers.",
                status_code=422,
            )
        if purpose == "trip_image":
            if user.account_type != "agency_owner" or trip_id is None:
                raise AppError("FILE_ACCESS_DENIED", "Trip images require an agency-owned trip.", status_code=403)
            trip = self._owned_trip(user.id, trip_id, lock=True)
            existing_cover = self.db.scalar(
                select(TripMedia).where(
                    TripMedia.trip_id == trip_id, TripMedia.is_cover.is_(True)
                )
            )
            if (
                is_cover
                and (existing_cover.file_asset_id if existing_cover else None)
                != replace_cover_id
            ):
                raise AppError(
                    "TRIP_COVER_ALREADY_EXISTS",
                    "The cover changed. Reload it before replacing it.",
                    status_code=409,
                )
            if is_cover and trip.status == "published" and not published_details:
                now = datetime.now(UTC)
                PublishedTripUpdates._require_upcoming(trip, now)
                PublishedTripUpdates.bump_revision(trip, now)
        elif purpose == "agency_logo" and user.account_type != "agency_owner":
            raise AppError("FORBIDDEN", "Only agency owners can upload an agency logo.", status_code=403)
        elif purpose == "traveler_avatar" and user.account_type != "traveler":
            raise AppError("FORBIDDEN", "Only travelers can upload an avatar.", status_code=403)

        contents = await upload.read()
        if not contents:
            raise AppError("FILE_TOO_LARGE", "Images must be between 1 byte and 10 MB.", status_code=422)
        if len(contents) > IMAGE_MAX_BYTES:
            raise AppError("FILE_TOO_LARGE", "Images must be no larger than 10 MB.", status_code=422)
        public_id = f"{purpose}/{user.id}/{uuid4()}"
        folder = self.settings.cloudinary_upload_folder.strip("/")
        cloudinary_public_id = f"{folder}/{public_id}" if folder else public_id
        try:
            result = cloudinary.uploader.upload(
                BytesIO(contents),
                public_id=public_id,
                folder=folder or None,
                resource_type="image",
                type="upload" if purpose == "trip_image" else "authenticated",
                tags=["safra", purpose],
                use_filename=False,
                unique_filename=False,
                overwrite=False,
            )
        except Exception as exc:
            _logger.exception(
                "cloudinary_image_upload_failed",
                extra={"purpose": purpose, "mime_type": mime_type, "size_bytes": len(contents)},
            )
            raise AppError("FILE_UPLOAD_FAILED", "Cloudinary could not store the image.", status_code=502) from exc

        now = datetime.now(UTC)
        asset = FileAsset(
            id=uuid4(),
            uploaded_by_user_id=user.id,
            storage_provider="cloudinary",
            bucket_name=self.settings.cloudinary_cloud_name,
            object_key=cloudinary_public_id,
            original_filename=upload.filename or "image",
            mime_type=mime_type,
            size_bytes=len(contents),
            width_px=result.get("width"),
            height_px=result.get("height"),
            format_name=result.get("format"),
            delivery_url=result.get("secure_url") or result.get("url"),
            purpose=purpose,
            visibility="public" if purpose == "trip_image" else "private",
            asset_status="active",
            created_at=now,
        )
        self.db.add(asset)
        if replace_cover_id is not None:
            existing_cover.file_asset_id = asset.id
        elif purpose == "trip_image":
            next_sort_order = self.db.scalar(
                select(func.coalesce(func.max(TripMedia.sort_order), -1) + 1).where(
                    TripMedia.trip_id == trip_id,
                )
            )
            self.db.add(TripMedia(
                id=uuid4(),
                trip_id=trip_id,
                file_asset_id=asset.id,
                sort_order=int(next_sort_order),
                is_cover=existing_cover is None and (is_cover or trip.status == "draft"),
                alt_text=None,
                created_at=now,
            ))
        try:
            self.db.flush()
        except Exception as exc:
            self.db.rollback()
            _logger.exception(
                "image_metadata_commit_failed",
                extra={"purpose": purpose, "mime_type": mime_type, "size_bytes": len(contents)},
            )
            try:
                cloudinary.uploader.destroy(
                    cloudinary_public_id,
                    resource_type="image",
                    type="upload" if purpose == "trip_image" else "authenticated",
                    invalidate=True,
                )
            except Exception:
                _logger.exception("cloudinary_image_cleanup_failed")
            raise AppError("FILE_METADATA_PERSIST_FAILED", "The image metadata could not be saved.", status_code=500) from exc
        try:
            self.db.commit()
        except Exception as exc:
            self.db.rollback()
            # A lost commit response may mean the database already references
            # the image. Keep the object when the commit outcome is uncertain.
            _logger.exception("image_metadata_commit_unconfirmed", extra={"purpose": purpose})
            raise AppError("FILE_METADATA_PERSIST_FAILED", "The image save could not be confirmed.", status_code=500) from exc
        self.db.refresh(asset)
        return ImageUploadResponse(
            file_id=asset.id,
            url=asset.delivery_url or "",
            public_id=asset.object_key,
            purpose=asset.purpose,
            mime_type=asset.mime_type,
            size_bytes=asset.size_bytes,
            width_px=asset.width_px,
            height_px=asset.height_px,
            format_name=asset.format_name,
            visibility=asset.visibility,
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
            self._validate_reservation_file_field(request.trip_id, request.field_id, request.mime_type, request.size_bytes)
        elif request.purpose == "traveler_avatar" and user.account_type != "traveler":
            raise AppError("FORBIDDEN", "Only travelers can upload an avatar.", status_code=403)
        elif request.purpose == "agency_logo" and user.account_type != "agency_owner":
            raise AppError("FORBIDDEN", "Only agency owners can upload an agency logo.", status_code=403)
        elif request.purpose == "agency_verification" and user.account_type != "agency_owner":
            raise AppError("FORBIDDEN", "Only agency owners can upload verification documents.", status_code=403)

        timestamp = int(time.time())
        public_id = f"{request.purpose}/{user.id}/{request.idempotency_key}"
        if request.purpose == "agency_verification" and request.mime_type == "application/pdf":
            public_id += ".pdf"
        if request.purpose == "reservation_upload" and request.prevent_overwrite:
            public_id = self._document_key(user.id, request.field_id, request.idempotency_key, request.mime_type)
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
        if (request.purpose == "reservation_upload" and request.prevent_overwrite) or request.purpose == "agency_verification":
            params["overwrite"] = "false"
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
            if (
                existing.purpose != payload.purpose
                or existing.mime_type != payload.mime_type
                or existing.size_bytes != payload.size_bytes
            ):
                raise AppError("UPLOAD_METADATA_CONFLICT", "The completed upload metadata does not match the stored asset.", status_code=409)
            if payload.purpose == "trip_image" and payload.trip_id is not None:
                self._owned_trip(user.id, payload.trip_id)
            return existing

        if payload.purpose in {"reservation_upload", "agency_verification"}:
            self._verify_reservation_upload(payload)

        now = datetime.now(UTC)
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
            if payload.trip_id is None:
                raise AppError("FILE_ACCESS_DENIED", "Trip images require an owned trip.", status_code=403)
            trip = self._owned_trip(user.id, payload.trip_id, lock=True)
            existing_media = self.db.scalar(
                select(TripMedia).where(
                    TripMedia.trip_id == payload.trip_id,
                    TripMedia.file_asset_id == asset.id,
                )
            )
            if existing_media is not None:
                self.db.rollback()
                return asset
            next_sort_order = self.db.scalar(
                select(func.coalesce(func.max(TripMedia.sort_order), -1) + 1).where(
                    TripMedia.trip_id == payload.trip_id,
                )
            )
            existing_cover = self.db.scalar(
                select(TripMedia).where(
                    TripMedia.trip_id == payload.trip_id,
                    TripMedia.is_cover.is_(True),
                )
            )
            self.db.add(TripMedia(
                id=uuid4(),
                trip_id=payload.trip_id,
                file_asset_id=asset.id,
                sort_order=int(next_sort_order),
                is_cover=existing_cover is None and trip.status == "draft",
                alt_text=None,
                created_at=now,
            ))
        try:
            self.db.commit()
        except Exception as exc:
            self.db.rollback()
            # A simultaneous completion may already own this stored object.
            if payload.purpose == "reservation_upload":
                saved = self.db.scalar(select(FileAsset).where(
                    FileAsset.object_key == payload.public_id, FileAsset.bucket_name == self.settings.cloudinary_cloud_name,
                    FileAsset.storage_provider == "cloudinary", FileAsset.uploaded_by_user_id == user.id,
                ))
                if saved and saved.size_bytes == payload.size_bytes and saved.mime_type == payload.mime_type:
                    return saved
                raise AppError("FILE_METADATA_PERSIST_FAILED", "Could not save the attachment. Please retry.", status_code=503) from exc
            try:
                cloudinary.uploader.destroy(
                    payload.public_id,
                    resource_type=payload.resource_type,
                    type="upload" if payload.purpose == "trip_image" else "authenticated",
                    invalidate=True,
                )
            except Exception:
                _logger.exception("cloudinary_completed_upload_cleanup_failed")
            raise AppError("FILE_METADATA_PERSIST_FAILED", "The image metadata could not be saved.", status_code=500) from exc
        self.db.refresh(asset)
        return asset

    def access_file(self, user: User, file_id: UUID) -> dict[str, object]:
        asset = self.db.get(FileAsset, file_id)
        if asset is None or asset.asset_status != "active":
            raise AppError("FILE_NOT_FOUND", "File was not found.", status_code=404)
        if (asset.visibility != "public" or asset.purpose == "reservation_upload") and not self._private_asset_authorized(user, asset):
            raise AppError("FILE_ACCESS_DENIED", "You are not allowed to access this file.", status_code=403)
        if asset.purpose in {"reservation_upload", "agency_verification"}:
            expires_at = int(time.time()) + PRIVATE_URL_TTL_SECONDS
            return {"file_id": asset.id, "url": self._document_url(asset.object_key, asset.mime_type, expires_at),
                    "expires_at": expires_at, "visibility": "private"}
        resource_type = "image" if asset.mime_type.startswith("image/") else "raw"
        delivery_type = "upload" if asset.visibility == "public" else "authenticated"
        expires_at = None if asset.visibility == "public" else int(time.time()) + PRIVATE_URL_TTL_SECONDS
        url = (
            asset.delivery_url
            if asset.visibility == "public" and asset.delivery_url
            else cloudinary.utils.cloudinary_url(
                asset.object_key,
                resource_type=resource_type,
                type=delivery_type,
                sign_url=asset.visibility != "public",
                secure=self.settings.cloudinary_secure,
                expires_at=expires_at,
            )[0]
        )
        return {"file_id": asset.id, "url": url, "expires_at": expires_at, "visibility": asset.visibility}

    @staticmethod
    def _document_url(public_id: str, mime: str, expires_at: int) -> str:
        # Resolve the original by asset ID, including legacy extensionless raw PDFs.
        resource_type = "image" if mime.startswith("image/") else "raw"
        try:
            resource = cloudinary.api.resource(
                public_id, resource_type=resource_type, type="authenticated"
            )
        except cloudinary.exceptions.NotFound as exc:
            raise AppError(
                "FILE_NOT_FOUND",
                "The attachment is no longer available.",
                status_code=404,
            ) from exc
        except cloudinary.exceptions.Error as exc:
            raise AppError(
                "FILE_UNAVAILABLE",
                "Storage is unavailable. Please retry.",
                status_code=502,
            ) from exc
        params = cloudinary.utils.sign_request(
            {
                "asset_id": resource["asset_id"],
                "timestamp": int(time.time()),
                "expires_at": expires_at,
            },
            {},
        )
        return (
            cloudinary.utils.cloudinary_api_url("download", resource_type="asset")
            + "?"
            + urlencode(params)
        )

    def _verify_reservation_upload(self, payload: UploadCompleteRequest) -> None:
        # The mobile completion request is not proof that the binary was stored.
        url = self._document_url(
            payload.public_id,
            payload.mime_type,
            int(time.time()) + PRIVATE_URL_TTL_SECONDS,
        )
        try:
            with urlopen(url, timeout=15) as response:
                contents = response.read(payload.size_bytes + 1)
        except OSError as exc:
            raise AppError(
                "FILE_UNAVAILABLE",
                "Storage could not verify this attachment. Please retry.",
                status_code=502,
            ) from exc
        signatures = {
            "application/pdf": b"%PDF-",
            "image/jpeg": bytes.fromhex("ffd8ff"),
            "image/png": bytes.fromhex("89504e470d0a1a0a"),
            "image/webp": b"RIFF",
        }
        if (
            len(contents) != payload.size_bytes
            or not contents.startswith(signatures[payload.mime_type])
            or (payload.mime_type == "image/webp" and contents[8:12] != b"WEBP")
        ):
            raise AppError(
                "FILE_METADATA_INVALID",
                "The attachment does not match its declared type or size.",
                status_code=422,
            )

    @staticmethod
    def _document_key(owner: UUID, field_id: UUID, key: UUID, mime: str) -> str:
        extension = ".pdf" if mime == "application/pdf" else ""
        return f"reservation_upload/{owner}/fields/{field_id}/{key}{extension}"

    def _validate_authorized_upload(self, user: User, payload: UploadCompleteRequest) -> None:
        now_timestamp = int(time.time())
        if payload.upload_timestamp > now_timestamp + 30:
            raise AppError("UPLOAD_AUTHORIZATION_INVALID", "The upload authorization timestamp is invalid.", status_code=409)
        if now_timestamp - payload.upload_timestamp > UPLOAD_TTL_SECONDS:
            raise AppError("UPLOAD_AUTHORIZATION_EXPIRED", "The upload authorization has expired.", status_code=409)
        if payload.purpose not in {"trip_image", "reservation_upload", "traveler_avatar", "agency_logo", "agency_verification"}:
            raise AppError("FILE_PURPOSE_INVALID", "This file purpose is not supported.", status_code=422)
        expected_resource_type = "image" if payload.mime_type.startswith("image/") else "raw"
        if payload.resource_type != expected_resource_type:
            raise AppError("FILE_RESOURCE_TYPE_INVALID", "The resource type does not match the file type.", status_code=422)
        expected_suffix = f"{payload.purpose}/{user.id}/{payload.idempotency_key}"
        if payload.purpose == "agency_verification" and payload.mime_type == "application/pdf":
            expected_suffix += ".pdf"
        folder = self.settings.cloudinary_upload_folder.strip("/")
        if payload.purpose == "reservation_upload" and payload.prevent_overwrite:
            expected_suffix = self._document_key(user.id, payload.field_id, payload.idempotency_key, payload.mime_type)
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
            self._validate_reservation_file_field(payload.trip_id, payload.field_id, payload.mime_type, payload.size_bytes)
        elif payload.purpose == "traveler_avatar" and user.account_type != "traveler":
            raise AppError("FORBIDDEN", "Only travelers can upload an avatar.", status_code=403)
        elif payload.purpose == "agency_logo" and user.account_type != "agency_owner":
            raise AppError("FORBIDDEN", "Only agency owners can upload an agency logo.", status_code=403)
        elif payload.purpose == "agency_verification" and user.account_type != "agency_owner":
            raise AppError("FORBIDDEN", "Only agency owners can upload verification documents.", status_code=403)

        delivery_type = "upload" if payload.purpose == "trip_image" else "authenticated"
        signed_params = {
            "folder": folder,
            "public_id": expected_suffix,
            "tags": f"safra,{payload.purpose}",
            "timestamp": payload.upload_timestamp,
            "type": delivery_type,
            **({"context": f"trip_id={payload.trip_id}|field_id={payload.field_id}"} if payload.purpose == "reservation_upload" else {}),
        }
        if (payload.purpose == "reservation_upload" and payload.prevent_overwrite) or payload.purpose == "agency_verification":
            signed_params["overwrite"] = "false"
        expected_signature = cloudinary.utils.api_sign_request(signed_params, self.settings.cloudinary_api_secret)
        if payload.signature != expected_signature:
            raise AppError("UPLOAD_AUTHORIZATION_INVALID", "The upload signature is invalid.", status_code=409)

    def _validate_reservation_file_field(self, trip_id: UUID, field_id: UUID | None, mime_type: str, size_bytes: int) -> None:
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
        limit = (field.validation_json or {}).get("max_size_bytes")
        if isinstance(limit, (int, float)) and size_bytes > limit:
            raise AppError("FILE_TOO_LARGE", "This attachment exceeds the question size limit.", status_code=422)
        if field.allowed_mime_types and mime_type not in field.allowed_mime_types:
            raise AppError("FILE_TYPE_NOT_ALLOWED", "This file type is not allowed by the registration field.", status_code=422)

    def _owned_trip(self, owner_id: UUID, trip_id: UUID, *, lock: bool = False) -> Trip:
        query = select(Trip).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
            Trip.id == trip_id,
            AgencyProfile.owner_user_id == owner_id,
            AgencyProfile.removed_at.is_(None), Trip.removed_at.is_(None),
        )
        if lock:
            query = query.with_for_update(of=Trip)
        trip = self.db.scalar(query)
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        if trip.status not in {"draft", "published"}:
            raise AppError("TRIP_STATE_CONFLICT", "Trip images can only be changed for draft or published trips.", status_code=409)
        return trip

    def _private_asset_authorized(self, user: User, asset: FileAsset) -> bool:
        if asset.uploaded_by_user_id == user.id:
            return True
        if asset.purpose == "reservation_upload" and user.account_type == "traveler":
            return False
        if user.account_type != "agency_owner":
            return False
        agency_id = self.db.scalar(select(AgencyProfile.id).where(AgencyProfile.owner_user_id == user.id))
        if agency_id is None:
            return False
        if asset.purpose == "traveler_avatar":
            return self.db.scalar(
                select(Reservation.id)
                .join(Trip, Trip.id == Reservation.trip_id)
                .join(TravelerProfile, TravelerProfile.user_id == Reservation.booker_user_id)
                .where(
                    Trip.agency_id == agency_id,
                    TravelerProfile.avatar_asset_id == asset.id,
                )
                .limit(1)
            ) is not None
        if asset.purpose != "reservation_upload":
            trip_media_access = self.db.scalar(
                select(TripMedia.trip_id)
                .join(Trip, Trip.id == TripMedia.trip_id)
                .where(
                    TripMedia.file_asset_id == asset.id,
                    Trip.agency_id == agency_id,
                )
                .limit(1)
            )
            if trip_media_access is not None:
                return True
        return self.db.scalar(
            select(Reservation.id)
            .join(ReservationAnswer, ReservationAnswer.reservation_id == Reservation.id)
            .join(ReservationAnswerFile, ReservationAnswerFile.answer_id == ReservationAnswer.id)
            .join(Trip, Trip.id == Reservation.trip_id)
            .where(
                ReservationAnswerFile.file_asset_id == asset.id,
                Trip.agency_id == agency_id,
            )
            .limit(1)
        ) is not None
