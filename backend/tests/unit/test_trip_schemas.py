from datetime import datetime, timedelta, timezone
from decimal import Decimal

import pytest
from pydantic import ValidationError

from app.modules.trips.schemas import PublishedTripUpdate, TripCreate, TripSearchFilters, TripUpdate


def trip_payload(**changes):
    start = datetime.now(timezone.utc) + timedelta(days=40)
    values = {
        "title": "Desert trip", "description": "Trip description", "category_code": "SAHARA",
        "departure_wilaya_code": "16", "departure_city": "Algiers", "departure_location": "Station",
        "destination_wilaya_code": "01", "destination_city": "Adrar", "destination_location": "Town",
        "starts_at": start, "ends_at": start + timedelta(days=2), "duration_days": 3,
        "price_per_person_dzd": Decimal("1000.00"), "capacity": 10,
    }
    return {**values, **changes}


def test_trip_create_validates_and_normalizes_codes() -> None:
    trip = TripCreate(**trip_payload())
    assert trip.category_code == "sahara"
    assert trip.departure_wilaya_code == "16"


@pytest.mark.parametrize(
    "values",
    [
        {"departure_latitude": 1},
        {"destination_longitude": None},
        {"departure_latitude": 1, "departure_longitude": None},
        {"departure_latitude": -90.1, "departure_longitude": 0},
        {"destination_latitude": 0, "destination_longitude": 180.1},
        {"departure_latitude": "35.8", "departure_longitude": 0},
        {"departure_latitude": True, "departure_longitude": 0},
        {"departure_latitude": float("nan"), "departure_longitude": 0},
        {"destination_latitude": 0, "destination_longitude": float("inf")},
    ],
)
def test_bad_coordinate_pairs_are_rejected_by_every_write_schema(values) -> None:
    with pytest.raises(ValidationError):
        TripCreate(**trip_payload(**values))
    with pytest.raises(ValidationError):
        TripUpdate(**values)
    with pytest.raises(ValidationError):
        PublishedTripUpdate(expected_revision="revision", **values)


def test_trip_create_allows_same_start_and_end_date() -> None:
    start = datetime.now(timezone.utc) + timedelta(days=40)
    trip = TripCreate(**trip_payload(starts_at=start, ends_at=start, duration_days=1))
    assert trip.starts_at == trip.ends_at


def test_trip_create_rejects_invalid_category_wilaya_dates_and_companions() -> None:
    with pytest.raises(ValidationError):
        TripCreate(**trip_payload(category_code="unknown"))
    with pytest.raises(ValidationError):
        TripCreate(**trip_payload(departure_wilaya_code="99"))
    with pytest.raises(ValidationError):
        TripCreate(**trip_payload(ends_at=datetime.now(timezone.utc)))
    start = datetime.now(timezone.utc) + timedelta(days=40)
    with pytest.raises(ValidationError):
        TripCreate(**trip_payload(starts_at=start, ends_at=start - timedelta(minutes=1)))
    with pytest.raises(ValidationError):
        TripCreate(**trip_payload(max_participants_per_reservation=2))


def test_trip_update_rejects_empty_and_validates_codes() -> None:
    with pytest.raises(ValidationError):
        TripUpdate()
    with pytest.raises(ValidationError):
        TripUpdate(category_code="not-a-category")
    assert TripUpdate(category_code="others").category_code == "others"


def test_search_filters_validate_ranges_and_catalog_values() -> None:
    assert TripSearchFilters(departure_wilaya_code="16", category_code="school").category_code == "school"
    with pytest.raises(ValidationError):
        TripSearchFilters(min_price_dzd=Decimal("200"), max_price_dzd=Decimal("100"))
    with pytest.raises(ValidationError):
        TripSearchFilters(category_code="unknown")
