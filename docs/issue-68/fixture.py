"""Prepare or serve the loopback-only published-trip Android fixture."""

import argparse
import os
from datetime import UTC, date, datetime, timedelta
from pathlib import Path
from uuid import NAMESPACE_URL, uuid5

ROOT = Path(__file__).resolve().parents[2]
BACKEND = ROOT / "backend"
KIT = BACKEND / "secrets" / "issue-68-android"
DATABASE = "postgresql+psycopg://safra68_local@127.0.0.1:55468/safra68_android"
TRIP = "Djanet and the Tassili"
MEMORIES_TRIP = "Tikjda Memories Fixture"
TRAVELERS = (
    ("pending", "Nadia Ait Ali", "pending_review"),
    ("waitlisted", "Samir Kadri", "waitlisted"),
    ("rejected", "Lina Meziane", "rejected"),
    ("unrelated", "Karim Belkacem", None),
)


def guard() -> None:
    external = (
        "BREVO_API_KEY",
        "FIREBASE_SERVICE_ACCOUNT_JSON",
        "GOOGLE_APPLICATION_CREDENTIALS",
        "GOOGLE_DRIVE_API_KEY",
        "CLOUDINARY_CLOUD_NAME",
        "CLOUDINARY_API_KEY",
        "CLOUDINARY_API_SECRET",
    )
    if (
        Path.cwd().resolve() != KIT.resolve()
        or (KIT / ".env").exists()
        or any(
            os.getenv(key) != DATABASE
            for key in ("DATABASE_URL", "MIGRATION_DATABASE_URL")
        )
        or any(os.getenv(key) for key in external)
    ):
        raise SystemExit("Use the isolated issue-68 directory and loopback settings.")


def prepare() -> None:
    import psycopg
    from alembic import command
    from alembic.config import Config
    from app.core.security import hash_password
    from app.db.models import AgencyProfile, TravelerProfile, User
    from app.db.models_reservations import Reservation, TripFormField, TripFormVersion
    from app.db.models_trips import Trip
    from app.modules.reservations.schemas import ReservationCreateRequest
    from app.modules.reservations.service import ReservationService
    from scripts.safra4_android import (
        AGENCY_EMAIL,
        OTHER_EMAIL,
        PASSWORD,
        TRAVELER_EMAIL,
        seed,
        seed_trip,
    )
    from sqlalchemy import create_engine, select
    from sqlalchemy.engine import make_url
    from sqlalchemy.orm import Session

    with psycopg.connect(
        "postgresql://safra68_local@127.0.0.1:55468/postgres", autocommit=True
    ) as db:
        if not db.execute(
            "SELECT 1 FROM pg_database WHERE datname = 'safra68_android'"
        ).fetchone():
            db.execute("CREATE DATABASE safra68_android")
    with psycopg.connect(DATABASE.replace("+psycopg", "")) as db:
        fresh = (
            db.execute("SELECT to_regclass('alembic_version')").fetchone()[0] is None
        )
        legacy = (
            not fresh
            and db.execute("SELECT version_num FROM alembic_version").fetchone()[0]
            == "20261220_0011"
        )
    config = Config(str(BACKEND / "alembic.ini"))
    config.set_main_option("script_location", str(BACKEND / "alembic"))
    if fresh or legacy:
        command.upgrade(config, "20261220_0011")
        seed(make_url(DATABASE))
    command.upgrade(config, "head")

    engine = create_engine(DATABASE)
    try:
        with Session(engine) as db:
            now = datetime.now(UTC)
            owner = db.execute(
                select(User).where(User.email == AGENCY_EMAIL)
            ).scalar_one()
            trip = db.execute(
                select(Trip).where(
                    Trip.title == TRIP, Trip.created_by_user_id == owner.id
                )
            ).scalar_one_or_none()
            if trip is None:
                # The title is editable. Find the original fixture after a test edit.
                first = uuid5(NAMESPACE_URL, "local.safra/issue-68/amel")
                trip = db.execute(
                    select(Trip)
                    .join(Reservation)
                    .where(Reservation.idempotency_key == first)
                ).scalar_one()
            form_id, field_id = db.execute(
                select(TripFormVersion.id, TripFormField.id)
                .join(TripFormField)
                .where(
                    TripFormVersion.trip_id == trip.id,
                    TripFormVersion.is_current.is_(True),
                )
            ).one()
            accounts = [
                ("amel", TRAVELER_EMAIL, "Amel Benali", "confirmed", "Meriem Benali"),
                ("yacine", OTHER_EMAIL, "Yacine Mansouri", "confirmed", None),
            ]
            for index, (alias, name, state) in enumerate(TRAVELERS, start=1):
                email = f"safra68.{alias}@example.com"
                if db.scalar(select(User.id).where(User.email == email)) is None:
                    user = User(
                        account_type="traveler",
                        email=email,
                        phone_e164=f"+21355504680{index}",
                        password_hash=hash_password(PASSWORD),
                        email_verified_at=now,
                    )
                    db.add(user)
                    db.flush()
                    db.add(
                        TravelerProfile(
                            user_id=user.id,
                            full_name=name,
                            date_of_birth=date(1995, 1, 1),
                        )
                    )
                accounts.append((alias, email, name, state, None))
            other_email = "safra68.other-agency@example.com"
            if db.scalar(select(User.id).where(User.email == other_email)) is None:
                other_owner = User(
                    account_type="agency_owner",
                    email=other_email,
                    phone_e164="+213555046809",
                    password_hash=hash_password(PASSWORD),
                    email_verified_at=now,
                )
                db.add(other_owner)
                db.flush()
                db.add(
                    AgencyProfile(
                        owner_user_id=other_owner.id,
                        agency_name="Independent Local Tours",
                        contact_email=other_email,
                        contact_phone_e164="+213555046809",
                    )
                )
            first_key = uuid5(NAMESPACE_URL, "local.safra/issue-68/amel")
            if (
                db.scalar(
                    select(Reservation.id).where(
                        Reservation.idempotency_key == first_key
                    )
                )
                is None
            ):
                day = now + timedelta(days=35)
                trip.starts_at = day.replace(hour=7, minute=30, second=0, microsecond=0)
                trip.ends_at = (day + timedelta(days=2)).replace(
                    hour=17, minute=0, second=0, microsecond=0
                )
            db.commit()
            service = ReservationService(db)
            for alias, email, name, target, companion in accounts:
                if target is None:
                    continue
                key = uuid5(NAMESPACE_URL, f"local.safra/issue-68/{alias}")
                existing = db.scalar(
                    select(Reservation).where(Reservation.idempotency_key == key)
                )
                if existing is not None:
                    print(f"{email} {existing.status}")
                    continue
                user_id = db.execute(
                    select(User.id).where(User.email == email)
                ).scalar_one()
                names = [name, companion] if companion is not None else [name]
                result = service.submit(
                    user_id,
                    trip.id,
                    ReservationCreateRequest.model_validate(
                        {
                            "form_version_id": form_id,
                            "idempotency_key": key,
                            "participants": [
                                {"full_name": full_name} for full_name in names
                            ],
                            "participant_answers": [
                                {
                                    "participant_order": order,
                                    "field_id": field_id,
                                    "value": "Vegetarian",
                                }
                                for order, _ in enumerate(names, start=1)
                            ],
                        }
                    ),
                )
                decisions = {
                    "confirmed": "confirm",
                    "waitlisted": "waitlist",
                    "rejected": "reject",
                }
                if target in decisions:
                    service.decide(owner.id, result["id"], decisions[target], None)
                print(f"{email} {target}")
            print(f"Trip {trip.id} starts {trip.starts_at.isoformat()}")

            memories_trip = db.scalar(
                select(Trip).where(
                    Trip.title == MEMORIES_TRIP, Trip.created_by_user_id == owner.id
                )
            )
            amel = db.execute(
                select(User.id).where(User.email == TRAVELER_EMAIL)
            ).scalar_one()
            if memories_trip is None:
                seed_trip(
                    db.connection(),
                    owner.id,
                    amel,
                    trip.agency_id,
                    now,
                    0,
                    (MEMORIES_TRIP, "hiking", "10", "Tikjda", 2, 8, None),
                )
                memories_trip = db.execute(
                    select(Trip).where(
                        Trip.title == MEMORIES_TRIP, Trip.created_by_user_id == owner.id
                    )
                ).scalar_one()
            memories_key = uuid5(NAMESPACE_URL, "local.safra/issue-68/memories-amel")
            reservation = db.scalar(
                select(Reservation).where(Reservation.idempotency_key == memories_key)
            )
            if reservation is None:
                memories_form, memories_field = db.execute(
                    select(TripFormVersion.id, TripFormField.id)
                    .join(TripFormField)
                    .where(TripFormVersion.trip_id == memories_trip.id)
                ).one()
                result = service.submit(
                    amel,
                    memories_trip.id,
                    ReservationCreateRequest.model_validate(
                        {
                            "form_version_id": memories_form,
                            "idempotency_key": memories_key,
                            "participants": [{"full_name": "Amel Benali"}],
                            "participant_answers": [
                                {
                                    "participant_order": 1,
                                    "field_id": memories_field,
                                    "value": "Vegetarian",
                                }
                            ],
                        }
                    ),
                )
                reservation = db.get(Reservation, result["id"])
            if reservation.status == "pending_review":
                service.decide(owner.id, reservation.id, "confirm", None)
            if memories_trip.status == "published":
                memories_trip.starts_at = now - timedelta(days=4)
                memories_trip.ends_at = now - timedelta(days=3)
                memories_trip.published_at = now - timedelta(days=5)
                memories_trip.status = "completed"
            db.commit()
            print(f"Memories trip {memories_trip.id} · {memories_trip.status}")
        command.current(config, check_heads=True)
    finally:
        engine.dispose()


def serve() -> None:
    import uvicorn
    from app.main import app

    uvicorn.run(app, host="127.0.0.1", port=8068)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=("prepare", "serve"))
    args = parser.parse_args()
    guard()
    {"prepare": prepare, "serve": serve}[args.action]()
