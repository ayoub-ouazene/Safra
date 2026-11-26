from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field


class NotificationResponse(BaseModel):
    id: UUID
    notification_type: str
    title: str
    body: str
    data_json: dict
    related_trip_id: UUID | None
    related_reservation_id: UUID | None
    related_announcement_id: UUID | None
    read_at: datetime | None
    created_at: datetime

    model_config = {"from_attributes": True}


class PushDeviceRequest(BaseModel):
    fcm_token: str = Field(min_length=1, max_length=4096)
    platform: str = Field(pattern="^(android|ios)$")
    device_label: str | None = Field(default=None, max_length=160)


class PushDeviceResponse(BaseModel):
    id: UUID
    fcm_token: str
    platform: str
    device_label: str | None
    last_seen_at: datetime
    revoked_at: datetime | None

    model_config = {"from_attributes": True}
