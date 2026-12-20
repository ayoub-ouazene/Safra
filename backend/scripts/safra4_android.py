"""Seed and serve the disposable SAFRA-4 physical Android test database."""

import argparse
import os
from datetime import UTC, date, datetime, timedelta
from pathlib import Path
from uuid import uuid4

from app.core.security import hash_password
from app.db.models import AgencyProfile, TravelerProfile, User
from app.db.models_reservations import (
    Reservation,
    ReservationAnswer,
    ReservationParticipant,
    ReservationStatusHistory,
    TripFormField,
    TripFormVersion,
)
from app.db.models_trips import Trip
from sqlalchemy import create_engine, insert, text
from sqlalchemy.engine import make_url

AGENCY_EMAIL = "safra4.agency@example.com"
TRAVELER_EMAIL = "safra4.amel@example.com"
OTHER_EMAIL = "safra4.yacine@example.com"
PASSWORD = "Safra4-local-demo!"


def local_url():
    raw_url = os.getenv("DATABASE_URL")
    if not raw_url:
        raise SystemExit("Set DATABASE_URL for the disposable Android test database.")
    url = make_url(raw_url)
    if (
        url.drivername != "postgresql+psycopg"
        or url.host != "127.0.0.1"
        or url.port != 55449
        or url.database != "safra4_android"
        or url.query
        or os.getenv("MIGRATION_DATABASE_URL") != raw_url
    ):
        raise SystemExit(
            "Use the disposable safra4_android database on 127.0.0.1:55449."
        )
    if Path(".env").exists() or any(
        os.getenv(name)
        for name in (
            "BREVO_API_KEY",
            "FIREBASE_SERVICE_ACCOUNT_JSON",
            "CLOUDINARY_API_KEY",
        )
    ):
        raise SystemExit(
            "Run from the local Android kit with external providers disabled."
        )
    return url


def seed(url):
    engine = create_engine(url)
    try:
        with engine.begin() as conn:
            if (
                conn.scalar(text("SELECT version_num FROM alembic_version"))
                != "20261220_0011"
            ):
                raise SystemExit(
                    "Migrate the Android test database through 20261220_0011."
                )
            if conn.scalar(
                text("SELECT 1 FROM users WHERE email = :email"),
                {"email": AGENCY_EMAIL},
            ):
                print(
                    "SAFRA-4 fixtures already present. Existing test activity was kept."
                )
                return
            now = datetime.now(UTC)
            owner, amel, yacine, agency = (uuid4() for _ in range(4))
            password = hash_password(PASSWORD)
            conn.execute(
                insert(User.__table__),
                [
                    {
                        "id": user,
                        "account_type": role,
                        "email": email,
                        "phone_e164": phone,
                        "password_hash": password,
                        "email_verified_at": now,
                    }
                    for user, role, email, phone in (
                        (owner, "agency_owner", AGENCY_EMAIL, "+213555041301"),
                        (amel, "traveler", TRAVELER_EMAIL, "+213555041302"),
                        (yacine, "traveler", OTHER_EMAIL, "+213555041303"),
                    )
                ],
            )
            conn.execute(
                insert(AgencyProfile.__table__).values(
                    id=agency,
                    owner_user_id=owner,
                    agency_name="Tassili Horizons",
                    contact_email=AGENCY_EMAIL,
                    contact_phone_e164="+213555041301",
                    wilaya_code="16",
                    city="Algiers",
                    description="Small-group nature and culture trips across Algeria.",
                )
            )
            conn.execute(
                insert(TravelerProfile.__table__),
                [
                    {
                        "user_id": amel,
                        "full_name": "Amel Benali",
                        "date_of_birth": date(1995, 4, 18),
                        "home_wilaya_code": "16",
                        "home_city": "Algiers",
                    },
                    {
                        "user_id": yacine,
                        "full_name": "Yacine Mansouri",
                        "date_of_birth": date(1992, 9, 23),
                        "home_wilaya_code": "16",
                        "home_city": "Algiers",
                    },
                ],
            )
            cases = (
                ("Djanet and the Tassili", "sahara", "56", "Djanet", 3, 8, None),
                ("Tikjda Weekend Hike", "hiking", "10", "Tikjda", 2, 10, None),
                ("Oran Coast and Old Town", "cultural", "31", "Oran", 2, 8, "rejected"),
                (
                    "Ghardaia and the M'Zab Valley",
                    "sahara",
                    "47",
                    "Ghardaia",
                    3,
                    6,
                    "cancellation_requested",
                ),
                ("Bejaia Coast Trail", "hiking", "06", "Bejaia", 2, 8, "waitlisted"),
            )
            for index, case in enumerate(cases):
                seed_trip(conn, owner, amel, agency, now, index, case)
    finally:
        engine.dispose()


def seed_trip(conn, owner, amel, agency, now, index, case):
    title, category, wilaya, destination, days, capacity, existing_status = case
    trip, form, field = (uuid4() for _ in range(3))
    starts = now + timedelta(days=35 + index * 7)
    conn.execute(
        insert(Trip.__table__).values(
            id=trip,
            agency_id=agency,
            created_by_user_id=owner,
            title=title,
            description=f"Travel from Algiers to {destination} with a local guide, small groups and scheduled breaks.",
            category_code=category,
            departure_wilaya_code="16",
            departure_city="Algiers",
            departure_location="Central station main entrance",
            destination_wilaya_code=wilaya,
            destination_city=destination,
            destination_location=f"{destination} town center",
            starts_at=starts,
            ends_at=starts + timedelta(days=days - 1, hours=8),
            duration_days=days,
            price_per_person_dzd=8000 * days,
            capacity=capacity,
            allow_companions=True,
            max_participants_per_reservation=3,
            included_services=["Return transport", "Local guide"],
            excluded_services=["Personal expenses"],
            schedule_description="Meet the group at 08:00. The agency will share a final itinerary.",
            requirements_description="Bring identification, water and comfortable shoes.",
            status="published",
            published_at=now,
        )
    )
    conn.execute(
        insert(TripFormVersion.__table__).values(
            id=form,
            trip_id=trip,
            version_number=1,
            title="Traveler information",
            instructions="Tell the agency about each participant's dietary needs.",
            version_status="published",
            is_current=True,
            created_by_user_id=owner,
            published_at=now,
        )
    )
    conn.execute(
        insert(TripFormField.__table__).values(
            id=field,
            form_version_id=form,
            field_key="meal_preference",
            label="Meal preference",
            field_type="text",
            answer_scope="participant",
            is_required=True,
        )
    )
    if existing_status:
        reservation, person = uuid4(), uuid4()
        conn.execute(
            insert(Reservation.__table__).values(
                id=reservation,
                reference_code=f"SAFRA4-LOCAL-{index}",
                trip_id=trip,
                booker_user_id=amel,
                form_version_id=form,
                idempotency_key=uuid4(),
                seat_count=1,
                status=existing_status,
                waitlisted_at=now if existing_status == "waitlisted" else None,
                reviewed_at=now,
                reviewed_by_user_id=owner,
            )
        )
        conn.execute(
            insert(ReservationParticipant.__table__).values(
                id=person,
                reservation_id=reservation,
                participant_order=1,
                is_primary=True,
                linked_user_id=amel,
                full_name="Amel Benali",
                phone_e164="+213555041302",
                email=TRAVELER_EMAIL,
                date_of_birth=date(1995, 4, 18),
            )
        )
        conn.execute(
            insert(ReservationAnswer.__table__).values(
                reservation_id=reservation,
                form_version_id=form,
                form_field_id=field,
                participant_id=person,
                answer_value="Vegetarian",
            )
        )
        statuses = ["pending_review"]
        if existing_status == "cancellation_requested":
            statuses.append("confirmed")
        statuses.append(existing_status)
        for order, status in enumerate(statuses):
            conn.execute(
                insert(ReservationStatusHistory.__table__).values(
                    reservation_id=reservation,
                    from_status=statuses[order - 1] if order else None,
                    to_status=status,
                    changed_by_user_id=amel
                    if order == 0 or status == "cancellation_requested"
                    else owner,
                    created_at=now - timedelta(minutes=len(statuses) - order),
                )
            )
    print(f"{title} ({trip})")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["seed", "serve"])
    action = parser.parse_args().action
    url = local_url()
    if action == "seed":
        seed(url)
    else:
        import uvicorn

        uvicorn.run("app.main:app", host="127.0.0.1", port=8005, proxy_headers=False)


if __name__ == "__main__":
    main()
