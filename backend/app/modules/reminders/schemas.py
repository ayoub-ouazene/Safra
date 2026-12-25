from typing import Literal
from pydantic import BaseModel, ConfigDict, Field

Locale = Literal["en", "fr", "ar"]


class PreferencesPatch(BaseModel):
    tips_enabled: bool | None = None
    offers_enabled: bool | None = None
    discovery_push_enabled: bool | None = None
    locale: Locale | None = None
    model_config = ConfigDict(extra="forbid")


class ReminderAction(BaseModel):
    event: Literal["shown", "clicked", "snoozed", "dismissed", "never_again", "abandoned"]
    model_config = ConfigDict(extra="forbid")


class FeatureUsed(BaseModel):
    feature: Literal["tickets", "memories", "sharing"]
    model_config = ConfigDict(extra="forbid")


class CampaignPatch(BaseModel):
    enabled: bool
    push_enabled: bool
    priority: int = Field(ge=0, le=100)
    cooldown_days: int = Field(ge=2, le=365)
    max_impressions: int = Field(ge=1, le=5)
    threshold_days: int = Field(ge=0, le=365)
    threshold_count: int = Field(default=0, ge=0, le=100)
    expected_version: int = Field(ge=1)
    actor: str = Field(min_length=1, max_length=254)
    model_config = ConfigDict(extra="forbid")


class PreviewTarget(BaseModel):
    email: str = Field(min_length=3, max_length=254)
    actor: str = Field(min_length=1, max_length=254)
    model_config = ConfigDict(extra="forbid")


class PreviewRequest(PreviewTarget):
    campaign_id: str = Field(max_length=40)
