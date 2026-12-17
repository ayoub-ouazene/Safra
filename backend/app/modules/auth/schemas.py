import re

from app.modules.profiles.schemas import AgencyLocationDetails, AgencyName, AgencyPhone, ContactEmail

from app.modules.profiles.validation import (
    AlgerianPhone,
    BirthDate,
    ProfileName,
    ResidenceWilaya,
)
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator


class TravelerRegistration(BaseModel):
    email: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=6, max_length=128)
    first_name: ProfileName
    last_name: ProfileName
    phone_e164: AlgerianPhone
    date_of_birth: BirthDate
    home_wilaya_code: ResidenceWilaya

    @property
    def full_name(self) -> str:
        return f"{self.first_name} {self.last_name}"

    @model_validator(mode="after")
    def check_display_name(self):
        if len(self.full_name) > 160:
            raise ValueError("Combined name must be at most 160 characters")
        return self

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: str) -> str:
        normalized = value.strip().lower()
        if not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", normalized):
            raise ValueError("Enter a valid email address")
        return normalized


class AgencyRegistration(AgencyLocationDetails):
    email: ContactEmail
    password: str = Field(min_length=6, max_length=128)
    agency_name: AgencyName
    contact_phone_e164: AgencyPhone


class GoogleTokenRequest(BaseModel):
    id_token: str = Field(min_length=20, max_length=8192)


class GoogleTravelerRegistration(GoogleTokenRequest):
    first_name: ProfileName
    last_name: ProfileName
    phone_e164: AlgerianPhone
    date_of_birth: BirthDate
    home_wilaya_code: ResidenceWilaya

    @property
    def full_name(self) -> str:
        return f"{self.first_name} {self.last_name}"

    @model_validator(mode="after")
    def check_display_name(self):
        if len(self.full_name) > 160:
            raise ValueError("Combined name must be at most 160 characters")
        return self


class GoogleAgencyRegistration(GoogleTokenRequest, AgencyLocationDetails):
    agency_name: AgencyName
    contact_phone_e164: AgencyPhone


class LoginRequest(BaseModel):
    email: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=1, max_length=128)
    google_id_token: str | None = Field(default=None, min_length=20, max_length=8192)

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: str) -> str:
        normalized = value.strip().lower()
        if "@" not in normalized or normalized.startswith("@") or normalized.endswith("@"):
            raise ValueError("Enter a valid email address")
        return normalized


class RefreshRequest(BaseModel):
    refresh_token: str = Field(min_length=32, max_length=256)


class AuthResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    account_type: str

    model_config = ConfigDict(extra="forbid")
