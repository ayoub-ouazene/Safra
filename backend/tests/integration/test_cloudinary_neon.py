import base64
import os
from io import BytesIO
from uuid import uuid4

import cloudinary.uploader
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker

from app.core.config import get_settings
from conftest import install_registration, register_verified
from app.core.dependencies import get_db
from app.main import app


@pytest.fixture
def live_client(monkeypatch):
    database_url = os.getenv("DATABASE_URL")
    required = ("CLOUDINARY_CLOUD_NAME", "CLOUDINARY_API_KEY", "CLOUDINARY_API_SECRET")
    if not database_url or "pooler" in database_url:
        pytest.skip("Direct DATABASE_URL is required")
    if not all(os.getenv(name) for name in required):
        pytest.skip("Cloudinary credentials are required")
    engine = create_engine(database_url, pool_pre_ping=True, connect_args={"connect_timeout": 15})
    factory = sessionmaker(bind=engine, autoflush=False, expire_on_commit=False)

    def override_get_db():
        with factory() as session:
            yield session

    monkeypatch.setenv("SECRET_KEY", os.environ.get("SECRET_KEY", "integration-test-secret"))
    get_settings.cache_clear()
    app.dependency_overrides[get_db] = override_get_db
    install_registration(app, factory)
    with TestClient(app) as client:
        yield client, factory
    app.dependency_overrides.clear()
    get_settings.cache_clear()
    engine.dispose()


def test_real_cloudinary_upload_neon_metadata_and_authorized_access(live_client):
    client, factory = live_client
    suffix = uuid4().hex[:12]
    email = f"cloudinary-{suffix}@example.com"
    public_id = None
    file_id = None
    try:
        registered = register_verified(
            client, "traveler",
            json={
                "email": email,
                "password": "A-strong-test-password-123!",
                "first_name": "Cloudinary Integration",
                "last_name": "Traveler",
                "phone_e164": f"+2135{uuid4().int % 100000000:08d}",
                "date_of_birth": "1998-03-12",
                "home_wilaya_code": "16",
            },
        )
        assert registered.status_code == 201, registered.text
        headers = {"Authorization": f"Bearer {registered.json()['access_token']}"}

        authorized = client.post("/api/v1/files/presign-upload", headers=headers, json={
            "original_filename": "avatar.png",
            "mime_type": "image/png",
            "size_bytes": 68,
            "purpose": "traveler_avatar",
            "idempotency_key": str(uuid4()),
        })
        assert authorized.status_code == 200, authorized.text
        auth = authorized.json()
        public_id = auth["public_id"]

        png = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=")
        uploaded = cloudinary.uploader.upload(
            BytesIO(png),
            api_key=auth["api_key"],
            cloud_name=auth["cloud_name"],
            api_secret=os.environ["CLOUDINARY_API_SECRET"],
            public_id=public_id.removeprefix(auth["folder"] + "/"),
            folder=auth["folder"],
            timestamp=auth["timestamp"],
            signature=auth["signature"],
            type=auth["delivery_type"],
            resource_type=auth["resource_type"],
            invalidate=True,
        )
        assert uploaded["public_id"] == public_id

        completed = client.post("/api/v1/files/complete-upload", headers=headers, json={
            "public_id": public_id,
            "resource_type": auth["resource_type"],
            "original_filename": "avatar.png",
            "mime_type": "image/png",
            "size_bytes": len(png),
            "purpose": "traveler_avatar",
            "signature": auth["signature"],
            "upload_timestamp": auth["timestamp"],
            "idempotency_key": auth["public_id"].rsplit("/", 1)[-1],
        })
        assert completed.status_code == 200, completed.text
        file_id = completed.json()["file_id"]

        access = client.get(f"/api/v1/files/{file_id}/access", headers=headers)
        assert access.status_code == 200, access.text
        assert access.json()["visibility"] == "private"
        assert access.json()["expires_at"] is not None

        with factory() as session:
            row = session.execute(text("SELECT object_key, purpose, visibility FROM file_assets WHERE id = :id"), {"id": file_id}).one()
            assert row.object_key == public_id
            assert row.purpose == "traveler_avatar"
            assert row.visibility == "private"
    finally:
        if public_id:
            try:
                cloudinary.uploader.destroy(public_id, resource_type="image", type="authenticated", invalidate=True)
            except Exception:
                pass
        with factory() as session:
            if file_id:
                session.execute(text("DELETE FROM file_assets WHERE id = :id"), {"id": file_id})
            session.execute(text("DELETE FROM user_sessions WHERE user_id IN (SELECT id FROM users WHERE email = :email)"), {"email": email})
            session.execute(text("DELETE FROM traveler_profiles WHERE user_id IN (SELECT id FROM users WHERE email = :email)"), {"email": email})
            session.execute(text("DELETE FROM users WHERE email = :email"), {"email": email})
            session.commit()
