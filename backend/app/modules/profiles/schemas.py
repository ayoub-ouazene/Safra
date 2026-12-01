from datetime import date

from app.modules.profiles.validation import (
    AlgerianPhone,
    BirthDate,
    ProfileName,
    ResidenceWilaya,
)
from pydantic import BaseModel, ConfigDict, Field, model_validator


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


class TravelerProfileUpdate(BaseModel):
    full_name: ProfileName | None = None
    date_of_birth: BirthDate | None = None
    phone_e164: AlgerianPhone | None = None
    home_wilaya_code: ResidenceWilaya | None = None
    home_city: str | None = Field(default=None, max_length=120)

    model_config = ConfigDict(extra="forbid")

    @model_validator(mode="after")
    def require_at_least_one_change(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one profile field to update")
        if any(
            getattr(self, key) is None for key in self.model_fields_set - {"home_city"}
        ):
            raise ValueError("Required profile fields cannot be cleared")
        return self


class AgencyProfileUpdate(BaseModel):
    agency_name: str | None = Field(default=None, min_length=1, max_length=180)
    contact_email: str | None = Field(default=None, max_length=254)
    contact_phone_e164: str | None = Field(default=None, max_length=20)
    wilaya_code: str | None = Field(default=None, pattern=r"^\d{2}$")
    city: str | None = Field(default=None, max_length=120)
    address_text: str | None = None
    description: str | None = None
    website_url: str | None = None

    model_config = ConfigDict(extra="forbid")

    @model_validator(mode="after")
    def require_at_least_one_change(self):
        if not self.model_fields_set:
            raise ValueError("Provide at least one agency field to update")
        return self


class AgencyProfileResponse(BaseModel):
    agency_id: str
    agency_name: str
    contact_email: str | None = None
    contact_phone_e164: str
    wilaya_code: str | None = None
    city: str | None = None
    address_text: str | None = None
    description: str | None = None
    website_url: str | None = None
    verification_status: str
