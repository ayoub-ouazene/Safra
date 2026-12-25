from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, StringConstraints

ReportCategory = Literal["safety", "misleading_listing", "payment", "conduct", "other"]
ReportStatus = Literal["open", "reviewing", "resolved", "dismissed"]


class AgencyReportCreate(BaseModel):
    category: ReportCategory
    description: Annotated[str, StringConstraints(strip_whitespace=True, min_length=20, max_length=4000)]
    idempotency_key: UUID
    model_config = ConfigDict(extra="forbid")


class AgencyReportReceipt(BaseModel):
    id: UUID
    status: ReportStatus
    created_at: datetime
    model_config = ConfigDict(from_attributes=True)


class AgencyReportReviewRequest(BaseModel):
    status: ReportStatus
    note: Annotated[str, StringConstraints(strip_whitespace=True, max_length=3000)] = ""
    expected_version: int = Field(ge=1)
    reviewer: Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=254)]
    model_config = ConfigDict(extra="forbid")
