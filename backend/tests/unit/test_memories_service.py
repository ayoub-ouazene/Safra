from datetime import datetime, timedelta, timezone
from types import SimpleNamespace
from uuid import uuid4

import pytest

from app.core.errors import AppError
from app.db.models_trips import TripMemories
from app.modules.memories import service as memories_service
from app.modules.memories.schemas import MemoriesPublishRequest


def test_drive_folder_link_accepts_folder_and_resource_key():
    folder_id, key, url = memories_service.parse_drive_folder_url(
        "https://drive.google.com/drive/u/0/folders/abcdefghij123456?resourcekey=key_123&usp=sharing"
    )
    assert folder_id == "abcdefghij123456"
    assert key == "key_123"
    assert url == "https://drive.google.com/drive/folders/abcdefghij123456?resourcekey=key_123"


@pytest.mark.parametrize("url", [
    "http://drive.google.com/drive/folders/abcdefghij123456",
    "https://drive.google.com.evil.test/drive/folders/abcdefghij123456",
    "https://drive.google.com/file/d/abcdefghij123456/view",
    "https://drive.google.com:444/drive/folders/abcdefghij123456",
    "https://drive.google.com/drive/folders/notvalid",
])
def test_drive_folder_link_rejects_unsafe_or_wrong_links(url):
    with pytest.raises(AppError) as error:
        memories_service.parse_drive_folder_url(url)
    assert error.value.code == "INVALID_MEMORIES_LINK"


class _Session:
    def __init__(self, recipient_ids):
        self.recipient_ids = recipient_ids
        self.memories = None
        self.commits = 0

    def get(self, model, key):
        return self.memories if model is TripMemories else None

    def scalars(self, query):
        return iter(self.recipient_ids)

    def add(self, item):
        if isinstance(item, TripMemories):
            self.memories = item

    def commit(self):
        self.commits += 1

    def refresh(self, item):
        pass


def test_publish_notifies_once_and_keeps_drive_url_out_of_push(monkeypatch):
    owner_id, trip_id, traveler_id = uuid4(), uuid4(), uuid4()
    db = _Session([traveler_id, traveler_id])
    trip = SimpleNamespace(
        id=trip_id, agency_id=uuid4(), agency=SimpleNamespace(agency_name="Atlas"),
        title="Desert weekend", status="published",
        ends_at=datetime.now(timezone.utc) - timedelta(hours=1),
    )
    monkeypatch.setattr(memories_service.MemoriesService, "_owned_trip", lambda *args, **kwargs: trip)
    monkeypatch.setattr(memories_service, "check_public_access", lambda *args: "public")
    sent = []
    monkeypatch.setattr(memories_service, "add_notification", lambda session, item: sent.append(item))
    service = memories_service.MemoriesService(db)
    payload = MemoriesPublishRequest(folder_url="https://drive.google.com/drive/folders/abcdefghij123456")

    service.publish(owner_id, trip_id, payload)
    assert len(sent) == 1
    assert sent[0].notification_type == "trip_memories"
    assert sent[0].recipient_user_id == traveler_id
    assert "drive.google.com" not in str(sent[0].data_json)

    service.publish(owner_id, trip_id, payload)
    assert len(sent) == 1
    assert db.commits == 2


def test_publish_rejects_trip_before_it_ends(monkeypatch):
    db = _Session([])
    trip = SimpleNamespace(
        status="published", ends_at=datetime.now(timezone.utc) + timedelta(days=1),
    )
    monkeypatch.setattr(memories_service.MemoriesService, "_owned_trip", lambda *args, **kwargs: trip)
    service = memories_service.MemoriesService(db)
    with pytest.raises(AppError) as error:
        service.publish(uuid4(), uuid4(), MemoriesPublishRequest(folder_url="https://drive.google.com/drive/folders/abcdefghij123456"))
    assert error.value.code == "TRIP_NOT_FINISHED"


def test_public_folder_photos_are_listed_with_pagination(monkeypatch):
    captured = {}

    class _Response:
        def raise_for_status(self):
            pass

        def json(self):
            return {
                "files": [{
                    "id": "photo123456", "name": "Sunset.jpg",
                    "thumbnailLink": "https://drive.google.com/thumbnail/example",
                    "webViewLink": "https://drive.google.com/file/d/photo123456/view",
                }],
                "nextPageToken": "next-page",
            }

    class _Client:
        def __init__(self, **kwargs):
            pass

        def __enter__(self):
            return self

        def __exit__(self, *args):
            pass

        def get(self, url, params, headers):
            captured.update(url=url, params=params, headers=headers)
            return _Response()

    monkeypatch.setattr(memories_service, "_drive_api_key", lambda: "test-key")
    monkeypatch.setattr(memories_service.httpx, "Client", _Client)
    monkeypatch.setattr(
        memories_service.MemoriesService, "_traveler_memories",
        lambda *args: SimpleNamespace(folder_id="abcdefghij123456", resource_key=None, access_status="public"),
    )
    page = memories_service.MemoriesService(_Session([])).list_photos(uuid4(), uuid4(), "current-page")
    assert page.gallery_available is True
    assert page.photos[0].name == "Sunset.jpg"
    assert page.next_page_token == "next-page"
    assert captured["params"]["pageToken"] == "current-page"
    assert captured["params"]["pageSize"] == 60


def test_full_photo_requires_membership_in_shared_folder(monkeypatch):
    folder_id = "abcdefghij123456"
    photo_id = "photo123456"
    media_requested = []

    class _Response:
        status_code = 200
        headers = {"content-type": "image/jpeg"}

        def __init__(self, payload=None):
            self.payload = payload

        def json(self):
            return self.payload

        def iter_bytes(self, chunk_size):
            yield b"original image"

        def close(self):
            pass

    class _Client:
        def __init__(self, **kwargs):
            pass

        def get(self, url, params, headers):
            if url.endswith(photo_id):
                return _Response({"name": "Sunset.jpg", "mimeType": "image/jpeg", "size": "14"})
            assert f"'{folder_id}' in parents" in params["q"]
            return _Response({"files": []})

        def build_request(self, *args, **kwargs):
            media_requested.append(True)

        def close(self):
            pass

    monkeypatch.setattr(memories_service, "_drive_api_key", lambda: "test-key")
    monkeypatch.setattr(memories_service.httpx, "Client", _Client)
    monkeypatch.setattr(
        memories_service.MemoriesService, "_traveler_memories",
        lambda *args: SimpleNamespace(folder_id=folder_id, resource_key=None),
    )
    with pytest.raises(AppError) as error:
        memories_service.MemoriesService(_Session([])).open_photo(uuid4(), uuid4(), photo_id)
    assert error.value.code == "MEMORIES_PHOTO_NOT_FOUND"
    assert media_requested == []
