from datetime import datetime, timezone
from uuid import UUID, uuid4

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import AgencyProfile
from app.db.models_reservations import TripFormField, TripFormVersion
from app.db.models_trips import Trip
from app.modules.forms.schemas import FormDraftUpdate


class RegistrationFormService:
    def __init__(self, db: Session) -> None:
        self.db = db

    def _owned_trip(self, owner_user_id: UUID, trip_id: UUID) -> Trip:
        trip = self.db.scalar(
            select(Trip).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
                Trip.id == trip_id,
                AgencyProfile.owner_user_id == owner_user_id,
            )
        )
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        return trip

    def get_agency_form(self, owner_user_id: UUID, trip_id: UUID) -> dict[str, object]:
        self._owned_trip(owner_user_id, trip_id)
        version = self.db.scalar(
            select(TripFormVersion).where(
                TripFormVersion.trip_id == trip_id,
                TripFormVersion.version_status == "draft",
            ).order_by(TripFormVersion.version_number.desc())
        )
        if version is None:
            version = self.db.scalar(
                select(TripFormVersion).where(
                    TripFormVersion.trip_id == trip_id,
                    TripFormVersion.is_current.is_(True),
                )
            )
        if version is None:
            return {"id": None, "trip_id": trip_id, "version_number": 0, "title": "Registration form", "instructions": None, "version_status": "draft", "is_current": False, "published_at": None, "fields": []}
        fields = list(self.db.scalars(
            select(TripFormField).where(TripFormField.form_version_id == version.id).order_by(TripFormField.sort_order, TripFormField.id)
        ))
        return {"id": version.id, "trip_id": trip_id, "version_number": version.version_number,
                "title": version.title, "instructions": version.instructions, "version_status": version.version_status,
                "is_current": version.is_current, "published_at": version.published_at, "fields": fields}

    def save_draft(self, owner_user_id: UUID, trip_id: UUID, payload: FormDraftUpdate) -> dict[str, object]:
        self._owned_trip(owner_user_id, trip_id)
        now = datetime.now(timezone.utc)
        version = self.db.scalar(
            select(TripFormVersion).where(
                TripFormVersion.trip_id == trip_id,
                TripFormVersion.version_status == "draft",
            ).order_by(TripFormVersion.version_number.desc()).with_for_update()
        )
        if version is None:
            last_version = self.db.scalar(
                select(func.max(TripFormVersion.version_number)).where(TripFormVersion.trip_id == trip_id)
            ) or 0
            agency_owner = self.db.scalar(select(AgencyProfile.owner_user_id).where(AgencyProfile.owner_user_id == owner_user_id))
            version = TripFormVersion(
                id=uuid4(),
                trip_id=trip_id,
                version_number=last_version + 1,
                title=payload.title.strip(),
                instructions=payload.instructions,
                version_status="draft",
                is_current=False,
                created_by_user_id=agency_owner,
                created_at=now,
                updated_at=now,
            )
            self.db.add(version)
            self.db.flush()
        else:
            version.title = payload.title.strip()
            version.instructions = payload.instructions
            version.updated_at = now
            self.db.query(TripFormField).filter(TripFormField.form_version_id == version.id).delete(synchronize_session=False)
            self.db.flush()

        for field in payload.fields:
            self.db.add(TripFormField(
                id=uuid4(),
                form_version_id=version.id,
                allowed_mime_types=list(field.allowed_mime_types),
                max_file_count=field.max_file_count,
                **{key: value for key, value in field.model_dump().items() if key not in {"allowed_mime_types", "max_file_count"}},
                created_at=now,
            ))
        try:
            self.db.commit()
        except Exception:
            self.db.rollback()
            raise
        return self.get_agency_form(owner_user_id, trip_id)

    def publish_draft(self, owner_user_id: UUID, trip_id: UUID) -> dict[str, object]:
        self._owned_trip(owner_user_id, trip_id)
        version = self.db.scalar(
            select(TripFormVersion).where(
                TripFormVersion.trip_id == trip_id,
                TripFormVersion.version_status == "draft",
            ).order_by(TripFormVersion.version_number.desc()).with_for_update()
        )
        if version is None:
            raise AppError("FORM_DRAFT_NOT_FOUND", "A registration-form draft must be saved before publishing.", status_code=404)
        if not self.db.scalar(select(func.count()).select_from(TripFormField).where(
            TripFormField.form_version_id == version.id, TripFormField.is_active.is_(True)
        )):
            raise AppError("FORM_EMPTY", "A registration form must have at least one active field.", status_code=409)
        now = datetime.now(timezone.utc)
        old_current = self.db.scalars(
            select(TripFormVersion).where(TripFormVersion.trip_id == trip_id, TripFormVersion.is_current.is_(True)).with_for_update()
        )
        for old in old_current:
            old.is_current = False
            old.updated_at = now
        version.version_status = "published"
        version.is_current = True
        version.published_at = now
        version.updated_at = now
        try:
            self.db.commit()
        except Exception:
            self.db.rollback()
            raise
        return self.get_agency_form(owner_user_id, trip_id)

    def get_public_form(self, trip_id: UUID) -> dict[str, object]:
        trip = self.db.scalar(select(Trip).where(Trip.id == trip_id, Trip.status == "published"))
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Published trip was not found.", status_code=404)
        version = self.db.scalar(select(TripFormVersion).where(
            TripFormVersion.trip_id == trip_id,
            TripFormVersion.is_current.is_(True),
            TripFormVersion.version_status == "published",
        ))
        if version is None:
            raise AppError("FORM_NOT_FOUND", "Published registration form was not found.", status_code=404)
        fields = list(self.db.scalars(select(TripFormField).where(
            TripFormField.form_version_id == version.id,
            TripFormField.is_active.is_(True),
        ).order_by(TripFormField.sort_order, TripFormField.id)))
        return {"id": version.id, "trip_id": trip_id, "version_number": version.version_number,
                "title": version.title, "instructions": version.instructions, "version_status": version.version_status,
                "is_current": version.is_current, "published_at": version.published_at, "fields": fields}


