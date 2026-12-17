import re
from datetime import datetime
from typing import Literal
from uuid import UUID

from app.modules.profiles.schemas import (
    AgencyLocationDetails,
    AgencyName,
    AgencyPhone,
    ContactEmail,
)
from app.modules.profiles.validation import (
    AlgerianPhone,
    BirthDate,
    ProfileName,
    ResidenceWilaya,
)
from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator


class TravelerRegistrationDetails(BaseModel):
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


class TravelerRegistration(TravelerRegistrationDetails):
    email: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=6, max_length=128, repr=False)

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: str) -> str:
        normalized = value.strip().lower()
        if not re.fullmatch(r"[^@\s]+@[^@\s]+\.[^@\s]+", normalized):
            raise ValueError("Enter a valid email address")
        return normalized


class AgencyRegistrationDetails(AgencyLocationDetails):
    agency_name: AgencyName
    contact_phone_e164: AgencyPhone


class AgencyRegistration(AgencyRegistrationDetails):
    email: ContactEmail
    password: str = Field(min_length=6, max_length=128, repr=False)


class RegistrationChallenge(BaseModel):
    challenge_id: UUID
    expires_at: datetime
    resend_after: datetime
    delivery_status: Literal["pending", "accepted", "failed", "uncertain"]


class RegistrationStatus(BaseModel):
    registration_id: UUID
    account_type: Literal["traveler", "agency_owner"]
    state: Literal["pending", "completed", "cancelled", "expired"]
    expires_at: datetime
    challenge: RegistrationChallenge | None = None
    resend_available: bool = False


class RegistrationStarted(RegistrationStatus):
    continuation_token: str = Field(repr=False)


class RegistrationVerification(BaseModel):
    model_config = ConfigDict(extra="forbid")

    challenge_id: UUID
    code: str = Field(max_length=64, repr=False)


class RegistrationResend(BaseModel):
    model_config = ConfigDict(extra="forbid")

    challenge_id: UUID | None = None


class GoogleTokenRequest(BaseModel):
    id_token: str = Field(min_length=20, max_length=8192, repr=False)


class GoogleTravelerRegistration(GoogleTokenRequest, TravelerRegistrationDetails):
    pass


class GoogleAgencyRegistration(GoogleTokenRequest, AgencyRegistrationDetails):
    pass


class LoginRequest(BaseModel):
    email: str = Field(min_length=3, max_length=254)
    password: str = Field(min_length=1, max_length=128, repr=False)
    google_id_token: str | None = Field(
        default=None, min_length=20, max_length=8192, repr=False
    )

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: str) -> str:
        normalized = value.strip().lower()
        if (
            "@" not in normalized
            or normalized.startswith("@")
            or normalized.endswith("@")
        ):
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
