from datetime import datetime, timezone
from uuid import UUID, uuid4

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.db.models import AgencyProfile, User
from app.db.models_reservations import TripFormField, TripFormVersion
from app.db.models_trips import Trip
from app.modules.forms.schemas import FormDraftUpdate, LOCATION_KEY
from app.modules.billing.access import has_active_pro


class RegistrationFormService:
    def __init__(self, db: Session) -> None:
        self.db = db

    def _owned_trip(self, owner_user_id: UUID, trip_id: UUID, *, lock: bool = False) -> Trip:
        query = (
            select(Trip).join(AgencyProfile, AgencyProfile.id == Trip.agency_id).where(
                Trip.id == trip_id,
                AgencyProfile.owner_user_id == owner_user_id,
                AgencyProfile.removed_at.is_(None), Trip.removed_at.is_(None),
            )
        )
        trip = self.db.scalar(query.with_for_update(of=Trip) if lock else query)
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Trip was not found.", status_code=404)
        return trip

    def _pro(self, trip: Trip) -> bool:
        return has_active_pro(self.db.get(AgencyProfile, trip.agency_id))

    def get_agency_form(self, owner_user_id: UUID, trip_id: UUID) -> dict[str, object]:
        trip = self._owned_trip(owner_user_id, trip_id)
        current = self._current_published_version(trip_id)
        draft = self.db.scalar(
            select(TripFormVersion).where(
                TripFormVersion.trip_id == trip_id,
                TripFormVersion.version_status == "draft",
            ).order_by(TripFormVersion.version_number.desc())
        )
        version = draft or current
        if version is None:
            return {"revision": "0", "id": None, "trip_id": trip_id, "version_number": 0, "title": "Registration form", "instructions": None, "version_status": "draft", "is_current": False, "published_at": None, "fields": [], "has_published_version": False}
        fields = list(self.db.scalars(
            select(TripFormField).where(TripFormField.form_version_id == version.id).order_by(TripFormField.sort_order, TripFormField.id)
        ))
        if any(f.field_key == LOCATION_KEY for f in fields) and not self._pro(trip):
            fields = [f for f in fields if f.field_key != LOCATION_KEY]
        return {"revision": self._revision(version), "id": version.id, "trip_id": trip_id, "version_number": version.version_number,
                "title": version.title, "instructions": version.instructions, "version_status": version.version_status,
                "is_current": version.is_current, "published_at": version.published_at, "fields": fields,
                "has_published_version": current is not None}

    def _current_published_version(self, trip_id: UUID) -> TripFormVersion | None:
        return self.db.scalar(select(TripFormVersion).where(
            TripFormVersion.trip_id == trip_id,
            TripFormVersion.is_current.is_(True),
            TripFormVersion.version_status == "published",
        ))

    def _require_editable_trip(self, owner_user_id: UUID, trip_id: UUID) -> Trip:
        trip = self._owned_trip(owner_user_id, trip_id, lock=True)
        if trip.status not in {"draft", "published"}:
            raise AppError(
                "TRIP_STATE_CONFLICT",
                "Registration forms can only be changed for draft or published trips.",
                status_code=409,
            )

        return trip

    @staticmethod
    def _revision(version: TripFormVersion) -> str:
        return f"{version.id}/{version.updated_at.isoformat()}"

    def _check_revision(
        self, owner_id: UUID, trip_id: UUID, expected: str | None
    ) -> None:
        if (
            expected is not None
            and expected != self.get_agency_form(owner_id, trip_id)["revision"]
        ):
            raise AppError(
                "FORM_CHANGED",
                "Another editor changed this form. Reopen it to load the latest questions.",
                status_code=409,
            )

    def save_draft(self, owner_user_id: UUID, trip_id: UUID, payload: FormDraftUpdate) -> dict[str, object]:
        trip = self._require_editable_trip(owner_user_id, trip_id)
        if any(f.field_key == LOCATION_KEY for f in payload.fields) and not self._pro(trip):
            raise AppError("PRO_REQUIRED", "An active Pro plan is required.", status_code=403)
        self._check_revision(owner_user_id, trip_id, payload.expected_revision)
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
            version = TripFormVersion(
                id=uuid4(),
                trip_id=trip_id,
                version_number=last_version + 1,
                title=payload.title.strip(),
                instructions=payload.instructions,
                version_status="draft",
                is_current=False,
                created_by_user_id=owner_user_id,
                created_at=now,
                updated_at=now,
            )
            self.db.add(version)
            self.db.flush()
        else:
            version.title = payload.title.strip()
            version.instructions = payload.instructions
            version.updated_at = now

        existing = {row.field_key: row for row in self.db.scalars(
            select(TripFormField).where(TripFormField.form_version_id == version.id)
        )}
        for field in payload.fields:
            row = existing.pop(field.field_key, None)
            if row is None:
                row = TripFormField(id=uuid4(), form_version_id=version.id, created_at=now)
                self.db.add(row)
            for key, value in field.model_dump().items():
                setattr(row, key, value)
        for removed in existing.values():
            self.db.delete(removed)
        try:
            self.db.flush()
            self.db.refresh(version)
            result = self.get_agency_form(owner_user_id, trip_id)
            self.db.commit()
        except Exception:
            self.db.rollback()
            raise
        return result

    def publish_draft(self, owner_user_id: UUID, trip_id: UUID, expected_revision: str | None = None) -> dict[str, object]:
        trip = self._require_editable_trip(owner_user_id, trip_id)
        self._check_revision(owner_user_id, trip_id, expected_revision)
        version = self.db.scalar(
            select(TripFormVersion).where(
                TripFormVersion.trip_id == trip_id,
                TripFormVersion.version_status == "draft",
            ).order_by(TripFormVersion.version_number.desc()).with_for_update()
        )
        if version is None:
            raise AppError("FORM_DRAFT_NOT_FOUND", "A registration-form draft must be saved before publishing.", status_code=404)
        if self.db.scalar(select(TripFormField.id).where(
            TripFormField.form_version_id == version.id, TripFormField.field_key == LOCATION_KEY
        )) and not self._pro(trip):
            raise AppError("PRO_REQUIRED", "An active Pro plan is required.", status_code=403)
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
        self.db.flush()
        version.version_status = "published"
        version.is_current = True
        version.published_at = now
        version.updated_at = now
        try:
            self.db.flush()
            self.db.refresh(version)
            result = self.get_agency_form(owner_user_id, trip_id)
            self.db.commit()
        except Exception:
            self.db.rollback()
            raise
        return result

    def get_public_form(self, trip_id: UUID) -> dict[str, object]:
        trip = self.db.scalar(select(Trip).join(AgencyProfile, AgencyProfile.id == Trip.agency_id)
            .join(User, User.id == AgencyProfile.owner_user_id).where(
                Trip.id == trip_id, Trip.status == "published", Trip.removed_at.is_(None),
                AgencyProfile.removed_at.is_(None), User.deleted_at.is_(None), User.account_status == "active",
            ))
        if trip is None:
            raise AppError("TRIP_NOT_FOUND", "Published trip was not found.", status_code=404)
        version = self._current_published_version(trip_id)
        if version is None:
            raise AppError("FORM_NOT_FOUND", "Published registration form was not found.", status_code=404)
        fields = list(self.db.scalars(select(TripFormField).where(
            TripFormField.form_version_id == version.id,
            TripFormField.is_active.is_(True),
        ).order_by(TripFormField.sort_order, TripFormField.id)))
        if any(f.field_key == LOCATION_KEY for f in fields) and not self._pro(trip):
            fields = [f for f in fields if f.field_key != LOCATION_KEY]
        return {"id": version.id, "trip_id": trip_id, "version_number": version.version_number,
                "title": version.title, "instructions": version.instructions, "version_status": version.version_status,
                "is_current": version.is_current, "published_at": version.published_at, "fields": fields}


