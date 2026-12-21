from datetime import UTC, datetime, timedelta
from io import BytesIO
from unittest.mock import patch
from uuid import UUID, uuid4

from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool
from test_trip_service import StringList

from app.core.config import get_settings
from conftest import install_registration, register_verified
from app.core.dependencies import get_db
from app.db.models import AgencyProfile, Base, TravelerProfile, User, UserSession
from app.db.models_files import FileAsset
from app.db.models_reservations import Reservation, TripFormVersion
from app.db.models_trips import Trip, TripMedia
from app.main import app


class FakeUploadResult(dict):
    pass


def make_client(monkeypatch):
    engine = create_engine(
        "sqlite+pysqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    for column in (
        Trip.__table__.c.included_services,
        Trip.__table__.c.excluded_services,
    ):
        monkeypatch.setattr(column, "type", StringList())
        monkeypatch.setattr(column, "server_default", None)
    Base.metadata.create_all(
        engine,
        tables=[
            User.__table__,
            TravelerProfile.__table__,
            AgencyProfile.__table__,
            UserSession.__table__,
            FileAsset.__table__,
            Trip.__table__,
            TripMedia.__table__,
            Reservation.__table__,
            TripFormVersion.__table__,
        ],
    )
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        with factory() as session:
            yield session

    monkeypatch.setenv(
        "SECRET_KEY", "test-secret-that-is-long-enough-for-unit-tests-123456"
    )
    monkeypatch.setenv("CLOUDINARY_CLOUD_NAME", "safra-test")
    monkeypatch.setenv("CLOUDINARY_API_KEY", "test-api-key")
    monkeypatch.setenv("CLOUDINARY_API_SECRET", "test-api-secret")
    monkeypatch.setenv("CLOUDINARY_UPLOAD_FOLDER", "safra")
    get_settings.cache_clear()
    app.dependency_overrides[get_db] = override_get_db
    install_registration(app, factory)
    return engine, factory


def register_agency(client: TestClient) -> dict[str, str]:
    response = register_verified(
        client, "agency",
        json={
            "email": f"image-{uuid4().hex[:8]}@example.com",
            "password": "A-strong-test-password-123!",
            "agency_name": "Image Agency",
            "contact_phone_e164": "+213555123456",
        },
    )
    assert response.status_code == 201
    return {"Authorization": f"Bearer {response.json()['access_token']}"}


def test_profile_image_upload_can_be_attached_to_both_profiles(monkeypatch):
    engine, _ = make_client(monkeypatch)
    try:
        with TestClient(app) as client:
            agency_headers = register_agency(client)
            traveler = register_verified(client, "traveler", json={
                "email": "photo-traveler@example.com",
                "password": "A-strong-test-password-123!",
                "first_name": "Photo", "last_name": "Traveler",
                "phone_e164": "+213555123457",
                "date_of_birth": "1998-03-12", "home_wilaya_code": "16",
            })
            assert traveler.status_code == 201
            traveler_headers = {"Authorization": f"Bearer {traveler.json()['access_token']}"}
            for purpose, headers, path, field in [
                ("agency_logo", agency_headers, "/api/v1/agency/me", "logo_asset_id"),
                ("traveler_avatar", traveler_headers, "/api/v1/me/traveler-profile", "avatar_asset_id"),
            ]:
                result = FakeUploadResult(
                    public_id=f"{purpose}/test/{uuid4()}",
                    secure_url=f"https://res.cloudinary.com/test/image/authenticated/{uuid4()}.jpg",
                    width=800, height=800, format="jpg",
                )
                with patch("app.modules.files.service.cloudinary.uploader.upload", return_value=result):
                    upload = client.post(
                        "/api/v1/files/upload-image", headers=headers,
                        data={"purpose": purpose},
                        files={"image": ("profile.jpg", b"fake-image", "image/jpeg")},
                    )
                assert upload.status_code == 200, upload.text
                asset_id = upload.json()["file_id"]
                update = client.patch(path, headers=headers, json={field: asset_id})
                assert update.status_code == 200, update.text
                assert update.json()[field] == asset_id
                assert client.get(path, headers=headers).json()[field] == asset_id
    finally:
        app.dependency_overrides.clear()
        get_settings.cache_clear()
        engine.dispose()


def test_direct_image_upload_persists_metadata_and_returns_url(monkeypatch):
    engine, factory = make_client(monkeypatch)
    try:
        with TestClient(app) as client:
            headers = register_agency(client)
            trip = client.post(
                "/api/v1/agency/trips",
                headers=headers,
                json={
                    "title": "Image trip",
                    "description": "Description",
                    "category_code": "sahara",
                    "departure_wilaya_code": "16",
                    "departure_city": "Algiers",
                    "departure_location": "Station",
                    "destination_wilaya_code": "01",
                    "destination_city": "Adrar",
                    "destination_location": "Town",
                    "starts_at": (datetime.now(UTC) + timedelta(days=2)).isoformat(),
                    "ends_at": (datetime.now(UTC) + timedelta(days=3)).isoformat(),
                    "duration_days": 2,
                    "price_per_person_dzd": "1000",
                    "capacity": 5,
                },
            )
            assert trip.status_code == 201, trip.text
            trip_id = trip.json()["id"]
            result = FakeUploadResult(
                public_id="trip_image/test/image-1",
                secure_url="https://res.cloudinary.com/test/image/upload/trip_image/test/image-1.jpg",
                url="http://res.cloudinary.com/test/image/upload/trip_image/test/image-1.jpg",
                width=1200,
                height=800,
                format="jpg",
            )
            with patch(
                "app.modules.files.service.cloudinary.uploader.upload",
                return_value=result,
            ):
                response = client.post(
                    "/api/v1/files/upload-image",
                    headers=headers,
                    data={"purpose": "trip_image", "trip_id": trip_id},
                    files={"image": ("cover.jpg", b"fake-image", "image/jpeg")},
                )
            assert response.status_code == 200, response.text
            payload = response.json()
            assert payload["url"] == result["secure_url"]
            assert payload["width_px"] == 1200
            assert payload["height_px"] == 800
            with factory() as session:
                asset = session.get(FileAsset, UUID(payload["file_id"]))
                assert asset is not None
                assert asset.delivery_url == result["secure_url"]
                assert asset.width_px == 1200
                media = session.query(TripMedia).filter_by(trip_id=UUID(trip_id)).one()
                assert media.file_asset_id == asset.id
                assert media.is_cover
            cover = f"/api/v1/agency/trips/{trip_id}/cover"
            assert (
                client.get(cover, headers=headers).json()["file_id"]
                == payload["file_id"]
            )
            assert client.get(cover, headers=register_agency(client)).status_code == 404
            with patch(
                "app.modules.files.service.cloudinary.uploader.upload",
                return_value=result,
            ) as upload:
                form = {
                    "purpose": "trip_image",
                    "trip_id": trip_id,
                    "is_cover": "true",
                    "replace_cover_id": payload["file_id"],
                }
                image = {"image": ("replacement.jpg", b"replacement", "image/jpeg")}
                replaced = client.post(
                    "/api/v1/files/upload-image",
                    headers=headers,
                    data=form,
                    files=image,
                )
                assert replaced.status_code == 200, replaced.text
                assert (
                    client.get(cover, headers=headers).json()["file_id"]
                    == replaced.json()["file_id"]
                )
                assert (
                    client.post(
                        "/api/v1/files/upload-image",
                        headers=headers,
                        data=form,
                        files=image,
                    ).status_code
                    == 409
                )
                assert upload.call_count == 1
            with factory() as session:
                assert (
                    session.query(TripMedia).filter_by(trip_id=UUID(trip_id)).count()
                    == 1
                )
            cancelled = client.post(f"/api/v1/agency/trips/{trip_id}/cancel", headers=headers)
            assert cancelled.status_code == 200, cancelled.text
            with patch("app.modules.files.service.cloudinary.uploader.upload") as upload:
                blocked = client.post(
                    "/api/v1/files/upload-image",
                    headers=headers,
                    data={**form, "replace_cover_id": replaced.json()["file_id"]},
                    files=image,
                )
                assert blocked.status_code == 409, blocked.text
                assert blocked.json()["error"]["code"] == "TRIP_STATE_CONFLICT"
                upload.assert_not_called()
            assert client.get(cover, headers=headers).json()["file_id"] == replaced.json()["file_id"]
    finally:
        app.dependency_overrides.clear()
        get_settings.cache_clear()
        engine.dispose()


def test_direct_image_upload_rejects_unsupported_type(monkeypatch):
    engine, _ = make_client(monkeypatch)
    try:
        with TestClient(app) as client:
            headers = register_agency(client)
            response = client.post(
                "/api/v1/files/upload-image",
                headers=headers,
                data={"purpose": "agency_logo"},
                files={"image": ("logo.gif", b"gif", "image/gif")},
            )
            assert response.status_code == 422
            assert response.json()["error"]["code"] == "FILE_TYPE_NOT_ALLOWED"
    finally:
        app.dependency_overrides.clear()
        get_settings.cache_clear()
        engine.dispose()


def test_direct_image_upload_rejects_large_file(monkeypatch):
    engine, _ = make_client(monkeypatch)
    try:
        with TestClient(app) as client:
            headers = register_agency(client)
            response = client.post(
                "/api/v1/files/upload-image",
                headers=headers,
                data={"purpose": "agency_logo"},
                files={
                    "image": (
                        "logo.jpg",
                        BytesIO(b"x" * (10 * 1024 * 1024 + 1)),
                        "image/jpeg",
                    )
                },
            )
            assert response.status_code == 422
            assert response.json()["error"]["code"] == "FILE_TOO_LARGE"
    finally:
        app.dependency_overrides.clear()
        get_settings.cache_clear()
        engine.dispose()
