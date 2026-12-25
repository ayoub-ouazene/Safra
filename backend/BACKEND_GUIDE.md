# Safra FastAPI Backend Guide — MVP

## 1. Backend responsibilities

FastAPI is the only client-facing interface to Neon PostgreSQL. It owns:

- Authentication and sessions.
- Account-type and resource ownership authorization.
- Agency profiles and manual verification status.
- Trip CRUD, publication validation and public discovery.
- Dynamic registration-form versioning.
- Reservation submission, companion rules, agency decisions and capacity transaction.
- Reservation history and notifications.
- One-way trip announcements and access control.
- File upload authorization and metadata.
- FCM device registration and asynchronous push dispatch.

Flutter must not access Neon directly or implement authoritative business rules.

## 2. Recommended backend folder structure

```text
backend/
├── pyproject.toml
├── alembic.ini
├── .env.example
├── app/
│   ├── main.py
│   ├── api/
│   │   ├── router.py
│   │   └── v1/
│   │       ├── auth.py
│   │       ├── me.py
│   │       ├── trips.py
│   │       ├── reservations.py
│   │       ├── announcements.py
│   │       ├── notifications.py
│   │       ├── files.py
│   │       └── agency/
│   │           ├── profile.py
│   │           ├── trips.py
│   │           ├── forms.py
│   │           ├── reservations.py
│   │           └── announcements.py
│   ├── core/
│   │   ├── config.py
│   │   ├── security.py
│   │   ├── dependencies.py
│   │   ├── errors.py
│   │   ├── logging.py
│   │   └── wilaya_catalog.py
│   ├── db/
│   │   ├── base.py
│   │   ├── session.py
│   │   ├── models/
│   │   └── repositories/
│   ├── modules/
│   │   ├── auth/
│   │   ├── profiles/
│   │   ├── agencies/
│   │   ├── trips/
│   │   ├── forms/
│   │   ├── reservations/
│   │   ├── announcements/
│   │   ├── notifications/
│   │   └── files/
└── reference_data/
    ├── wilayas.json
    ├── trip_categories.json
    └── catalog_version.json

The current repository stores the approved wilaya catalog at `backend/reference_data/wilayas.json` until `backend/app/` is created; keep it byte-for-byte aligned with `mobile/assets/data/wilayas.json`.
├── alembic/
│   ├── env.py
│   └── versions/
└── tests/
    ├── unit/
    ├── integration/
    └── fixtures/
```

Keep API routers thin. Services contain business rules and transaction boundaries. Repositories own persistence queries. Do not build a giant `utils.py` or one router containing all domains.

## 3. Suggested Python stack

Verify compatible current versions at implementation time:

- FastAPI
- Pydantic 2.x / pydantic-settings
- SQLAlchemy 2.x
- Alembic
- PostgreSQL driver (`psycopg` 3 or an approved async driver)
- pytest and HTTPX/TestClient for testing
- Argon2 password hashing implementation
- `python-jose`/PyJWT or another reviewed JWT library
- Firebase Admin SDK for server-side FCM

Choose synchronous or asynchronous SQLAlchemy intentionally. Do not mix sync/async session patterns in the same codebase. Use a session dependency with clear transaction ownership.

## 4. Database setup

- Use environment variables for `DATABASE_URL` and separate test database URL.
- Use a pooled Neon connection URL for runtime when appropriate.
- Use a migration-compatible/direct connection configuration for Alembic if Neon pooling mode requires it.
- `pool_pre_ping` or equivalent can help detect stale pooled connections.
- Keep connection pool settings conservative for a small deployment.
- Use Alembic migrations only; no production `create_all()` at application startup.
- Run migrations in CI against disposable PostgreSQL and staging Neon.

## 5. Service modules and important rules

### Auth service

- Normalize email to lowercase and phone to E.164.
- Prevent duplicate identifiers.
- Hash passwords; never store raw passwords.
- Issue access token and rotating refresh token.
- Persist only refresh-token hash/session metadata.
- Load role/status from DB for protected requests.

### Agency service

- Create new agency profile with `verification_status='unverified'`.
- No agency-document scanning/upload workflow in MVP.
- Verified status can be updated by controlled internal process; no public verification UI or API unless approved.
- Unverified agencies may still publish trips.

### Trip service

- Only owning agency owner can edit/publish/cancel trip.
- Draft can be edited; published trip edits that affect reservations must follow a documented update rule.
- Before publication validate all required fields, date order, price/capacity, one current published form version and cover image.
- Public list endpoint returns published trips only.
- Compute confirmed seats/availability from reservation data or use a carefully maintained transactional summary; do not trust client-sent counts.

### Form service

- Validate allowed field types and options.
- Publishing creates/activates one immutable version.
- Editing current published version clones it to a new draft version.
- Reservation retains the version it used.

### Reservation service

- Require authenticated traveler.
- Validate published trip, form version, companion permission, participant cap, fields and files.
- Support idempotency key.
- Create request/participants/answers/files/history/agency notification atomically.
- Agency decision checks ownership and state transition.
- Capacity: begin transaction; lock `trips` row; calculate confirmed seats; confirm or waitlist; persist state history and traveler notification in the same transaction.
- On traveler withdrawal/cancellation, persist history and notify owning agency.
- Do not create payment, refund or payment-status logic in MVP.

### Announcement service

- Only trip-owning agency owner can publish.
- Recipient set is confirmed travelers for that trip, according to current policy.
- Persist announcement and notification rows atomically; FCM delivery is asynchronous.
- Traveler read endpoint checks confirmed reservation on every request.

### File service

- Cloudinary is the approved provider; hide it behind an adapter/interface.
- FastAPI creates signed upload authorization; the Cloudinary secret is backend-only.
- Reuse `file_assets.object_key` as the Cloudinary public ID; no new schema field is needed.
- Trip images are public; reservation attachments are private and require authorization-checked signed delivery.
- Backend verifies file metadata when upload completes. Access must verify traveler/agency authorization.

## 6. Error handling

Return stable machine-readable error codes:

- `AUTH_REQUIRED`, `ACCOUNT_SUSPENDED`, `FORBIDDEN`
- `TRIP_NOT_FOUND`, `TRIP_NOT_PUBLISHED`, `TRIP_CLOSED`
- `FORM_VERSION_INVALID`, `FORM_FIELD_INVALID`, `FORM_VALIDATION_FAILED`
- `COMPANIONS_NOT_ALLOWED`, `PARTICIPANT_LIMIT_EXCEEDED`
- `CAPACITY_EXCEEDED`, `RESERVATION_STATE_CONFLICT`
- `FILE_TYPE_NOT_ALLOWED`, `FILE_TOO_LARGE`, `FILE_ACCESS_DENIED`
- `RATE_LIMITED`, `INTERNAL_ERROR`

Do not expose SQL errors, stack traces, secrets or internal paths to the client. Include request ID for logs/support.

## 7. Logging and observability

- Structured logs with request ID, route, latency, account ID (not secrets), and outcome.
- Avoid logging full form answers, identity information, phone numbers, attachments, tokens or passwords.
- Track API errors and slow database transactions.
- Record security-relevant events without dumping sensitive payloads.

## 8. Testing priorities

Prioritize integration tests for reservation idempotency, capacity race conditions, role/ownership access, form version consistency, file authorization, and announcement access.

## 9. Traveler reports

Migration `20261225_0024` adds `agency_reports` and `agency_report_reviews`; existing records are retained unchanged.

- `POST /api/v1/agencies/{agency_id}/reports`: active traveler only, for an available agency. Accepts a category (`safety`, `misleading_listing`, `payment`, `conduct`, `other`), a trimmed description of 20–4000 characters, and a UUID `idempotency_key`. Retries with the same user/key/payload return the saved receipt; changed payloads receive `409 REPORT_KEY_REUSED`. A per-traveler lock protects retries and a rolling 24-hour limit of ten new reports (`429 REPORT_LIMIT_REACHED`).
- `GET /api/v1/admin/agency-reports`: private admin inbox, with `status`, `q`, `limit` and `offset`; returns counts and pagination. Search covers agency name, reporter name and email.
- `GET /api/v1/admin/agency-reports/{id}`: private report details and review history.
- `PATCH /api/v1/admin/agency-reports/{id}`: private review; accepts `status` (`open`, `reviewing`, `resolved`, `dismissed`), `note`, `expected_version` and `reviewer`. The dashboard supplies the reviewer from its authenticated server session. Stale versions receive `409 REPORT_CHANGED`.

Reports are not exposed in public profiles or agency APIs. Review notes are internal. Reports remain available for audit after an account or agency is administratively removed. Do not log report descriptions or internal notes. Submitting or reviewing a report does not automatically suspend an account or notify an agency.

## 10. Contextual reminders

Migration `20261225_0025` adds reminder campaign controls, preferences, delivery/interaction history and control audit records. See [rules, safeguards and immediate previews](../docs/REMINDERS.md).

- Public `GET /api/v1/reminders/catalog?locale=en|fr|ar` returns reviewed copy and guest thresholds, without account data or audit details.
- Authenticated `GET/PATCH /api/v1/me/reminders/preferences`, `POST /api/v1/me/reminders/claim`, `POST /api/v1/me/reminders/{id}/events`, and `POST /api/v1/me/reminders/features` operate only on the current user. Claim accepts `locale` and `preview_only`; leases and global cadence use a per-user database lock.
- Private admin `/api/v1/admin/reminders` exposes rules, versioned updates, `/history`, `/audit`, `/preview` and `/end-preview`. The dashboard derives administrator attribution from its own authenticated server session. Preview creation validates the target account's role and expires test messages without changing actual business permissions or real cadence.
- Migration `20261225_0026` enables untouched check-in, agency memories and first-ticket push defaults while preserving edited campaigns. The existing cron queues those reminders plus opted-in trip discovery through the transactional FCM outbox. Delivery-time guards suppress stale or revoked contexts. No new cron URL or credentials are needed. Tests/previews never send pushes. Reminder scheduling failures are isolated from normal push dispatch. The current daily Hobby schedule requires more frequent external authenticated triggering for reliable short-window delivery.
