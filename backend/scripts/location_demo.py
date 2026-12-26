"""Run 'python -m scripts.location_demo' from backend for a disposable one-phone test."""
import os
import secrets
from datetime import datetime, timedelta, timezone
from pathlib import Path
from uuid import uuid4


def main():
    # Configure *before* importing Safra. Never use Neon, real credentials or normal app routes.
    os.environ.update(
        DATABASE_URL="sqlite+pysqlite:///file::memory:?cache=shared&uri=true",
        DATABASE_POOL_SIZE="1", SECRET_KEY=secrets.token_urlsafe(48),
        ACCESS_TOKEN_EXPIRE_MINUTES="240",
    )
    import uvicorn
    from fastapi import FastAPI, Header, HTTPException, Response
    from fastapi.responses import HTMLResponse
    from sqlalchemy import JSON
    from sqlalchemy.dialects.postgresql import ARRAY, JSONB
    from starlette.middleware.trustedhost import TrustedHostMiddleware

    from app.core.errors import AppError, app_error_handler
    from app.core.security import create_access_token
    from app.db.models import AgencyProfile, Base, User
    from app.db.models_files import FileAsset  # noqa: F401 - resolves model references
    from app.db.models_reservations import (
        ParticipantCheckin, Reservation, ReservationAnswer, ReservationParticipant,
        TripFormField, TripFormVersion, TripLocationShare,
    )
    from app.db.models_trips import Trip
    from app.db.session import SessionLocal, engine
    from app.modules.forms.schemas import LOCATION_KEY
    from app.modules.reservations.locations import router

    assert engine.dialect.name == "sqlite"
    tables = [m.__table__ for m in (
        User, AgencyProfile, Trip, TripFormVersion, TripFormField, Reservation,
        ReservationParticipant, ReservationAnswer, ParticipantCheckin, TripLocationShare,
    )]
    # These changes are process-local and only affect the SQLite demo.
    for table in tables:
        for column in table.columns:
            if isinstance(column.type, (JSONB, ARRAY)):
                column.type = JSON()
                column.server_default = None
            if column.name == "id":
                column.server_default = None
    Base.metadata.create_all(engine, tables=tables)
    owner, traveler, agency, trip, form, field, booking = [uuid4() for _ in range(7)]
    now = datetime.now(timezone.utc)
    end = now + timedelta(hours=4)
    with SessionLocal() as db:
        db.add_all([
            User(id=owner, account_type="agency_owner", email="agency@example.invalid"),
            User(id=traveler, account_type="traveler", email="traveler@example.invalid"),
            AgencyProfile(id=agency, owner_user_id=owner, agency_name="Demo agency",
                          contact_phone_e164="", plan_tier="pro", plan_expires_at=end),
            Trip(id=trip, agency_id=agency, created_by_user_id=owner, title="Location test",
                 description="", category_code="sahara", departure_wilaya_code="16",
                 departure_city="Algiers", departure_location="Station", destination_wilaya_code="01",
                 destination_city="Adrar", destination_location="Camp", starts_at=now - timedelta(minutes=5),
                 ends_at=end, duration_days=1, price_per_person_dzd=0, capacity=2,
                 status="published", published_at=now),
            TripFormVersion(id=form, trip_id=trip, version_number=1, title="Test", is_current=True,
                            version_status="published", published_at=now, created_by_user_id=owner),
            TripFormField(id=field, form_version_id=form, field_key=LOCATION_KEY,
                          label="Location", answer_scope="booking", field_type="single_choice",
                          options_json=["yes"], allowed_mime_types=[], validation_json={}),
            Reservation(id=booking, reference_code="DEMO", trip_id=trip, booker_user_id=traveler,
                        form_version_id=form, seat_count=2, status="confirmed"),
        ])
        for order, name in enumerate(["My phone", "Demo companion"], 1):
            person = uuid4()
            db.add(ReservationParticipant(id=person, reservation_id=booking, participant_order=order,
                is_primary=order == 1, linked_user_id=traveler if order == 1 else None, full_name=name))
            db.add(ParticipantCheckin(participant_id=person, trip_id=trip, checked_in_at=now,
                                      checked_in_by_user_id=owner, method="manual"))
        db.commit()

    app = FastAPI(docs_url=None, redoc_url=None, openapi_url=None)
    app.add_middleware(TrustedHostMiddleware, allowed_hosts=["127.0.0.1", "localhost"])
    app.add_exception_handler(AppError, app_error_handler)
    app.include_router(router, prefix="/api/v1")
    pin = str(secrets.randbelow(90000000) + 10000000)
    remaining = 20

    @app.get("/", response_class=HTMLResponse)
    def viewer():
        return HTMLResponse(Path(__file__).with_suffix(".html").read_text(encoding="utf8"),
                            headers={"Cache-Control": "no-store", "X-Frame-Options": "DENY"})

    @app.post("/pair")
    async def pair(response: Response, x_demo_pin: str = Header(), consent: bool = False):
        nonlocal remaining
        if remaining <= 0 or not secrets.compare_digest(x_demo_pin.encode(), pin.encode()):
            remaining -= 1
            raise HTTPException(403, "Check the demo code")
        response.headers["Cache-Control"] = "no-store"
        result = {"trip": trip, "agency": create_access_token(owner)}
        if consent:
            with SessionLocal() as db:
                if db.get(ReservationAnswer, field) is None:
                    db.add(ReservationAnswer(id=field, reservation_id=booking, form_version_id=form,
                                             form_field_id=field, answer_value="yes"))
                    db.commit()
            result.update(booking=booking, traveler=create_access_token(traveler))
        return result

    print(f"One-phone demo at http://127.0.0.1:8006   Pairing code: {pin}", flush=True)
    uvicorn.run(app, host="127.0.0.1", port=8006, access_log=False)


if __name__ == "__main__":
    main()
