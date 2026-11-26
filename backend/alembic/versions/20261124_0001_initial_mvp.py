"""Initial Safra MVP schema.

Revision ID: 20261124_0001
Revises:
Create Date: 2026-11-24
"""
from typing import Sequence, Union

from alembic import op

revision: str = "20261124_0001"
down_revision: Union[str, Sequence[str], None] = None
branch_labels: Union[str, Sequence[str], None] = None
depends_on: Union[str, Sequence[str], None] = None

_SCHEMA_SQL = r'''-- SAFRA MVP PostgreSQL schema blueprint
-- Target: PostgreSQL / Neon, accessed ONLY by the FastAPI backend.
-- This is an MVP schema, not the future all-features schema.
-- Apply through reviewed Alembic migrations. Do not run manually in production.

BEGIN;

-- UUID generation is supported by current PostgreSQL versions through gen_random_uuid().

-- -----------------------------------------------------------------------------
-- 1. ACCOUNTS AND PROFILES
-- -----------------------------------------------------------------------------

CREATE TABLE users (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    account_type        VARCHAR(24) NOT NULL CHECK (account_type IN ('traveler', 'agency_owner')),
    email               VARCHAR(254),
    phone_e164          VARCHAR(20),
    password_hash       TEXT NOT NULL,
    account_status      VARCHAR(20) NOT NULL DEFAULT 'active'
                        CHECK (account_status IN ('active', 'suspended', 'deactivated')),
    email_verified_at   TIMESTAMPTZ,
    phone_verified_at   TIMESTAMPTZ,
    last_login_at       TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    deleted_at          TIMESTAMPTZ,
    CONSTRAINT users_contact_required CHECK (email IS NOT NULL OR phone_e164 IS NOT NULL)
);

CREATE UNIQUE INDEX uq_users_email_lower ON users (lower(email)) WHERE email IS NOT NULL;
CREATE UNIQUE INDEX uq_users_phone ON users (phone_e164) WHERE phone_e164 IS NOT NULL;
CREATE INDEX ix_users_account_type_status ON users (account_type, account_status);

CREATE TABLE file_assets (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    uploaded_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    storage_provider    VARCHAR(40) NOT NULL,
    bucket_name         VARCHAR(120) NOT NULL,
    object_key          TEXT NOT NULL,
    original_filename   VARCHAR(255) NOT NULL,
    mime_type           VARCHAR(120) NOT NULL,
    size_bytes          BIGINT NOT NULL CHECK (size_bytes > 0),
    sha256_hex          CHAR(64),
    purpose             VARCHAR(32) NOT NULL CHECK (purpose IN (
                            'traveler_avatar', 'agency_logo', 'trip_image', 'reservation_upload'
                        )),
    visibility          VARCHAR(12) NOT NULL CHECK (visibility IN ('public', 'private')),
    asset_status        VARCHAR(16) NOT NULL DEFAULT 'active'
                        CHECK (asset_status IN ('active', 'blocked', 'deleted')),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (storage_provider, bucket_name, object_key)
);
CREATE INDEX ix_file_assets_uploader ON file_assets (uploaded_by_user_id, created_at DESC);

CREATE TABLE traveler_profiles (
    user_id                 UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    full_name               VARCHAR(160) NOT NULL,
    home_wilaya_code        CHAR(2),
    home_city               VARCHAR(120),
    avatar_asset_id         UUID REFERENCES file_assets(id) ON DELETE SET NULL,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT traveler_wilaya_format CHECK (home_wilaya_code IS NULL OR home_wilaya_code ~ '^[0-9]{2}$')
);
CREATE INDEX ix_traveler_profiles_home_wilaya ON traveler_profiles (home_wilaya_code);

CREATE TABLE agency_profiles (
    id                      UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    owner_user_id           UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE RESTRICT,
    agency_name             VARCHAR(180) NOT NULL,
    contact_email           VARCHAR(254),
    contact_phone_e164      VARCHAR(20) NOT NULL,
    wilaya_code             CHAR(2),
    city                    VARCHAR(120),
    address_text            TEXT,
    description             TEXT,
    website_url             TEXT,
    logo_asset_id           UUID REFERENCES file_assets(id) ON DELETE SET NULL,
    verification_status     VARCHAR(16) NOT NULL DEFAULT 'unverified'
                            CHECK (verification_status IN ('unverified', 'verified')),
    verified_at             TIMESTAMPTZ,
    created_at              TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT agency_wilaya_format CHECK (wilaya_code IS NULL OR wilaya_code ~ '^[0-9]{2}$'),
    CONSTRAINT agency_verification_timestamp CHECK (
        (verification_status = 'unverified' AND verified_at IS NULL)
        OR (verification_status = 'verified' AND verified_at IS NOT NULL)
    )
);
CREATE INDEX ix_agency_profiles_verification ON agency_profiles (verification_status);
CREATE INDEX ix_agency_profiles_wilaya ON agency_profiles (wilaya_code);

-- -----------------------------------------------------------------------------
-- 2. AUTHENTICATION SESSIONS AND PASSWORD RECOVERY
-- -----------------------------------------------------------------------------

CREATE TABLE user_sessions (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    refresh_token_hash  TEXT NOT NULL UNIQUE,
    device_label        VARCHAR(160),
    platform            VARCHAR(16) CHECK (platform IN ('android', 'ios', 'web', 'other')),
    expires_at          TIMESTAMPTZ NOT NULL,
    last_used_at        TIMESTAMPTZ,
    revoked_at          TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_user_sessions_user_active ON user_sessions (user_id, expires_at DESC) WHERE revoked_at IS NULL;

CREATE TABLE password_reset_tokens (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    delivery_channel    VARCHAR(8) NOT NULL CHECK (delivery_channel IN ('email', 'sms')),
    token_hash          TEXT NOT NULL UNIQUE,
    expires_at          TIMESTAMPTZ NOT NULL,
    consumed_at         TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_password_reset_user_created ON password_reset_tokens (user_id, created_at DESC);

-- -----------------------------------------------------------------------------
-- 3. TRIPS AND TRIP MEDIA
-- -----------------------------------------------------------------------------

CREATE TABLE trips (
    id                              UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    agency_id                       UUID NOT NULL REFERENCES agency_profiles(id) ON DELETE RESTRICT,
    created_by_user_id              UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    title                           VARCHAR(180) NOT NULL,
    description                     TEXT NOT NULL,
    category_code                   VARCHAR(40) NOT NULL,
    departure_wilaya_code           CHAR(2) NOT NULL,
    departure_city                  VARCHAR(120) NOT NULL,
    departure_location              TEXT NOT NULL,
    destination_wilaya_code         CHAR(2) NOT NULL,
    destination_city                VARCHAR(120) NOT NULL,
    destination_location            TEXT NOT NULL,
    starts_at                       TIMESTAMPTZ NOT NULL,
    ends_at                         TIMESTAMPTZ NOT NULL,
    duration_days                   SMALLINT NOT NULL CHECK (duration_days > 0),
    price_per_person_dzd            NUMERIC(12,2) NOT NULL CHECK (price_per_person_dzd >= 0),
    capacity                        INTEGER NOT NULL CHECK (capacity > 0),
    allow_companions                BOOLEAN NOT NULL DEFAULT false,
    max_participants_per_reservation SMALLINT NOT NULL DEFAULT 1 CHECK (max_participants_per_reservation > 0),
    included_services               TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    excluded_services               TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    schedule_description            TEXT,
    requirements_description       TEXT,
    status                          VARCHAR(16) NOT NULL DEFAULT 'draft'
                                    CHECK (status IN ('draft', 'published', 'cancelled', 'completed', 'archived')),
    published_at                   TIMESTAMPTZ,
    cancelled_at                   TIMESTAMPTZ,
    created_at                      TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at                      TIMESTAMPTZ NOT NULL DEFAULT now(),
    row_version                     INTEGER NOT NULL DEFAULT 1 CHECK (row_version > 0),
    CONSTRAINT trip_dates_valid CHECK (ends_at > starts_at),
    CONSTRAINT trip_departure_wilaya_format CHECK (departure_wilaya_code ~ '^[0-9]{2}$'),
    CONSTRAINT trip_destination_wilaya_format CHECK (destination_wilaya_code ~ '^[0-9]{2}$'),
    CONSTRAINT trip_companion_limit CHECK (allow_companions OR max_participants_per_reservation = 1),
    CONSTRAINT trip_publish_timestamp CHECK (status <> 'published' OR published_at IS NOT NULL)
);
CREATE INDEX ix_trips_published_departure_date ON trips (departure_wilaya_code, starts_at)
    WHERE status = 'published';
CREATE INDEX ix_trips_published_category_date ON trips (category_code, starts_at)
    WHERE status = 'published';
CREATE INDEX ix_trips_published_price ON trips (price_per_person_dzd)
    WHERE status = 'published';
CREATE INDEX ix_trips_agency_status_date ON trips (agency_id, status, starts_at DESC);
CREATE INDEX ix_trips_destination ON trips (destination_wilaya_code, starts_at)
    WHERE status = 'published';

CREATE TABLE trip_media (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id             UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    file_asset_id       UUID NOT NULL REFERENCES file_assets(id) ON DELETE RESTRICT,
    is_cover            BOOLEAN NOT NULL DEFAULT false,
    sort_order          SMALLINT NOT NULL DEFAULT 0 CHECK (sort_order >= 0),
    alt_text            VARCHAR(240),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (trip_id, sort_order),
    UNIQUE (trip_id, file_asset_id)
);
CREATE UNIQUE INDEX uq_trip_single_cover ON trip_media (trip_id) WHERE is_cover = true;
CREATE INDEX ix_trip_media_order ON trip_media (trip_id, sort_order);

-- -----------------------------------------------------------------------------
-- 4. DYNAMIC RESERVATION FORMS (VERSIONED)
-- -----------------------------------------------------------------------------

CREATE TABLE trip_form_versions (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id             UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    version_number      INTEGER NOT NULL CHECK (version_number > 0),
    title               VARCHAR(180) NOT NULL,
    instructions        TEXT,
    version_status      VARCHAR(12) NOT NULL DEFAULT 'draft'
                        CHECK (version_status IN ('draft', 'published', 'disabled')),
    is_current          BOOLEAN NOT NULL DEFAULT false,
    created_by_user_id  UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    published_at        TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (trip_id, version_number),
    UNIQUE (id, trip_id),
    CONSTRAINT form_current_must_be_published CHECK (NOT is_current OR version_status = 'published'),
    CONSTRAINT form_published_timestamp CHECK (version_status <> 'published' OR published_at IS NOT NULL)
);
CREATE UNIQUE INDEX uq_trip_current_form ON trip_form_versions (trip_id) WHERE is_current = true;
CREATE INDEX ix_trip_form_versions_trip ON trip_form_versions (trip_id, version_number DESC);

CREATE TABLE trip_form_fields (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    form_version_id     UUID NOT NULL REFERENCES trip_form_versions(id) ON DELETE CASCADE,
    field_key           VARCHAR(80) NOT NULL,
    label               VARCHAR(180) NOT NULL,
    help_text           TEXT,
    placeholder         VARCHAR(180),
    field_type          VARCHAR(24) NOT NULL CHECK (field_type IN (
                            'text', 'textarea', 'number', 'phone', 'email', 'date',
                            'single_choice', 'multiple_choice', 'file'
                        )),
    answer_scope        VARCHAR(16) NOT NULL DEFAULT 'participant'
                        CHECK (answer_scope IN ('booking', 'participant')),
    is_required         BOOLEAN NOT NULL DEFAULT false,
    options_json        JSONB NOT NULL DEFAULT '[]'::JSONB,
    validation_json     JSONB NOT NULL DEFAULT '{}'::JSONB,
    sort_order          SMALLINT NOT NULL DEFAULT 0 CHECK (sort_order >= 0),
    is_active           BOOLEAN NOT NULL DEFAULT true,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (form_version_id, field_key),
    UNIQUE (id, form_version_id)
);
CREATE INDEX ix_trip_form_fields_order ON trip_form_fields (form_version_id, is_active, sort_order);

-- -----------------------------------------------------------------------------
-- 5. RESERVATIONS, PARTICIPANTS, ANSWERS, AND STATUS HISTORY
-- -----------------------------------------------------------------------------

CREATE TABLE reservations (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reference_code      VARCHAR(32) NOT NULL UNIQUE,
    trip_id             UUID NOT NULL REFERENCES trips(id) ON DELETE RESTRICT,
    booker_user_id      UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    form_version_id     UUID NOT NULL,
    idempotency_key     UUID,
    seat_count          SMALLINT NOT NULL CHECK (seat_count > 0),
    status              VARCHAR(28) NOT NULL DEFAULT 'pending_review'
                        CHECK (status IN (
                            'pending_review', 'confirmed', 'rejected', 'waitlisted',
                            'cancellation_requested', 'cancelled_by_traveler', 'cancelled_by_agency'
                        )),
    submitted_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
    reviewed_at         TIMESTAMPTZ,
    reviewed_by_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
    rejection_reason    TEXT,
    waitlisted_at       TIMESTAMPTZ,
    cancelled_at        TIMESTAMPTZ,
    cancellation_reason TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (id, form_version_id),
    FOREIGN KEY (form_version_id, trip_id) REFERENCES trip_form_versions(id, trip_id) ON DELETE RESTRICT,
    CONSTRAINT reservation_waitlist_timestamp CHECK (status <> 'waitlisted' OR waitlisted_at IS NOT NULL),
    CONSTRAINT reservation_cancel_timestamp CHECK (
        status NOT IN ('cancelled_by_traveler', 'cancelled_by_agency') OR cancelled_at IS NOT NULL
    )
);
CREATE UNIQUE INDEX uq_reservation_idempotency ON reservations (booker_user_id, idempotency_key)
    WHERE idempotency_key IS NOT NULL;
CREATE INDEX ix_reservations_trip_status ON reservations (trip_id, status, submitted_at);
CREATE INDEX ix_reservations_booker_created ON reservations (booker_user_id, created_at DESC);
CREATE INDEX ix_reservations_waitlist_fifo ON reservations (trip_id, waitlisted_at, id)
    WHERE status = 'waitlisted';

CREATE TABLE reservation_participants (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reservation_id      UUID NOT NULL REFERENCES reservations(id) ON DELETE CASCADE,
    participant_order   SMALLINT NOT NULL CHECK (participant_order > 0),
    is_primary          BOOLEAN NOT NULL DEFAULT false,
    linked_user_id      UUID REFERENCES users(id) ON DELETE SET NULL,
    full_name           VARCHAR(160) NOT NULL,
    phone_e164          VARCHAR(20),
    email               VARCHAR(254),
    date_of_birth       DATE,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (reservation_id, participant_order),
    UNIQUE (id, reservation_id)
);
CREATE UNIQUE INDEX uq_reservation_primary_participant ON reservation_participants (reservation_id)
    WHERE is_primary = true;
CREATE INDEX ix_reservation_participants_reservation ON reservation_participants (reservation_id, participant_order);

CREATE TABLE reservation_answers (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reservation_id      UUID NOT NULL,
    form_version_id     UUID NOT NULL,
    form_field_id       UUID NOT NULL,
    participant_id      UUID,
    answer_value        JSONB,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    FOREIGN KEY (reservation_id, form_version_id)
        REFERENCES reservations(id, form_version_id) ON DELETE CASCADE,
    FOREIGN KEY (form_field_id, form_version_id)
        REFERENCES trip_form_fields(id, form_version_id) ON DELETE RESTRICT,
    FOREIGN KEY (participant_id, reservation_id)
        REFERENCES reservation_participants(id, reservation_id) ON DELETE CASCADE
);
CREATE UNIQUE INDEX uq_booking_scoped_answer ON reservation_answers (reservation_id, form_field_id)
    WHERE participant_id IS NULL;
CREATE UNIQUE INDEX uq_participant_scoped_answer ON reservation_answers (reservation_id, form_field_id, participant_id)
    WHERE participant_id IS NOT NULL;
CREATE INDEX ix_reservation_answers_reservation ON reservation_answers (reservation_id);

CREATE TABLE reservation_answer_files (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    answer_id           UUID NOT NULL REFERENCES reservation_answers(id) ON DELETE CASCADE,
    file_asset_id       UUID NOT NULL REFERENCES file_assets(id) ON DELETE RESTRICT,
    sort_order          SMALLINT NOT NULL DEFAULT 0 CHECK (sort_order >= 0),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    UNIQUE (answer_id, file_asset_id)
);
CREATE INDEX ix_reservation_answer_files_answer ON reservation_answer_files (answer_id, sort_order);

CREATE TABLE reservation_status_history (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    reservation_id      UUID NOT NULL REFERENCES reservations(id) ON DELETE CASCADE,
    from_status         VARCHAR(28),
    to_status           VARCHAR(28) NOT NULL,
    changed_by_user_id  UUID REFERENCES users(id) ON DELETE SET NULL,
    reason              TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_reservation_history_reservation ON reservation_status_history (reservation_id, created_at);

-- -----------------------------------------------------------------------------
-- 6. TRIP ANNOUNCEMENTS AND NOTIFICATIONS
-- -----------------------------------------------------------------------------

CREATE TABLE trip_announcements (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    trip_id             UUID NOT NULL REFERENCES trips(id) ON DELETE CASCADE,
    agency_id           UUID NOT NULL REFERENCES agency_profiles(id) ON DELETE RESTRICT,
    author_user_id      UUID NOT NULL REFERENCES users(id) ON DELETE RESTRICT,
    title               VARCHAR(180) NOT NULL,
    body                TEXT NOT NULL,
    is_urgent           BOOLEAN NOT NULL DEFAULT false,
    announcement_status VARCHAR(12) NOT NULL DEFAULT 'draft'
                        CHECK (announcement_status IN ('draft', 'published')),
    published_at        TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT announcement_publish_timestamp CHECK (
        announcement_status <> 'published' OR published_at IS NOT NULL
    )
);
CREATE INDEX ix_announcements_trip_published ON trip_announcements (trip_id, published_at DESC)
    WHERE announcement_status = 'published';

CREATE TABLE notifications (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    recipient_user_id   UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    notification_type   VARCHAR(40) NOT NULL,
    title               VARCHAR(180) NOT NULL,
    body                TEXT NOT NULL,
    data_json           JSONB NOT NULL DEFAULT '{}'::JSONB,
    related_trip_id     UUID REFERENCES trips(id) ON DELETE SET NULL,
    related_reservation_id UUID REFERENCES reservations(id) ON DELETE SET NULL,
    related_announcement_id UUID REFERENCES trip_announcements(id) ON DELETE SET NULL,
    read_at             TIMESTAMPTZ,
    push_status         VARCHAR(12) NOT NULL DEFAULT 'queued'
                        CHECK (push_status IN ('queued', 'sent', 'failed', 'skipped')),
    push_attempts       SMALLINT NOT NULL DEFAULT 0 CHECK (push_attempts >= 0),
    last_push_error     TEXT,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_notifications_recipient_unread ON notifications (recipient_user_id, created_at DESC)
    WHERE read_at IS NULL;
CREATE INDEX ix_notifications_recipient_history ON notifications (recipient_user_id, created_at DESC);
CREATE INDEX ix_notifications_push_queue ON notifications (created_at)
    WHERE push_status = 'queued';

CREATE TABLE push_devices (
    id                  UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    user_id             UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    fcm_token           TEXT NOT NULL UNIQUE,
    platform            VARCHAR(8) NOT NULL CHECK (platform IN ('android', 'ios')),
    device_label        VARCHAR(160),
    last_seen_at        TIMESTAMPTZ NOT NULL DEFAULT now(),
    revoked_at          TIMESTAMPTZ,
    created_at          TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at          TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX ix_push_devices_user_active ON push_devices (user_id, last_seen_at DESC)
    WHERE revoked_at IS NULL;

-- -----------------------------------------------------------------------------
-- MVP INVARIANTS THAT MUST BE ENFORCED IN FASTAPI TRANSACTIONS
-- -----------------------------------------------------------------------------
-- 1. A user may have one matching profile type only:
--    traveler_profiles for account_type='traveler'; agency_profiles for 'agency_owner'.
-- 2. A reservation's trip_id must match the trip_id of its form_version_id.
-- 3. A reservation form version must be published and current when submitted.
-- 4. At least one reservation_participants row must exist, with exactly one primary participant.
-- 5. seat_count must equal the number of reservation_participants rows.
-- 6. Companion count must respect trips.allow_companions and max_participants_per_reservation.
-- 7. Booking-scoped fields must have participant_id NULL; participant-scoped fields must reference a participant.
-- 8. Only file fields can receive reservation_answer_files; MIME type/size/purpose are validated server-side.
-- 9. Capacity: in an atomic transaction, lock the trip row (SELECT ... FOR UPDATE),
--    calculate seats already confirmed, then confirm or waitlist. Pending requests do not hold seats.
-- 10. Waitlist order is FIFO by waitlisted_at, then reservation id. No automatic timed offer in MVP.
-- 11. Announcements are readable only by users with a confirmed reservation for that trip.
-- 12. Agency ownership, trip ownership, form ownership, and all authorization checks are verified by FastAPI.
-- 13. Every reservation state transition inserts reservation_status_history in the same transaction.
-- 14. Notifications are inserted in the same transaction as the business event; FCM delivery is asynchronous/retried.
-- 15. No payment, refund, QR ticket, attendance, subscription, marketplace, seller, promotion,
--     itinerary-generator, cost-calculator, analytics, OCR or document-verification tables exist in MVP.'''


def upgrade() -> None:
    op.execute(_SCHEMA_SQL)


def downgrade() -> None:
    for table in (
        "push_devices", "notifications", "trip_announcements", "reservation_status_history",
        "reservation_answer_files", "reservation_answers", "reservation_participants", "reservations",
        "trip_form_fields", "trip_form_versions", "trip_media", "trips", "password_reset_tokens",
        "user_sessions", "agency_profiles", "traveler_profiles", "file_assets", "users",
    ):
        op.drop_table(table)
    op.execute("DROP EXTENSION IF EXISTS pgcrypto")
