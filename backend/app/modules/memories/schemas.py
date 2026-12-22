from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, Field


class MemoriesPublishRequest(BaseModel):
    folder_url: str = Field(min_length=20, max_length=2000)
    message: str | None = Field(default=None, max_length=500)


class MemoriesResponse(BaseModel):
    trip_id: UUID
    trip_title: str
    folder_url: str
    message: str | None
    access_status: str
    published_at: datetime
    updated_at: datetime

    model_config = {"from_attributes": True}


class MemoriesLinkCheckResponse(BaseModel):
    folder_url: str
    access_status: str


class MemoriesPhoto(BaseModel):
    id: str
    name: str
    thumbnail_url: str | None = None
    open_url: str


class MemoriesPhotosResponse(BaseModel):
    photos: list[MemoriesPhoto]
    next_page_token: str | None = None
    gallery_available: bool = True
