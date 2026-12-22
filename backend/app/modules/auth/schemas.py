from datetime import date, datetime
from typing import Annotated, Literal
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
    algeria_today,
)
from pydantic import (
    AfterValidator,
    BaseModel,
    ConfigDict,
    Field,
    ValidationInfo,
    field_validator,
)
from pydantic_core import PydanticCustomError


def _validate_traveler_registration_age(birth_date: date) -> date:
    today = algeria_today()
    # Compare calendar components so eligibility begins on the birthday.
    if (birth_date.year, birth_date.month, birth_date.day) > (
        today.year - 12,
        today.month,
        today.day,
    ):
        raise PydanticCustomError(
            "traveler_registration_minimum_age",
            "You must be at least 12 years old to create an account.",
        )
    return birth_date


TravelerRegistrationBirthDate = Annotated[
    BirthDate, AfterValidator(_validate_traveler_registration_age)
]
RegistrationPassword = Annotated[str, Field(min_length=6, max_length=128)]


class TravelerRegistrationDetails(BaseModel):
    first_name: ProfileName
    last_name: ProfileName
    first_name_arabic: ProfileName | None = None
    last_name_arabic: ProfileName | None = None
    phone_e164: AlgerianPhone
    date_of_birth: TravelerRegistrationBirthDate
    home_wilaya_code: ResidenceWilaya

    @property
    def full_name(self) -> str:
        return f"{self.first_name} {self.last_name}"

    @field_validator("last_name")
    @classmethod
    def check_display_name(cls, last_name: str, info: ValidationInfo) -> str:
        first_name = info.data.get("first_name")
        if first_name is not None and len(first_name) + 1 + len(last_name) > 160:
            raise PydanticCustomError(
                "registration_full_name_too_long",
                "Combined name must be at most 160 characters",
            )
        return last_name


class TravelerRegistration(TravelerRegistrationDetails):
    email: ContactEmail
    password: RegistrationPassword = Field(repr=False)


class AgencyRegistrationDetails(AgencyLocationDetails):
    agency_name: AgencyName
    contact_phone_e164: AgencyPhone
    owner_first_name_latin: ProfileName | None = None
    owner_last_name_latin: ProfileName | None = None
    owner_first_name_arabic: ProfileName | None = None
    owner_last_name_arabic: ProfileName | None = None
    owner_date_of_birth: BirthDate | None = None


class AgencyRegistration(AgencyRegistrationDetails):
    email: ContactEmail
    password: RegistrationPassword = Field(repr=False)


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


class PasswordResetRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    email: ContactEmail = Field(repr=False)
    locale: str = Field(default="en", max_length=32)


class PasswordResetRequested(BaseModel):
    message: str = "If the account is eligible, a password reset email will be sent."


class PasswordResetConfirm(BaseModel):
    model_config = ConfigDict(extra="forbid")

    token: str = Field(repr=False, max_length=256)
    new_password: RegistrationPassword = Field(repr=False)


class AuthResponse(BaseModel):
    access_token: str
    refresh_token: str
    token_type: str = "bearer"
    expires_in: int
    account_type: str

    model_config = ConfigDict(extra="forbid")
