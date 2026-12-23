"""Post-trip memories. Drive hosts all media; Safra stores only the folder link."""

from datetime import datetime, timezone
from urllib.parse import parse_qs, urlsplit
from uuid import UUID, uuid4
import re
from collections.abc import Iterator

import httpx
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import get_settings
from app.core.errors import AppError
from app.db.models import AgencyProfile, Notification
from app.db.models_reservations import Reservation
from app.db.models_trips import Trip, TripMemories
from app.modules.memories.schemas import MemoriesPhoto, MemoriesPhotosResponse, MemoriesPublishRequest
from app.modules.notifications.enqueue import add_notification

_FOLDER_ID = re.compile(r"^[A-Za-z0-9_-]{10,160}$")
_DRIVE_FILES_URL = "https://www.googleapis.com/drive/v3/files"
_MAX_PHOTO_BYTES = 25 * 1024 * 1024


def parse_drive_folder_url(raw: str) -> tuple[str, str | None, str]:
    """Accept only Google Drive folder URLs; never fetch an arbitrary submitted host."""
    url = raw.strip()
    try:
        parts = urlsplit(url)
        valid_host = parts.scheme == "https" and parts.hostname == "drive.google.com" and not parts.username and not parts.password and parts.port is None
    except ValueError:
        valid_host = False
    if not valid_host:
        raise AppError("INVALID_MEMORIES_LINK", "Use an HTTPS Google Drive folder link.", status_code=422)
    segments = [segment for segment in parts.path.split("/") if segment]
    folder_id = None
    if len(segments) >= 3 and segments[0] == "drive" and segments[1] == "folders":
        folder_id = segments[2]
    elif len(segments) >= 5 and segments[:2] == ["drive", "u"] and segments[3] == "folders":
        folder_id = segments[4]
    elif parts.path == "/open":
        folder_id = parse_qs(parts.query).get("id", [None])[0]
    if not folder_id or not _FOLDER_ID.fullmatch(folder_id):
        raise AppError("INVALID_MEMORIES_LINK", "Use a Google Drive folder link, not a file link.", status_code=422)
    resource_key = parse_qs(parts.query).get("resourcekey", [None])[0]
    if resource_key is not None and (len(resource_key) > 256 or not re.fullmatch(r"[A-Za-z0-9_-]+", resource_key)):
        raise AppError("INVALID_MEMORIES_LINK", "The Drive link has an invalid resource key.", status_code=422)
    canonical = f"https://drive.google.com/drive/folders/{folder_id}"
    if resource_key:
        canonical += f"?resourcekey={resource_key}"
    return folder_id, resource_key, canonical


def _drive_api_key() -> str | None:
    secret = get_settings().google_drive_api_key
    return secret.get_secret_value().strip() if secret else None


def _drive_headers(folder_id: str, resource_key: str | None) -> dict[str, str]:
    return {"X-Goog-Drive-Resource-Keys": f"{folder_id}/{resource_key}"} if resource_key else {}


def _utc(value: datetime) -> datetime:
    return value.replace(tzinfo=timezone.utc) if value.tzinfo is None else value.astimezone(timezone.utc)


def check_public_access(folder_id: str, resource_key: str | None) -> str:
    key = _drive_api_key()
    if not key:
        return "unchecked"
    try:
        with httpx.Client(timeout=6) as client:
            response = client.get(
                f"{_DRIVE_FILES_URL}/{folder_id}",
                params={"fields": "id,mimeType", "key": key, **({"resourceKey": resource_key} if resource_key else {})},
                headers=_drive_headers(folder_id, resource_key),
            )
        if response.status_code == 200:
            return "public" if response.json().get("mimeType") == "application/vnd.google-apps.folder" else "invalid"
        if response.status_code in {401, 403, 404}:
            return "restricted_or_missing"
    except (httpx.HTTPError, ValueError):
        pass
    return "unchecked"


class MemoriesService:
    def __init__(self, db: Session) -> None:
        self.db = db

    def _owned_trip(self, owner_user_id: UUID, trip_id: UUID, *, lock: bool = False) -> Trip:
        query = select(Trip).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
            Trip.id == trip_id, AgencyProfile.owner_user_id == owner_user_id,
            Trip.removed_at.is_(None), AgencyProfile.removed_at.is_(None),
        )
        trip = self.db.scalar(query.with_for_update() if lock else query)
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        return trip

    def _traveler_memories(self, traveler_user_id: UUID, trip_id: UUID) -> TripMemories:
        trip = self.db.get(Trip, trip_id)
        if trip is None or trip.removed_at is not None or trip.status == "cancelled":
            raise AppError("MEMORIES_NOT_FOUND", "Trip memories are unavailable.", status_code=404)
        permitted = self.db.scalar(select(Reservation.id).where(
            Reservation.trip_id == trip_id,
            Reservation.booker_user_id == traveler_user_id,
            Reservation.status.in_(("confirmed", "cancellation_requested")),
        ))
        if permitted is None:
            raise AppError("MEMORIES_ACCESS_DENIED", "Trip memories are available to confirmed participants.", status_code=403)
        memories = self.db.get(TripMemories, trip_id)
        if memories is None:
            raise AppError("MEMORIES_NOT_FOUND", "Trip memories have not been shared yet.", status_code=404)
        return memories

    def get_for_agency(self, owner_user_id: UUID, trip_id: UUID) -> TripMemories:
        self._owned_trip(owner_user_id, trip_id)
        memories = self.db.get(TripMemories, trip_id)
        if memories is None:
            raise AppError("MEMORIES_NOT_FOUND", "Trip memories have not been shared yet.", status_code=404)
        return memories

    def get_for_traveler(self, traveler_user_id: UUID, trip_id: UUID) -> TripMemories:
        return self._traveler_memories(traveler_user_id, trip_id)

    def publish(self, owner_user_id: UUID, trip_id: UUID, data: MemoriesPublishRequest) -> TripMemories:
        trip = self._owned_trip(owner_user_id, trip_id, lock=True)
        now = datetime.now(timezone.utc)
        if trip.status in {"draft", "cancelled", "archived"} or _utc(trip.ends_at) > now:
            raise AppError("TRIP_NOT_FINISHED", "Memories can be shared after a non-cancelled trip ends.", status_code=409)
        folder_id, resource_key, canonical = parse_drive_folder_url(data.folder_url)
        access_status = check_public_access(folder_id, resource_key)
        if access_status == "invalid":
            raise AppError("INVALID_MEMORIES_LINK", "This link does not point to a Drive folder.", status_code=422)
        memories = self.db.get(TripMemories, trip_id)
        first_publish = memories is None
        message = data.message.strip() if data.message else None
        if memories is None:
            memories = TripMemories(
                trip_id=trip_id, folder_url=canonical, folder_id=folder_id,
                resource_key=resource_key, message=message or None,
                access_status=access_status, published_at=now, updated_at=now,
            )
            self.db.add(memories)
        else:
            memories.folder_url = canonical
            memories.folder_id = folder_id
            memories.resource_key = resource_key
            memories.message = message or None
            memories.access_status = access_status
            memories.updated_at = now
        if first_publish:
            recipients = set(self.db.scalars(select(Reservation.booker_user_id).where(
                Reservation.trip_id == trip_id,
                Reservation.status.in_(("confirmed", "cancellation_requested")),
            )))
            agency_name = trip.agency.agency_name
            for recipient_id in recipients:
                add_notification(self.db, Notification(
                    id=uuid4(), recipient_user_id=recipient_id,
                    notification_type="trip_memories",
                    title="Trip memories are ready",
                    body=f"{agency_name} shared photos from {trip.title}.",
                    data_json={"trip_id": str(trip_id), "memories": True},
                    related_trip_id=trip_id, created_at=now,
                ))
        self.db.commit()
        self.db.refresh(memories)
        return memories

    def remove(self, owner_user_id: UUID, trip_id: UUID) -> None:
        self._owned_trip(owner_user_id, trip_id, lock=True)
        memories = self.db.get(TripMemories, trip_id)
        if memories is None:
            return
        self.db.delete(memories)
        self.db.commit()

    def list_photos(self, traveler_user_id: UUID, trip_id: UUID, page_token: str | None) -> MemoriesPhotosResponse:
        memories = self._traveler_memories(traveler_user_id, trip_id)
        key = _drive_api_key()
        if not key:
            return MemoriesPhotosResponse(photos=[], gallery_available=False)
        if memories.access_status != "public" and check_public_access(memories.folder_id, memories.resource_key) != "public":
            return MemoriesPhotosResponse(photos=[], gallery_available=False)
        params = {
            "key": key,
            "q": f"'{memories.folder_id}' in parents and trashed = false and mimeType contains 'image/'",
            "fields": "nextPageToken,files(id,name,mimeType,thumbnailLink,webViewLink)",
            "pageSize": 60,
            "orderBy": "name",
        }
        if page_token:
            params["pageToken"] = page_token
        try:
            with httpx.Client(timeout=8) as client:
                response = client.get(
                    _DRIVE_FILES_URL, params=params,
                    headers=_drive_headers(memories.folder_id, memories.resource_key),
                )
            response.raise_for_status()
            payload = response.json()
        except (httpx.HTTPError, ValueError):
            return MemoriesPhotosResponse(photos=[], gallery_available=False)
        return MemoriesPhotosResponse(
            photos=[MemoriesPhoto(
                id=file["id"], name=file.get("name", "Photo"),
                thumbnail_url=re.sub(r"=s\d+\b", "=s800", file.get("thumbnailLink") or "") or None,
                open_url=file.get("webViewLink") or f"https://drive.google.com/file/d/{file['id']}/view",
            ) for file in payload.get("files", []) if file.get("id")],
            next_page_token=payload.get("nextPageToken"),
        )

    def open_photo(self, traveler_user_id: UUID, trip_id: UUID, photo_id: str) -> tuple[str, Iterator[bytes]]:
        memories = self._traveler_memories(traveler_user_id, trip_id)
        key = _drive_api_key()
        if not key:
            raise AppError("MEMORIES_GALLERY_UNAVAILABLE", "The photo gallery is unavailable.", status_code=503)
        if not _FOLDER_ID.fullmatch(photo_id):
            raise AppError("MEMORIES_PHOTO_NOT_FOUND", "Photo was not found.", status_code=404)
        headers = _drive_headers(memories.folder_id, memories.resource_key)
        client = httpx.Client(timeout=25, follow_redirects=True)
        try:
            metadata_response = client.get(
                f"{_DRIVE_FILES_URL}/{photo_id}",
                params={"key": key, "fields": "id,name,mimeType,size,resourceKey,capabilities(canDownload)"},
                headers=headers,
            )
            if metadata_response.status_code != 200:
                raise AppError("MEMORIES_PHOTO_NOT_FOUND", "Photo was not found.", status_code=404)
            metadata = metadata_response.json()
            try:
                size = int(metadata.get("size", 0))
            except (TypeError, ValueError):
                size = 0
            mime_type = metadata.get("mimeType", "")
            if not mime_type.startswith("image/") or not 0 < size <= _MAX_PHOTO_BYTES or metadata.get("capabilities", {}).get("canDownload") is False:
                raise AppError("MEMORIES_PHOTO_NOT_FOUND", "Photo was not found or is too large.", status_code=404)
            # Public file metadata can omit `parents` on files.get, so prove folder
            # membership with a constrained list query before returning any bytes.
            name = str(metadata.get("name", ""))
            escaped_name = name.replace("\\", "\\\\").replace("'", "\\'")
            membership = client.get(
                _DRIVE_FILES_URL,
                params={
                    "key": key,
                    "q": f"'{memories.folder_id}' in parents and name = '{escaped_name}' and trashed = false",
                    "fields": "files(id)", "pageSize": 1000,
                },
                headers=headers,
            )
            if membership.status_code != 200 or photo_id not in {file.get("id") for file in membership.json().get("files", [])}:
                raise AppError("MEMORIES_PHOTO_NOT_FOUND", "Photo was not found in this trip's folder.", status_code=404)
            if metadata.get("resourceKey"):
                keys = headers.get("X-Goog-Drive-Resource-Keys", "")
                headers["X-Goog-Drive-Resource-Keys"] = f"{keys},{photo_id}/{metadata['resourceKey']}".lstrip(",")
            request = client.build_request(
                "GET", f"{_DRIVE_FILES_URL}/{photo_id}",
                params={"key": key, "alt": "media"}, headers=headers,
            )
            response = client.send(request, stream=True)
            if response.status_code != 200 or not response.headers.get("content-type", "").startswith("image/"):
                response.close()
                raise AppError("MEMORIES_PHOTO_UNAVAILABLE", "Photo could not be opened.", status_code=502)
        except (httpx.HTTPError, ValueError) as exc:
            client.close()
            raise AppError("MEMORIES_PHOTO_UNAVAILABLE", "Photo could not be opened.", status_code=502) from exc
        except Exception:
            client.close()
            raise

        def chunks() -> Iterator[bytes]:
            received = 0
            try:
                for chunk in response.iter_bytes(chunk_size=64 * 1024):
                    received += len(chunk)
                    if received > _MAX_PHOTO_BYTES:
                        break
                    yield chunk
            finally:
                response.close()
                client.close()

        return mime_type, chunks()
