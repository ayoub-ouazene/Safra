from datetime import datetime, timedelta, timezone
from decimal import Decimal
from typing import Annotated, Literal
from uuid import UUID

from pydantic import AfterValidator, AwareDatetime, BaseModel, ConfigDict, Field, model_validator

from app.modules.trips.catalog import categories_by_code, wilayas_by_code


TripInstant = Annotated[AwareDatetime, AfterValidator(lambda instant: instant.astimezone(timezone.utc))]
Latitude = Annotated[float, Field(strict=True, allow_inf_nan=False, ge=-90, le=90)]
Longitude = Annotated[float, Field(strict=True, allow_inf_nan=False, ge=-180, le=180)]
COORDINATE_FIELDS = {
    f"{endpoint}_{axis}"
    for endpoint in ("departure", "destination")
    for axis in ("latitude", "longitude")
}
ALGERIA_TIME = timezone(timedelta(hours=1))


def trip_duration_days(start: datetime, end: datetime, supplied: int | None) -> int:
    if end < start:
        raise ValueError("Trip end must not be before trip start")
    days = (end.astimezone(ALGERIA_TIME).date() - start.astimezone(ALGERIA_TIME).date()).days + 1
    if days > 365:
        raise ValueError("Expeditions cannot exceed 365 calendar days")
    if supplied is not None and supplied != days:
        raise ValueError("Duration must match the inclusive start and end dates")
    return days


def _validate_wilaya_for_model(code: str) -> str:
    normalized = str(code).zfill(2)
    if normalized not in wilayas_by_code():
        raise ValueError("Wilaya code is not in the approved catalog")
    return normalized


def _validate_category_for_model(code: str) -> str:
    normalized = code.strip().lower()
    if normalized not in categories_by_code():
        raise ValueError("Trip category code is not in the approved catalog")
    return normalized


class TripCoordinates(BaseModel):
    departure_latitude: Latitude | None = None
    departure_longitude: Longitude | None = None
    destination_latitude: Latitude | None = None
    destination_longitude: Longitude | None = None

    @model_validator(mode="after")
    def validate_coordinate_pairs(self):
        for endpoint in ("departure", "destination"):
            latitude = f"{endpoint}_latitude"
            longitude = f"{endpoint}_longitude"
            fields = self.model_fields_set & {latitude, longitude}
            if len(fields) == 1 or (getattr(self, latitude) is None) != (getattr(self, longitude) is None):
                raise ValueError(f"Send {latitude} and {longitude} together, both numeric or both null")
        return self


class TripCreate(TripCoordinates):
    title: str = Field(min_length=1, max_length=180)
    description: str = Field(min_length=1)
    category_code: str = Field(min_length=1, max_length=40)
    departure_wilaya_code: str = Field(pattern=r"^\d{2}$")
    departure_city: str = Field(min_length=1, max_length=120)
    departure_location: str = Field(min_length=1)
    destination_wilaya_code: str = Field(pattern=r"^\d{2}$")
    destination_city: str = Field(min_length=1, max_length=120)
    destination_location: str = Field(min_length=1)
    starts_at: TripInstant
    ends_at: TripInstant
    duration_days: int = Field(ge=1, le=365)
    price_per_person_dzd: Decimal = Field(ge=0, max_digits=12, decimal_places=2)
    capacity: int = Field(ge=1, le=10000)
    allow_companions: bool = False
    max_participants_per_reservation: int = Field(default=1, ge=1, le=100)
    included_services: list[str] = Field(default_factory=list)
    excluded_services: list[str] = Field(default_factory=list)
    schedule_description: str | None = None
    requirements_description: str | None = None

    model_config = ConfigDict(extra="forbid")

    @model_validator(mode="after")
    def validate_trip(self):
        trip_duration_days(self.starts_at, self.ends_at, self.duration_days)
        if not self.allow_companions and self.max_participants_per_reservation != 1:
            raise ValueError("Maximum participants must be 1 when companions are disabled")
        try:
            self.departure_wilaya_code = _validate_wilaya_for_model(self.departure_wilaya_code)
            self.destination_wilaya_code = _validate_wilaya_for_model(self.destination_wilaya_code)
        except ValueError as exc:
            raise ValueError(str(exc)) from exc
        self.category_code = _validate_category_for_model(self.category_code)
        return self


class TripUpdate(TripCoordinates):
    title: str | None = Field(default=None, min_length=1, max_length=180)
    description: str | None = Field(default=None, min_length=1)
    category_code: str | None = Field(default=None, min_length=1, max_length=40)
    departure_wilaya_code: str | None = Field(default=None, pattern=r"^\d{2}$")
    departure_city: str | None = Field(default=None, min_length=1, max_length=120)
    departure_location: str | None = Field(default=None, min_length=1)
    destination_wilaya_code: str | None = Field(default=None, pattern=r"^\d{2}$")
    destination_city: str | None = Field(default=None, min_length=1, max_length=120)
    destination_location: str | None = Field(default=None, min_length=1)
    starts_at: TripInstant | None = None
    ends_at: TripInstant | None = None
    duration_days: int | None = Field(default=None, ge=1, le=365)
    price_per_person_dzd: Decimal | None = Field(default=None, ge=0, max_digits=12, decimal_places=2)
    capacity: int | None = Field(default=None, ge=1, le=10000)
    allow_companions: bool | None = None
    max_participants_per_reservation: int | None = Field(default=None, ge=1, le=100)
    included_services: list[str] | None = None
    excluded_services: list[str] | None = None
    schedule_description: str | None = None
    requirements_description: str | None = None

    model_config = ConfigDict(extra="forbid")

    @model_validator(mode="after")
    def validate_catalog_values(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one field to update")
        for field in self.model_fields_set & {"starts_at", "ends_at", "duration_days", "price_per_person_dzd"}:
            if getattr(self, field) is None:
                raise ValueError(f"{field} cannot be null")
        for attr in ("departure_wilaya_code", "destination_wilaya_code"):
            code = getattr(self, attr)
            if code is not None:
                try:
                    setattr(self, attr, _validate_wilaya_for_model(code))
                except ValueError as exc:
                    raise ValueError(str(exc)) from exc
        if self.category_code is not None:
            self.category_code = _validate_category_for_model(self.category_code)
        if self.allow_companions is False and self.max_participants_per_reservation not in (None, 1):
            raise ValueError("Maximum participants must be 1 when companions are disabled")
        return self


class TripResponse(TripCoordinates):
    id: UUID
    agency_id: UUID
    title: str
    description: str
    category_code: str
    departure_wilaya_code: str
    departure_city: str
    departure_location: str
    destination_wilaya_code: str
    destination_city: str
    destination_location: str
    starts_at: datetime | None
    ends_at: datetime | None
    duration_days: int
    price_per_person_dzd: Decimal
    capacity: int
    allow_companions: bool
    max_participants_per_reservation: int
    included_services: list[str]
    excluded_services: list[str]
    schedule_description: str | None
    requirements_description: str | None
    status: str
    published_at: datetime | None

    model_config = ConfigDict(from_attributes=True)


class PublishedTripUpdate(TripCoordinates):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    expected_revision: str = Field(min_length=1, max_length=64)
    title: str | None = Field(default=None, min_length=1, max_length=180)
    description: str | None = Field(default=None, min_length=1)
    starts_at: TripInstant | None = None
    ends_at: TripInstant | None = None
    departure_wilaya_code: str | None = Field(default=None, pattern=r"^\d{2}$")
    departure_city: str | None = Field(default=None, min_length=1, max_length=120)
    departure_location: str | None = Field(default=None, min_length=1)
    destination_wilaya_code: str | None = Field(default=None, pattern=r"^\d{2}$")
    destination_city: str | None = Field(default=None, min_length=1, max_length=120)
    destination_location: str | None = Field(default=None, min_length=1)

    @model_validator(mode="after")
    def validate_operations(self):
        for field in self.model_fields_set - {"expected_revision"} - COORDINATE_FIELDS:
            value = getattr(self, field)
            if value is None:
                raise ValueError(f"{field} cannot be null")
            if field in {"departure_wilaya_code", "destination_wilaya_code"}:
                setattr(self, field, _validate_wilaya_for_model(value))
        return self


class TripCover(BaseModel):
    file_id: UUID
    url: str


class AgencyTripResponse(TripResponse):
    can_delete: bool = False
    cover_image_url: str | None = None


class PublishedTripDetails(BaseModel):
    trip: TripResponse
    revision: str
    operations_locked: bool
    cover: TripCover | None = None


class TripSearchResult(BaseModel):
    trip: TripResponse
    cover_image_url: str | None = None
    confirmed_seats: int
    available_seats: int
    agency_name: str
    agency_verification_status: str


class TripSearchResponse(BaseModel):
    items: list[TripSearchResult]
    total: int
    limit: int
    offset: int
    min_price_dzd: Decimal | None
    max_price_dzd: Decimal | None
    has_more: bool


class NearbyTripResult(TripSearchResult):
    distance_km: float | None


class NearbyTripResponse(TripSearchResponse):
    items: list[NearbyTripResult]


class TripSearchFilters(BaseModel):
    query: str | None = Field(default=None, min_length=1, max_length=120)
    sort_by: str = Field(default='starts_soon', pattern='^(starts_soon|price_low_to_high|price_high_to_low|most_available)$')
    departure_wilaya_code: str | None = Field(default=None, pattern=r"^\d{2}$")
    destination_wilaya_code: str | None = Field(default=None, pattern=r"^\d{2}$")
    category_code: str | None = Field(default=None, min_length=1, max_length=40)
    starts_after: datetime | None = None
    starts_before: datetime | None = None
    duration_days: int | None = Field(default=None, ge=1)
    min_price_dzd: Decimal | None = Field(default=None, ge=0)
    max_price_dzd: Decimal | None = Field(default=None, ge=0)
    available_only: bool = False
    limit: int = Field(default=20, ge=1, le=100)
    offset: int = Field(default=0, ge=0)

    @model_validator(mode="after")
    def validate_filters(self):
        for attr in ("departure_wilaya_code", "destination_wilaya_code"):
            code = getattr(self, attr)
            if code is not None:
                try:
                    setattr(self, attr, _validate_wilaya_for_model(code))
                except ValueError as exc:
                    raise ValueError(str(exc)) from exc
        if self.category_code:
            self.category_code = _validate_category_for_model(self.category_code)
        if self.query is not None:
            self.query = self.query.strip()
            if not self.query:
                self.query = None
        if self.starts_after and self.starts_before and self.starts_after > self.starts_before:
            raise ValueError("starts_after must not be later than starts_before")
        if self.min_price_dzd is not None and self.max_price_dzd is not None and self.min_price_dzd > self.max_price_dzd:
            raise ValueError("min_price_dzd must not exceed max_price_dzd")
        return self


class NearbyTripFilters(TripSearchFilters):
    sort_by: Literal["nearest"] = "nearest"
    reference_latitude: Latitude
    reference_longitude: Longitude
