from datetime import date, datetime
from typing import Annotated, Literal
from uuid import UUID
from urllib.parse import urlsplit

from app.modules.profiles.validation import (
    AlgerianPhone,
    BirthDate,
    ProfileName,
    ResidenceWilaya,
    normalize_phone,
)
from pydantic import (
    AfterValidator,
    BaseModel,
    ConfigDict,
    Field,
    StringConstraints,
    field_validator,
    model_validator,
)


class IdentityResponse(BaseModel):
    user_id: str
    account_type: str
    account_status: str
    email: str


class TravelerProfileResponse(BaseModel):
    date_of_birth: date | None = None
    phone_e164: str | None = None
    full_name: str
    home_wilaya_code: str | None = None
    home_city: str | None = None
    avatar_asset_id: UUID | None = None


class TravelerProfileUpdate(BaseModel):
    full_name: ProfileName | None = None
    date_of_birth: BirthDate | None = None
    phone_e164: AlgerianPhone | None = None
    home_wilaya_code: ResidenceWilaya | None = None
    home_city: str | None = Field(default=None, max_length=120)
    avatar_asset_id: UUID | None = None

    model_config = ConfigDict(extra="forbid")

    @model_validator(mode="after")
    def require_at_least_one_change(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one profile field to update")
        if any(
            getattr(self, key) is None for key in self.model_fields_set - {"home_city", "avatar_asset_id"}
        ):
            raise ValueError("Required profile fields cannot be cleared")
        return self


AgencyName = Annotated[
    str, StringConstraints(strip_whitespace=True, min_length=1, max_length=180)
]
AgencyPhone = Annotated[str, AfterValidator(normalize_phone)]
ContactEmail = Annotated[
    str,
    StringConstraints(
        strip_whitespace=True,
        to_lower=True,
        max_length=254,
        pattern=r"^[^@\s]+@[^@\s]+\.[^@\s]+$",
    ),
]


class AgencyLocationDetails(BaseModel):
    wilaya_code: ResidenceWilaya | None = None
    city: str | None = Field(default=None, max_length=120)
    address_text: str | None = None
    description: str | None = None
    website_url: str | None = None

    @field_validator(
        "city", "address_text", "description", "website_url", mode="before"
    )
    @classmethod
    def clean_optional_text(cls, value):
        return (value.strip() or None) if isinstance(value, str) else value


class AgencyProfileUpdate(AgencyLocationDetails):
    agency_name: AgencyName | None = None
    contact_email: ContactEmail | None = None
    contact_phone_e164: AgencyPhone | None = None
    logo_asset_id: UUID | None = None
    facebook_url: str | None = Field(default=None, max_length=500)
    instagram_url: str | None = Field(default=None, max_length=500)

    model_config = ConfigDict(extra="forbid")

    @field_validator("facebook_url", "instagram_url")
    @classmethod
    def validate_social_link(cls, value: str | None, info) -> str | None:
        if value is None or not value.strip():
            return None
        value = value.strip()
        parsed = urlsplit(value)
        allowed = (
            {"facebook.com", "www.facebook.com", "m.facebook.com", "fb.com"}
            if info.field_name == "facebook_url"
            else {"instagram.com", "www.instagram.com"}
        )
        if parsed.scheme != "https" or parsed.hostname not in allowed or parsed.username or parsed.password:
            raise ValueError("Use a valid HTTPS link to the selected social platform")
        return value

    @model_validator(mode="after")
    def require_at_least_one_change(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one agency field to update")
        if any(
            getattr(self, key) is None
            for key in self.model_fields_set & {"agency_name", "contact_phone_e164"}
        ):
            raise ValueError("Agency name and phone are required")
        return self


class AgencyProfileResponse(BaseModel):
    agency_id: str
    agency_name: str
    plan_tier: Literal["simple", "pro"] = "simple"
    plan_expires_at: datetime | None = None
    owner_first_name_latin: str | None = None
    owner_last_name_latin: str | None = None
    owner_first_name_arabic: str | None = None
    owner_last_name_arabic: str | None = None
    owner_date_of_birth: date | None = None
    contact_email: str | None = None
    contact_phone_e164: str
    wilaya_code: str | None = None
    city: str | None = None
    address_text: str | None = None
    description: str | None = None
    website_url: str | None = None
    facebook_url: str | None = None
    instagram_url: str | None = None
    verification_status: str
    review_note: str | None = None
    verification_reminders_dismissed: bool = False
    logo_asset_id: UUID | None = None


class PublicAgencyTrip(BaseModel):
    id: UUID
    title: str
    description: str
    departure_city: str
    departure_location: str
    destination_city: str
    destination_location: str
    starts_at: datetime
    ends_at: datetime
    price_per_person_dzd: str
    capacity: int
    cover_image_url: str | None = None


class PublicAgencyProfileResponse(BaseModel):
    agency_id: UUID
    agency_name: str
    verification_status: str
    description: str | None = None
    wilaya_code: str | None = None
    city: str | None = None
    website_url: str | None = None
    facebook_url: str | None = None
    instagram_url: str | None = None
    logo_url: str | None = None
    previous_trips: list[PublicAgencyTrip]
    previous_trips_total: int
    previous_trips_has_more: bool
    current_trips: list[PublicAgencyTrip]
    current_trips_total: int
    current_trips_has_more: bool


class AgencyVerificationDocumentInput(BaseModel):
    file_asset_id: UUID
    kind: Literal["business_registration", "operating_license", "other"]


class AgencyVerificationSubmissionRequest(BaseModel):
    documents: list[AgencyVerificationDocumentInput] = Field(min_length=1, max_length=5)
    model_config = ConfigDict(extra="forbid")


class AgencyVerificationReminderUpdate(BaseModel):
    dismissed: bool
    model_config = ConfigDict(extra="forbid")


class AgencyVerificationStatusResponse(BaseModel):
    status: str
    reminders_dismissed: bool
    submitted_at: str | None = None
    review_note: str | None = None
