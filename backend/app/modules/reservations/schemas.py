import re
from datetime import date, datetime
from typing import Any, Literal
from uuid import UUID

from pydantic import BaseModel, Field, field_validator


class ParticipantInput(BaseModel):
    full_name: str = Field(min_length=1, max_length=160)
    phone_e164: str | None = Field(default=None, max_length=20)
    email: str | None = Field(default=None, max_length=254)
    date_of_birth: date | None = None

    @field_validator("phone_e164")
    @classmethod
    def reject_nine_prefix(cls, value: str | None) -> str | None:
        if value is None:
            return None
        compact = re.sub(r"[ ()-]", "", value.strip())
        if compact.startswith("00213"):
            compact = "+" + compact[2:]
        if compact.startswith("09") or compact.startswith("+2139"):
            raise ValueError("09 numbers are not accepted")
        return value


class AnswerInput(BaseModel):
    field_id: UUID
    value: Any = None
    file_ids: list[UUID] = Field(default_factory=list)


class ParticipantAnswerInput(BaseModel):
    participant_order: int = Field(ge=1)
    field_id: UUID
    value: Any = None
    file_ids: list[UUID] = Field(default_factory=list)


class ReservationCreateRequest(BaseModel):
    form_version_id: UUID
    participants: list[ParticipantInput] = Field(min_length=1)
    booking_answers: list[AnswerInput] = Field(default_factory=list)
    participant_answers: list[ParticipantAnswerInput] = Field(default_factory=list)
    idempotency_key: UUID | None = None


class ParticipantResponse(BaseModel):
    model_config = {"from_attributes": True}

    id: UUID
    participant_order: int
    is_primary: bool
    full_name: str
    phone_e164: str | None
    email: str | None
    date_of_birth: date | None


class StatusHistoryEntry(BaseModel):
    model_config = {"from_attributes": True}

    from_status: str | None
    to_status: str
    reason: str | None
    created_at: datetime


class TripSummary(BaseModel):
    model_config = {"from_attributes": True}

    id: UUID
    title: str
    cover_image_url: str | None = None
    departure_city: str
    departure_location: str
    destination_location: str
    price_per_person_dzd: str
    agency_name: str
    agency_contact_phone_e164: str | None = None
    description: str
    schedule_description: str | None
    requirements_description: str | None
    destination_wilaya_code: str
    destination_city: str
    starts_at: datetime
    ends_at: datetime


class AnswerFileResponse(BaseModel):
    id: UUID
    filename: str
    mime_type: str
    size_bytes: int


class ReservationAnswerResponse(BaseModel):
    files: list[AnswerFileResponse] = Field(default_factory=list)
    field_id: UUID
    participant_order: int | None
    value: Any = None
    file_ids: list[UUID] = Field(default_factory=list)


class ReservationResponse(BaseModel):
    id: UUID
    reference_code: str
    status: str
    seat_count: int
    submitted_at: datetime
    primary_avatar_asset_id: UUID | None = None
    trip: TripSummary
    participants: list[ParticipantResponse]
    status_history: list[StatusHistoryEntry]
    next_action: str
    form_version_id: UUID
    form: dict
    answers: list[ReservationAnswerResponse]


class ReservationPassParticipantResponse(BaseModel):
    participant_id: UUID
    participant_order: int
    full_name: str
    is_primary: bool
    code: str | None
    checked_in_at: datetime | None = None


class ReservationPassesResponse(BaseModel):
    can_share_location: bool = False
    reservation_id: UUID
    trip_title: str
    trip_starts_at: datetime
    trip_ends_at: datetime
    state: str
    participants: list[ReservationPassParticipantResponse]


class CheckinScanRequest(BaseModel):
    code: str = Field(min_length=1, max_length=200)


class OfflineCheckinTicket(BaseModel):
    fingerprint: str
    checked_in: bool


class OfflineCheckinRoster(BaseModel):
    trip_title: str
    snapshot: str
    prepared_at: datetime
    expires_at: datetime
    tickets: list[OfflineCheckinTicket]


class OfflineCheckinOperation(BaseModel):
    operation_id: UUID
    pass_id: UUID
    snapshot: str = Field(min_length=1, max_length=1024)
    proof: str = Field(pattern=r"^[0-9a-f]{64}$")


class OfflineCheckinResult(BaseModel):
    result: Literal[
        "checked_in", "already_checked_in", "invalid_snapshot", "session_closed",
        "ticket_inactive", "attendance_changed",
    ]


class CheckinUndoRequest(BaseModel):
    reason: str | None = Field(default=None, max_length=500)


class CheckinResultResponse(BaseModel):
    result: str
    participant_id: UUID
    full_name: str
    reservation_id: UUID
    participant_order: int
    checked_in_at: datetime | None


class CheckinRosterItem(BaseModel):
    participant_id: UUID
    reservation_id: UUID
    full_name: str
    participant_order: int
    is_primary: bool
    checked_in_at: datetime | None


class CheckinSummaryResponse(BaseModel):
    state: str
    trip_title: str
    trip_ends_at: datetime
    started_at: datetime | None
    ended_at: datetime | None
    total: int
    checked_in: int
    not_checked_in: int
    filtered_total: int
    items: list[CheckinRosterItem]


class ReservationListItem(BaseModel):
    model_config = {"from_attributes": True}

    id: UUID
    reference_code: str
    trip_id: UUID
    booker_user_id: UUID
    status: str
    seat_count: int
    submitted_at: datetime
    primary_name: str | None = None
    trip_title: str | None = None


class ReservationDecisionRequest(BaseModel):
    decision: str = Field(pattern="^(confirm|reject|waitlist|approve_cancellation)$")
    reason: str | None = Field(default=None, max_length=1000)


class ReservationWithdrawalRequest(BaseModel):
    reason: str | None = Field(default=None, max_length=1000)


class ConfirmedParticipantResponse(BaseModel):
    reservation_id: UUID
    reservation_reference_code: str
    participant_id: UUID
    participant_order: int
    is_primary: bool
    full_name: str
    avatar_asset_id: UUID | None = None
    phone_e164: str | None
    email: str | None
