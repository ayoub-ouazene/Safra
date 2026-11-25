from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field


class AnnouncementCreateRequest(BaseModel):
    title: str = Field(min_length=1, max_length=180)
    body: str = Field(min_length=1)
    is_urgent: bool = False


class AnnouncementResponse(BaseModel):
    id: UUID
    trip_id: UUID
    agency_id: UUID
    author_user_id: UUID
    title: str
    body: str
    is_urgent: bool
    announcement_status: str
    published_at: datetime

    model_config = {"from_attributes": True}
