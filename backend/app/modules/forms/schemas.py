from datetime import datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, model_validator

FIELD_TYPES = {"text", "textarea", "number", "phone", "email", "date", "single_choice", "multiple_choice", "file"}
ANSWER_SCOPES = {"booking", "participant"}
SUPPORTED_UPLOAD_MIME_TYPES = {"application/pdf", "image/jpeg", "image/png", "image/webp"}


class FormFieldInput(BaseModel):
    field_key: str = Field(min_length=1, max_length=80, pattern=r"^[a-zA-Z0-9_-]+$")
    label: str = Field(min_length=1, max_length=180)
    help_text: str | None = None
    placeholder: str | None = Field(default=None, max_length=180)
    field_type: str
    answer_scope: str = "participant"
    is_required: bool = False
    options_json: list | dict = Field(default_factory=list)
    validation_json: dict = Field(default_factory=dict)
    allowed_mime_types: list[str] = Field(default_factory=list)
    max_file_count: int | None = Field(default=None, ge=1, le=5)
    is_active: bool = True
    sort_order: int = Field(default=0, ge=0, le=32767)

    model_config = ConfigDict(extra="forbid")

    @model_validator(mode="after")
    def validate_field(self):
        if self.field_type not in FIELD_TYPES:
            raise ValueError("Unsupported registration field type")
        if self.answer_scope not in ANSWER_SCOPES:
            raise ValueError("Unsupported answer scope")
        if self.field_type == "file":
            if not self.allowed_mime_types:
                self.allowed_mime_types = sorted(SUPPORTED_UPLOAD_MIME_TYPES)
            if not set(self.allowed_mime_types).issubset(SUPPORTED_UPLOAD_MIME_TYPES):
                raise ValueError("File field contains an unsupported MIME type")
            if self.max_file_count is None:
                self.max_file_count = 1
        elif self.allowed_mime_types or self.max_file_count is not None:
            raise ValueError("File upload options are only valid for file fields")
        return self


class FormDraftUpdate(BaseModel):
    expected_revision: str | None = None
    title: str = Field(min_length=1, max_length=180)
    instructions: str | None = None
    fields: list[FormFieldInput] = Field(min_length=1, max_length=100)

    model_config = ConfigDict(extra="forbid")

    @model_validator(mode="after")
    def unique_field_keys(self):
        keys = [field.field_key for field in self.fields]
        if len(keys) != len(set(keys)):
            raise ValueError("Form field keys must be unique")
        return self


class FormFieldResponse(BaseModel):
    id: UUID
    form_version_id: UUID
    allowed_mime_types: list[str] = Field(default_factory=list)
    max_file_count: int | None = None
    field_key: str
    label: str
    help_text: str | None
    placeholder: str | None
    field_type: str
    answer_scope: str
    is_required: bool
    options_json: list | dict
    validation_json: dict
    sort_order: int
    is_active: bool

    model_config = ConfigDict(from_attributes=True)


class FormResponse(BaseModel):
    revision: str | None = None
    id: UUID | None
    trip_id: UUID
    version_number: int
    title: str
    instructions: str | None
    version_status: str
    is_current: bool
    published_at: datetime | None
    fields: list[FormFieldResponse]

    model_config = ConfigDict(from_attributes=True)


class AgencyFormResponse(FormResponse):
    has_published_version: bool
