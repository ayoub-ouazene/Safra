from datetime import datetime, timedelta, timezone
from uuid import UUID, uuid4
from unittest.mock import patch

from sqlalchemy import select

from app.db.models_reservations import Reservation
from app.db.models_trips import Trip, TripMedia
from app.main import app
from test_reservations_api import (
    agency_token, client, create_trip, publish_trip_with_form, reservation_payload, traveler_token,
)


def test_delete_only_unused_owned_trips(client):
    owner, other, traveler = agency_token(client), agency_token(client), traveler_token(client)
    base = "/api/v1/agency/trips"
    draft = create_trip(client, owner).json()["id"]
    unused, form = publish_trip_with_form(client, owner)
    eligible = client.get(base, params={"include_deletion": True}, headers=owner).json()
    assert {t["id"] for t in eligible if t["can_delete"]} == {draft, unused}
    for trip_id in (draft, unused):
        url = f"{base}/{trip_id}"
        assert client.delete(url, headers=other).status_code == 404
        assert client.delete(url, headers=traveler).status_code == 403
        assert client.delete(url, headers=owner).status_code == 204
        assert client.delete(url, headers=owner).status_code == 404
        assert client.get(f"/api/v1/trips/{trip_id}").status_code == 404
        assert trip_id not in [t["id"] for t in client.get(base, headers=owner).json()]
    assert client.post(f"/api/v1/trips/{unused}/reservations", headers=traveler,
                       json=reservation_payload(form)).status_code == 404
    booked, form = publish_trip_with_form(client, owner)
    assert client.post(f"/api/v1/trips/{booked}/reservations", headers=traveler,
                       json=reservation_payload(form)).status_code == 201
    assert not client.get(base, params={"include_deletion": True}, headers=owner).json()[0]["can_delete"]
    assert client.delete(f"{base}/{booked}", headers=owner).status_code == 409
    assert client.post(f"{base}/{booked}/cancel", headers=owner).status_code == 200
    assert client.delete(f"{base}/{booked}", headers=owner).status_code == 409
    with app.state.test_session_factory() as db:
        assert db.scalar(select(Reservation.id).where(Reservation.trip_id == UUID(booked)))
    past, _ = publish_trip_with_form(client, owner)
    finish_trip(past)
    assert client.delete(f"{base}/{past}", headers=owner).status_code == 409


def finish_trip(trip_id):
    now = datetime.now(timezone.utc)
    with app.state.test_session_factory() as db:
        source = db.get(Trip, UUID(trip_id))
        source.starts_at = now - timedelta(days=4)
        source.ends_at = now - timedelta(days=2)
        db.commit()


def test_copy_is_owned_unscheduled_unpublished_and_independent(client):
    owner, other = agency_token(client), agency_token(client)
    traveler = traveler_token(client)
    source, form = publish_trip_with_form(client, owner, schedule_description="Visit the oasis",
        departure_latitude=0, departure_longitude=3.25, included_services=["Lunch"])
    booked = client.post(f"/api/v1/trips/{source}/reservations", headers=traveler, json=reservation_payload(form))
    assert booked.status_code == 201
    base = "/api/v1/agency/trips"
    copy_url = f"{base}/{source}/template"
    assert client.post(copy_url, headers=owner).status_code == 409
    finish_trip(source)
    assert client.post(copy_url, headers=other).status_code == 404
    assert client.post(copy_url, headers=traveler).status_code == 403
    headers = {**owner, "Idempotency-Key": str(uuid4())}
    res = client.post(copy_url, headers=headers)
    assert res.status_code == 201, res.text
    draft = res.json()
    assert client.post(copy_url, headers=headers).json()["id"] == draft["id"]
    target = f"{base}/{draft['id']}"
    assert source != draft["id"] and draft["status"] == "draft"
    assert draft["starts_at"] is draft["ends_at"] is draft["published_at"] is None
    assert draft["departure_latitude"] == 0 and draft["departure_longitude"] == 3.25
    assert draft["schedule_description"] == "Visit the oasis" and draft["included_services"] == ["Lunch"]
    assert draft["id"] not in {t["id"] for t in client.get(base, headers=owner).json()}
    assert draft["id"] in {t["id"] for t in client.get(base+"?include_undated=true", headers=owner).json()}
    assert client.get(target+"/check-in", headers=owner).status_code == 409
    assert client.get(f"/api/v1/trips/{draft['id']}").status_code == 404

    clone_form = client.get(target+"/registration-form", headers=owner).json()
    assert clone_form["version_status"] == "draft" and not clone_form["is_current"]
    assert clone_form["id"] != form["id"]
    assert clone_form["fields"][0]["field_key"] == form["fields"][0]["field_key"]
    assert clone_form["fields"][0]["id"] != form["fields"][0]["id"]
    with app.state.test_session_factory() as db:
        assert db.scalar(select(Reservation.id).where(Reservation.trip_id == UUID(draft["id"]))) is None
        original_image = db.scalar(select(TripMedia).where(TripMedia.trip_id == UUID(source)))
        cloned_image = db.scalar(select(TripMedia).where(TripMedia.trip_id == UUID(draft["id"])))
        assert cloned_image.id != original_image.id and cloned_image.file_asset_id == original_image.file_asset_id
    source_cover = client.get(f"{base}/{source}/cover", headers=owner).json()
    with patch("cloudinary.uploader.upload", return_value={"secure_url": "https://example.com/replacement"}):
        replacement = client.post("/api/v1/files/upload-image", headers=owner, files={
            "image": ("replacement.jpg", b"image", "image/jpeg"),
        }, data={"purpose": "trip_image", "trip_id": draft["id"], "is_cover": "true",
                 "replace_cover_id": source_cover["file_id"]})
    assert replacement.status_code == 200, replacement.text
    assert client.get(target+"/cover", headers=owner).json()["file_id"] != source_cover["file_id"]
    assert client.get(f"{base}/{source}/cover", headers=owner).json() == source_cover
    assert client.put(target+"/registration-form/draft", headers=owner, json={
        "title": "Changed", "fields": [{"field_key": "diet", "label": "Diet", "field_type": "text"}],
    }).status_code == 200
    assert client.post(target+"/registration-form/publish", headers=owner).status_code == 200
    assert client.post(target+"/publish", headers=owner).status_code == 409
    start = datetime.now(timezone.utc) + timedelta(days=10)
    assert client.patch(target, headers=owner, json={"starts_at": start.isoformat()}).status_code == 422
    assert client.patch(target, headers=owner, json={"starts_at": start.isoformat(), "ends_at": start.isoformat(),
                                                     "title": "Independent"}).status_code == 200
    assert client.post(target+"/publish", headers=owner).json()["duration_days"] == 1
    assert client.get(f"{base}/{source}/registration-form", headers=owner).json()["fields"][0]["label"] == "Identity name"
    assert client.get(f"/api/v1/trips/{source}").json()["trip"]["title"] == "Desert tour"
    with app.state.test_session_factory() as db:
        clone_media = db.scalar(select(TripMedia).where(TripMedia.trip_id == UUID(draft["id"])))
        db.delete(clone_media)
        db.commit()
    assert client.get(f"{base}/{source}/cover", headers=owner).json()["file_id"]


def test_reviews_require_completed_confirmed_own_booking_and_expose_only_public_content(client):
    owner = agency_token(client)
    traveler, other = traveler_token(client), traveler_token(client)
    trip, form = publish_trip_with_form(client, owner)
    reservation = client.post(f"/api/v1/trips/{trip}/reservations", headers=traveler,
                              json=reservation_payload(form)).json()["id"]
    agency_id = client.get("/api/v1/agency/me", headers=owner).json()["agency_id"]
    listing = f"/api/v1/agencies/{agency_id}/reviews"
    path = f"/api/v1/me/reservations/{reservation}/agency-review"
    review = {"rating": 4, "comment": " Great guide "}
    assert client.get(listing).json() == {"average": None, "total": 0, "items": []}
    second = client.post(f"/api/v1/trips/{trip}/reservations", headers=other,
                         json=reservation_payload(form)).json()["id"]
    decision = client.post(f"/api/v1/agency/reservations/{reservation}/decision", headers=owner, json={"decision": "confirm"})
    assert decision.status_code == 200
    assert client.post(f"/api/v1/agency/reservations/{second}/decision", headers=owner, json={"decision": "confirm"}).status_code == 200
    assert client.put(path, headers=traveler, json=review).status_code == 404
    finish_trip(trip)
    assert client.get(path, headers=traveler).json() is None
    assert client.put(path, headers=other, json=review).status_code == 404
    assert client.put(path, headers=owner, json=review).status_code == 403
    assert client.put(path, json=review).status_code == 401
    for payload in ({"rating": 0}, {"rating": 6}, {"rating": True}, {"rating": 4, "agency_id": agency_id}):
        assert client.put(path, headers=traveler, json=payload).status_code == 422
    assert client.put(path, headers=traveler, json=review).json() == {"rating": 4, "comment": "Great guide"}
    assert client.get(path, headers=other).status_code == 404
    assert client.get(listing).json() == {"average": 4, "total": 1, "items": [{"rating": 4, "comment": "Great guide"}]}
    for _ in range(2):
        assert client.put(path, headers=traveler, json={"rating": 3}).status_code == 200
    assert client.get(listing).json() == {"average": 3, "total": 1, "items": [{"rating": 3, "comment": None}]}
    assert client.get(listing+"?offset=1").json()["items"] == []
    with app.state.test_session_factory() as db:
        db.get(Reservation, UUID(reservation)).status = "rejected"
        db.commit()
    assert client.put(path, headers=traveler, json=review).status_code == 404
    assert client.get(listing).json()["average"] == 3
    assert client.put(f"/api/v1/me/reservations/{second}/agency-review", headers=other,
                      json={"rating": 4}).status_code == 200
    page = client.get(listing+"?limit=1").json()
    assert page["total"] == 2 and page["average"] == 3.5 and len(page["items"]) == 1
    unrelated = agency_token(client)
    unrelated_id = client.get("/api/v1/agency/me", headers=unrelated).json()["agency_id"]
    assert client.get(f"/api/v1/agencies/{unrelated_id}/reviews").json()["total"] == 0
