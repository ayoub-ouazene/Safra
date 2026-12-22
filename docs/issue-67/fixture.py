"""Disposable device fixtures for Safra issue #67. Run only from its local kit."""

import argparse
import os
from pathlib import Path

KIT = Path(__file__).resolve().parents[2] / "backend" / "secrets" / "issue-67-android"
ROOT = Path(__file__).resolve().parents[2]
DATABASE = "postgresql+psycopg://safra67_local@127.0.0.1:55467/safra67_android"
BUCKET = "safra67_android"
ORIGIN = "http://127.0.0.1:8067"
IMAGES = {
    "djanet-v1.jpg": "trip1.jpg",
    "djanet-v2.jpg": "trip2.jpg",
    "tikjda-v1.jpg": "trip2.jpg",
    "bejaia-v1.jpg": "trip1.jpg",
}
LATE_COVER = KIT / "enable-bejaia-cover"


def guard() -> None:
    external = (
        "BREVO_API_KEY",
        "FIREBASE_SERVICE_ACCOUNT_JSON",
        "CLOUDINARY_CLOUD_NAME",
        "CLOUDINARY_API_KEY",
        "CLOUDINARY_API_SECRET",
    )
    if (
        Path.cwd().resolve() != KIT.resolve()
        or (KIT / ".env").exists()
        or os.getenv("DATABASE_URL") != DATABASE
        or os.getenv("MIGRATION_DATABASE_URL") != DATABASE
        or any(os.getenv(name) for name in external)
    ):
        raise SystemExit("Use the isolated issue-67 directory and local settings.")


def fixture_image(name: str) -> Path:
    return ROOT / "mobile" / "assets" / "images" / "trips" / IMAGES[name]


def set_covers(covers: dict[str, str], *, replace: bool = False) -> None:
    from sqlalchemy import create_engine, insert, select, update

    from app.db.models_files import FileAsset
    from app.db.models_trips import Trip, TripMedia

    engine = create_engine(DATABASE)
    try:
        with engine.begin() as conn:
            for title, name in covers.items():
                trip = conn.execute(
                    select(Trip.id, Trip.created_by_user_id).where(Trip.title == title)
                ).one()
                media = conn.scalar(
                    select(TripMedia.id).where(
                        TripMedia.trip_id == trip.id, TripMedia.is_cover.is_(True)
                    )
                )
                if media is not None and not replace:
                    continue
                asset = conn.scalar(
                    select(FileAsset.id).where(
                        FileAsset.bucket_name == BUCKET, FileAsset.object_key == name
                    )
                )
                if asset is None:
                    asset = conn.scalar(
                        insert(FileAsset.__table__).values(
                            uploaded_by_user_id=trip.created_by_user_id,
                            storage_provider="cloudinary",
                            bucket_name=BUCKET,
                            object_key=name,
                            original_filename=name,
                            mime_type="image/jpeg",
                            size_bytes=fixture_image(name).stat().st_size,
                            purpose="trip_image",
                            visibility="public",
                        ).returning(FileAsset.id)
                    )
                if media is None:
                    conn.execute(
                        insert(TripMedia.__table__).values(
                            trip_id=trip.id, file_asset_id=asset, is_cover=True
                        )
                    )
                else:
                    conn.execute(
                        update(TripMedia).where(TripMedia.id == media).values(file_asset_id=asset)
                    )
                print(f"{title}: {name}", flush=True)
    finally:
        engine.dispose()


def serve() -> None:
    import uvicorn
    from fastapi import HTTPException
    from fastapi.responses import FileResponse

    from app.main import app
    from app.modules.trips.service import TripService

    def local_url(asset) -> str:
        if (
            asset.bucket_name != BUCKET
            or asset.purpose != "trip_image"
            or asset.visibility != "public"
            or asset.object_key not in IMAGES
        ):
            raise ValueError("Unexpected asset in the disposable fixture database")
        return f"{ORIGIN}/issue-67-covers/{asset.object_key}"

    TripService._public_asset_url = staticmethod(local_url)

    @app.get("/issue-67-covers/{name}", include_in_schema=False)
    def image(name: str):
        available = name in IMAGES and (
            name != "bejaia-v1.jpg" or LATE_COVER.exists()
        )
        print(f"safra67-cover GET {name} {'200' if available else '503'}", flush=True)
        if not available:
            raise HTTPException(503, "Fixture cover temporarily unavailable")
        return FileResponse(fixture_image(name), media_type="image/jpeg")

    uvicorn.run(app, host="127.0.0.1", port=8067, proxy_headers=False)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "action", choices=["seed", "serve", "replace", "enable-bejaia", "reset-covers"]
    )
    args = parser.parse_args()
    guard()
    if args.action == "seed":
        set_covers({
            "Djanet and the Tassili": "djanet-v1.jpg",
            "Tikjda Weekend Hike": "tikjda-v1.jpg",
            "Bejaia Coast Trail": "bejaia-v1.jpg",
        })
    elif args.action == "replace":
        set_covers({"Djanet and the Tassili": "djanet-v2.jpg"}, replace=True)
    elif args.action == "enable-bejaia":
        LATE_COVER.touch()
    elif args.action == "reset-covers":
        set_covers({"Djanet and the Tassili": "djanet-v1.jpg"}, replace=True)
        LATE_COVER.unlink(missing_ok=True)
    else:
        serve()


if __name__ == "__main__":
    main()
