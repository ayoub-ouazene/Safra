"""Prepare and serve the disposable SAFRA-29 Android fixtures."""

import argparse
import os
from datetime import UTC, datetime, timedelta
from pathlib import Path
from uuid import NAMESPACE_URL, UUID, uuid5

ROOT = Path(__file__).resolve().parents[2]
BACKEND = ROOT / "backend"
KIT = BACKEND / "secrets" / "issue-62-android"
DATABASE = "postgresql+psycopg://safra62_local@127.0.0.1:55462/safra62_android"
ORIGIN = "http://127.0.0.1:8062"
COVERS = {
    "Djanet and the Tassili": ("djanet.jpg", "trip1.jpg"),
    "Tikjda Weekend Hike": ("tikjda.jpg", "trip2.jpg"),
}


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
        raise SystemExit("Use the isolated issue-62 directory and loopback settings.")


def cover_file(filename: str) -> Path:
    return ROOT / "mobile" / "assets" / "images" / "trips" / filename


def prepare() -> None:
    import psycopg
    from alembic import command
    from alembic.config import Config
    from sqlalchemy import create_engine, select
    from sqlalchemy.engine import make_url
    from sqlalchemy.orm import Session

    from app.db.models import User
    from app.db.models_files import FileAsset
    from app.db.models_reservations import Reservation, TripFormField, TripFormVersion
    from app.db.models_trips import Trip, TripMedia
    from app.modules.reservations.schemas import ReservationCreateRequest
    from app.modules.reservations.service import ReservationService
    from scripts.safra4_android import AGENCY_EMAIL, TRAVELER_EMAIL, seed

    with psycopg.connect(
        "postgresql://safra62_local@127.0.0.1:55462/postgres", autocommit=True
    ) as conn:
        if not conn.execute(
            "SELECT 1 FROM pg_database WHERE datname = 'safra62_android'"
        ).fetchone():
            conn.execute("CREATE DATABASE safra62_android")
    with psycopg.connect(DATABASE.replace("+psycopg", "")) as conn:
        fresh = conn.execute("SELECT to_regclass('alembic_version')").fetchone()[0] is None
        revision = None if fresh else conn.execute("SELECT version_num FROM alembic_version").fetchone()[0]

    cfg = Config(str(BACKEND / "alembic.ini"))
    cfg.set_main_option("script_location", str(BACKEND / "alembic"))
    if fresh or revision == "20261220_0011":
        command.upgrade(cfg, "20261220_0011")
        seed(make_url(DATABASE))
    command.upgrade(cfg, "head")

    engine = create_engine(DATABASE)
    try:
        with Session(engine) as session:
            agency = session.scalar(select(User.id).where(User.email == AGENCY_EMAIL))
            traveler = session.scalar(select(User.id).where(User.email == TRAVELER_EMAIL))
            if agency is None or traveler is None:
                raise SystemExit("Expected the local traveler and agency fixtures.")
            service = ReservationService(session)
            for title, target in (
                ("Djanet and the Tassili", "confirmed"),
                ("Tikjda Weekend Hike", "pending_review"),
                ("Oran Coast and Old Town", "cancelled_by_traveler"),
            ):
                key = uuid5(NAMESPACE_URL, f"local.safra/issue-62/{target}")
                old = session.scalar(select(Reservation.id).where(Reservation.idempotency_key == key))
                if old is not None:
                    continue
                trip = session.execute(select(Trip).where(Trip.title == title)).scalar_one()
                if target == "confirmed":
                    day = datetime.now(UTC) + timedelta(days=35)
                    trip.starts_at = day.replace(hour=7, minute=30, second=0, microsecond=0)
                    trip.ends_at = (day + timedelta(days=2)).replace(hour=17, minute=0, second=0, microsecond=0)
                    trip.departure_location = "Gare routière d’Alger — entrée principale"
                    session.commit()
                form = session.execute(
                    select(TripFormVersion.id).where(
                        TripFormVersion.trip_id == trip.id, TripFormVersion.is_current.is_(True)
                    )
                ).scalar_one()
                field = session.execute(
                    select(TripFormField.id).where(TripFormField.form_version_id == form)
                ).scalar_one()
                created = service.submit(traveler, trip.id, ReservationCreateRequest.model_validate({
                    "form_version_id": form,
                    "idempotency_key": key,
                    "participants": [{"full_name": "Amel Benali"}],
                    "participant_answers": [
                        {"participant_order": 1, "field_id": field, "value": "Vegetarian"}
                    ],
                }))
                reservation = UUID(str(created["id"]))
                if target == "confirmed":
                    service.decide(agency, reservation, "confirm", None)
                elif target == "cancelled_by_traveler":
                    service.withdraw(traveler, reservation, "Local verification fixture")
                print(f"{title} · {target}", flush=True)

            for title, (name, filename) in COVERS.items():
                trip = session.execute(select(Trip).where(Trip.title == title)).scalar_one()
                if session.scalar(
                    select(TripMedia.id).where(TripMedia.trip_id == trip.id, TripMedia.is_cover.is_(True))
                ) is not None:
                    continue
                file = FileAsset(
                    uploaded_by_user_id=agency,
                    storage_provider="cloudinary",
                    bucket_name="safra62_android",
                    object_key=name,
                    original_filename=name,
                    mime_type="image/jpeg",
                    size_bytes=cover_file(filename).stat().st_size,
                    purpose="trip_image",
                    visibility="public",
                )
                session.add(file)
                session.flush()
                session.add(TripMedia(trip_id=trip.id, file_asset_id=file.id, is_cover=True))
            session.commit()
    finally:
        engine.dispose()


def serve() -> None:
    import uvicorn
    from fastapi import HTTPException
    from fastapi.responses import FileResponse

    from app.main import app
    from app.modules.trips.service import TripService

    images = dict(COVERS.values())

    def local_url(asset) -> str:
        if (
            asset.bucket_name != "safra62_android"
            or asset.purpose != "trip_image"
            or asset.visibility != "public"
            or asset.object_key not in images
        ):
            raise ValueError("Unexpected cover in the local fixture database")
        return f"{ORIGIN}/issue-67-covers/{asset.object_key}"

    TripService._public_asset_url = staticmethod(local_url)

    @app.get("/issue-67-covers/{name}", include_in_schema=False)
    def image(name: str):
        if name not in images:
            raise HTTPException(404, "Unknown fixture cover")
        print(f"safra62-cover GET {name}", flush=True)
        return FileResponse(cover_file(images[name]), media_type="image/jpeg")

    uvicorn.run(app, host="127.0.0.1", port=8062, proxy_headers=False)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["prepare", "serve"])
    args = parser.parse_args()
    guard()
    if args.action == "prepare":
        prepare()
    else:
        serve()
