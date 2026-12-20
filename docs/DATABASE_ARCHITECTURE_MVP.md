# Safra MVP Database Architecture

## 1. Scope

This is the first-stage schema for the agreed MVP only. It uses 18 PostgreSQL tables and deliberately excludes all post-MVP domains. The SQL reference is `database/schema_mvp.sql`.

Neon PostgreSQL is accessed through FastAPI only. Do not connect Flutter directly to Neon or expose database credentials in the mobile binary.

## 2. Entity groups and tables

### A. Identity and profiles

| Table | Purpose | Key relationships |
|---|---|---|
| `users` | Authentication identity, account type and account status | Parent of sessions and one profile type |
| `traveler_profiles` | Traveler display name, birth date and home location. Phone and email belong to the linked user | One-to-one with `users` |
| `agency_profiles` | Agency contact/profile and reserved verification-status field (verification workflow is post-MVP) | One-to-one with agency-owner `users` |
| `user_sessions` | Hashed refresh-token sessions and revocation | Many per user |
| `password_reset_tokens` | Hashed single-use password reset tokens | Many per user |

MVP roles are `traveler` and `agency_owner`. Seller, moderator and admin product roles are not required in the MVP. Platform operations may manually update agency verification through a controlled internal process; do not expose a fake admin app or public verification workflow before it exists.

### B. Files

| Table | Purpose | Key relationships |
|---|---|---|
| `file_assets` | Metadata for images and reservation attachments; `object_key` stores the Cloudinary public ID | Referenced by profile, trip media and form-answer files |

Binary files are not stored in PostgreSQL. Store them in Cloudinary; only metadata and object keys are relational. Reuse `file_assets.object_key` as the Cloudinary public ID. Public trip images and private registration uploads must have different access policies.

### C. Trips and forms

| Table | Purpose | Key relationships |
|---|---|---|
| `trips` | One departure, one destination, trip dates, duration, DZD price, capacity, publication state | Belongs to one agency |
| `trip_media` | Cover and optional additional trip images | Many per trip; at most one cover |
| `trip_form_versions` | Immutable versions of an agency's registration form | Many per trip; one current version |
| `trip_form_fields` | Typed fields, validation/options and file-upload constraints for one form version | Many per form version |

File form fields also persist `allowed_mime_types` and optional `max_file_count` (1–5).

A trip can span multiple dates/days, but MVP has exactly one departure location and one destination. It does not model multiple stops or an optimized itinerary. `schedule_description` is a human-authored text field for trip details.

### D. Reservations

| Table | Purpose | Key relationships |
|---|---|---|
| `reservations` | One booking request made by one Safra booker for one or more participants | Belongs to trip, booker and exact form version |
| `reservation_participants` | People included in a reservation; companions may not have Safra accounts | Many per reservation |
| `reservation_answers` | Text/number/date/choice answers, linked to form field and optionally participant | Belongs to reservation, form field/version and optionally participant |
| `reservation_answer_files` | Uploaded files attached to file-type answers | Links answer to file metadata |
| `reservation_status_history` | Append-only reservation transition history | Many per reservation |

The primary booker and companions are represented in `reservation_participants`. `seat_count` is a denormalized count for query efficiency and must equal the number of participant rows. FastAPI validates this in the same transaction as creation.

### E. Announcements and push

| Table | Purpose | Key relationships |
|---|---|---|
| `trip_announcements` | Agency-authored one-way trip updates | Belongs to trip and agency |
| `notifications` | In-app notification inbox plus FCM delivery state | Belongs to recipient; optionally references trip/reservation/announcement |
| `push_devices` | FCM tokens for a user's Android/iOS devices | Many per user |

PostgreSQL `notifications` rows are authoritative and must be persisted even if push delivery fails. An asynchronous worker will retry FCM delivery, clean invalid tokens, and never roll back in-app rows on push failure. The current backend implements the authoritative inbox and device-token registration/revocation; FCM credentials and worker delivery remain deferred until push configuration is explicitly reintroduced. Announcement read authorization checks for a confirmed reservation for the associated trip; use the existing notification fields only, with no schema columns added for worker state.

### F. Post-MVP email verification

Revision `20261217_0007` adds two standalone tables beyond the MVP SQL snapshot.

| Table | Purpose | Relationships and constraints |
|---|---|---|
| `email_otp_challenges` | Stores the normalized recipient, purpose, optional trusted context, HMAC digest, expiry, resend time, attempts, delivery state, consumption, and supersession. | A partial unique index permits one current row per verification scope. The lineage index locates prior codes for the same verification window. The expiry index supports retention. |
| `email_otp_rate_buckets` | Stores request and failed-verification counts with UTC window boundaries. | The scope key and window end form the primary key. A window-end index supports retention. |

Both tables are independent of user and profile records. A trusted registration or account ID, when present, binds the challenge to that context without creating a dependency on an account schema change. See the [SAFRA-2 Phase 2 report](SAFRA-2-phase-2-otp-service-report.md) for the lifecycle and maintenance strategy.

Revision `20261218_0008` adds `pending_registrations` and an expiry index. It stores the normalized email, account type, validated role data, password hash, continuation digest, locale, and lifecycle timestamps. The matching OTP challenge binds the server-generated registration ID and email. Completion creates the user, role profile, and session and sets the original `users.email_verified_at` column in the same transaction that consumes the challenge. Completion and cancellation clear the pending role data and password hash. [SAFRA-2 Phase 3A report](SAFRA-2-phase-3A-registration-report.md)

## 3. Relationship overview

```mermaid
erDiagram
    USERS ||--o| TRAVELER_PROFILES : has
    USERS ||--o| AGENCY_PROFILES : owns
    USERS ||--o{ USER_SESSIONS : opens
    USERS ||--o{ PASSWORD_RESET_TOKENS : requests
    USERS ||--o{ FILE_ASSETS : uploads
    AGENCY_PROFILES ||--o{ TRIPS : publishes
    TRIPS ||--o{ TRIP_MEDIA : contains
    FILE_ASSETS ||--o{ TRIP_MEDIA : referenced
    TRIPS ||--o{ TRIP_FORM_VERSIONS : defines
    TRIP_FORM_VERSIONS ||--o{ TRIP_FORM_FIELDS : contains
    TRIPS ||--o{ RESERVATIONS : receives
    USERS ||--o{ RESERVATIONS : books
    TRIP_FORM_VERSIONS ||--o{ RESERVATIONS : snapshots
    RESERVATIONS ||--|{ RESERVATION_PARTICIPANTS : includes
    RESERVATIONS ||--o{ RESERVATION_ANSWERS : stores
    TRIP_FORM_FIELDS ||--o{ RESERVATION_ANSWERS : answered_by
    RESERVATION_ANSWERS ||--o{ RESERVATION_ANSWER_FILES : attaches
    FILE_ASSETS ||--o{ RESERVATION_ANSWER_FILES : stored_as
    RESERVATIONS ||--o{ RESERVATION_STATUS_HISTORY : records
    TRIPS ||--o{ TRIP_ANNOUNCEMENTS : broadcasts
    USERS ||--o{ NOTIFICATIONS : receives
    USERS ||--o{ PUSH_DEVICES : registers
```

## 4. Reservation statuses

MVP database values:

- `pending_review`: submitted and waiting for agency decision.
- `confirmed`: agency accepted the request.
- `rejected`: agency rejected the request.
- `waitlisted`: agency placed it in the queue.
- `cancellation_requested`: confirmed traveler requested cancellation; seat remains occupied while agency reviews it.
- `cancelled_by_traveler`: final status after agency approves a confirmed cancellation, or immediate cancellation from pending/waitlisted.
- `cancelled_by_agency`: agency cancelled it.

No payment-related statuses exist in MVP. Do not use `awaiting_payment`, `paid`, `refunded`, or similar values.

Every transition inserts a `reservation_status_history` row in the same transaction. Pending and waitlisted travelers cancel directly. A confirmed traveler enters `cancellation_requested`; the agency must approve it, with no rejection transition. Approval releases the seat, and waitlisted travelers are notified individually without automatic confirmation.

The partial unique index `uq_reservations_active_trip_booker` permits one active reservation per trip and booker. It covers `pending_review`, `confirmed`, `waitlisted` and `cancellation_requested`. The three terminal statuses fall outside the index, so a traveler can rebook with a fresh key when the usual booking checks pass. Participant rows stay scoped to their reservation. [Read-only duplicate audit](../database/audit_active_reservation_duplicates.sql)

## 5. Capacity and waiting-list rules

Confirmed MVP rule:

1. A `pending_review` request does not reserve seats.
2. Confirmed groups occupy their full seat count until an approved cancellation. Both `confirmed` and `cancellation_requested` count against capacity.
3. When an agency approves, FastAPI opens a transaction and locks the trip row using `SELECT ... FOR UPDATE`.
4. It calculates occupied seats and checks capacity and companion limits. The agency may confirm, reject, or waitlist each pending request, individually or in bulk; when full, a request cannot be confirmed.
5. Waitlist order is FIFO by `waitlisted_at`, then reservation UUID.
6. A waitlist seat-offer countdown/automatic assignment is not implemented in MVP. When a confirmed cancellation releases seats, the agency may notify waitlisted travelers individually and manually select and confirm a replacement.

This prevents two agency approvals from overselling the last seats. Never calculate capacity in Flutter and trust the client result.

## 6. Dynamic form versioning

- A trip has one current published form version.
- Editing a published form creates a new draft version; do not mutate the old published version after reservations have referenced it.
- A submitted reservation stores `form_version_id`.
- Each answer references a field from that exact version.
- `answer_scope='booking'` means `participant_id` is null.
- `answer_scope='participant'` means the answer is associated with a participant.
- File answers link to `file_assets` through `reservation_answer_files`.
- Validate form-field scope, field type, allowed options, required fields, and participant ownership in FastAPI.

## 7. Why some things are not tables

### Wilayas and categories

They are controlled, slowly changing reference catalogs. Keep versioned JSON files in Flutter assets and a matching validation catalog in the backend. Do not create Neon lookup tables for them in the MVP. Codes are stored in trip/profile columns. Wilaya codes are two-character strings. Initial trip categories are `sahara`, `hiking`, `camping`, `cultural`, `beach`, `family`, `school`, and `others`; localized labels belong in mobile strings/catalog data.

### User preferences

Language, theme, onboarding-completed flag, and last-used filters are device preferences stored locally (SharedPreferences). Do not create a cloud `user_preferences` table in MVP. If a future requirement says a preference must follow a user across devices, revisit this decision.

### Account type

`users.account_type` is server-side authorization data, not a user preference. It must be stored in PostgreSQL and checked by FastAPI on every protected endpoint. A locally cached copy may drive UI rendering but never authorization.

### Payments and future product modules

No payment, refund, subscription, marketplace, seller, QR ticket, check-in, album, itinerary, pricing calculator, promotion, analytics, or document-verification tables belong in the MVP schema.

## 8. What FastAPI must enforce

The database contains normal foreign keys, uniqueness and check constraints. Cross-table business rules still belong in service-layer transactions:

- Account type matches the profile being created.
- Agency owner owns the agency and the trip.
- Trip and form version belong to the same agency/trip.
- Reservation uses the trip's current published form version.
- Participant rows count equals `seat_count`; exactly one primary participant exists.
- Companion count follows trip settings.
- Reservation answers use field IDs belonging to the referenced form version.
- Participant-scoped answers refer to a participant in the same reservation.
- Only confirmed participants can read trip announcements.
- File uploads have expected `purpose`, MIME type, size, and owner.
- Status transitions follow the allowed transition map.
- Notifications are created for new request, cancellation, agency decision, and announcement events.

## 9. Migration strategy

1. Review `database/schema_mvp.sql` with the backend developer.
2. Convert the reviewed DDL into Alembic migrations; do not make production schema changes by pasting SQL into Neon Console.
3. Validate with the configured test database, then use the direct Neon migration URL for schema changes. Use the pooled application URL for normal API database traffic.
4. Add integration tests for foreign keys, form version immutability, one primary participant, idempotent submission, capacity concurrency, cancellation transitions, and announcement access.
5. Deploy the same reviewed migrations to the intended Neon environment.

The initial MVP migration has been applied to Neon and the 18 expected tables were verified. Repeat the same test-first and revision-tracking process for future schema changes.
