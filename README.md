# Safra

Safra is a cross-platform travel marketplace MVP for domestic trips in Algeria. It connects travelers with trip agencies for trip discovery, dynamic registration forms, reservation requests, agency review, waiting lists, announcements, and in-app notifications.

The initial release supports Android and iOS through Flutter, with a FastAPI backend and PostgreSQL on Neon. Flutter never connects directly to Neon.

## MVP capabilities

- Traveler and agency-owner accounts
- Traveler and agency profiles
- Published trip discovery, search, details, and filters
- One departure Wilaya and one destination per trip
- Multi-day trips and a 58-Wilaya reference catalog
- Versioned dynamic registration forms
- Optional companion registration when enabled by the agency
- Pending, confirmed, rejected, waitlisted, and cancellation-request reservation states
- Transactional capacity checks and agency reservation decisions
- FIFO waiting lists with manual agency confirmation
- One-way trip announcements for confirmed participants
- In-app notifications and FCM device registration
- Public trip images and authorized private reservation file uploads through Cloudinary
- Read-only local caching for supported mobile scenarios

## Explicitly out of scope

The MVP does not include payments or refunds, marketplace or sellers, subscriptions, QR tickets or check-in, memories, AI itinerary generation, pricing calculators, advanced analytics, promotions, OAuth, automated agency-document verification, OCR, local guides, international travel, or participant-to-participant chat.

Agency accounts start with `unverified` status but may publish trips. Agency verification is a future manual process.

## Technology stack

| Layer | Technology |
|---|---|
| Mobile | Flutter, Dart, Riverpod, GoRouter, Dio |
| Local mobile storage | SharedPreferences, secure storage, SQLite/Drift for planned caching |
| Backend | Python 3.13+, FastAPI, Pydantic, SQLAlchemy |
| Database | PostgreSQL on Neon |
| Migrations | Alembic |
| File storage | Cloudinary |
| Push notifications | Firebase Cloud Messaging |
| Testing | pytest, HTTPX, Flutter test |

## Repository structure

```text
Safra/
├── backend/
│   ├── app/
│   │   ├── api/                 # API route composition and v1 health routes
│   │   ├── core/                # Configuration, security, dependencies, errors
│   │   ├── db/                  # SQLAlchemy models and database sessions
│   │   └── modules/             # Auth, profiles, trips, forms, reservations,
│   │                             # announcements, notifications, and files
│   ├── alembic/                 # Database migrations
│   ├── reference_data/          # Versioned Wilaya and trip-category catalogs
│   ├── tests/unit/              # FastAPI and service unit tests
│   ├── tests/integration/       # PostgreSQL and Cloudinary integration tests
│   ├── .env.example
│   └── pyproject.toml
├── mobile/
│   ├── lib/
│   │   ├── app/                 # App bootstrap and router
│   │   ├── core/                # Theme, network, storage, and shared widgets
│   │   ├── data/                # API models and repositories
│   │   ├── features/            # Traveler, trip, reservation, and profile UI
│   │   └── providers/           # Riverpod providers
│   ├── assets/
│   │   ├── branding/
│   │   ├── data/                # Local reference catalogs
│   │   ├── fonts/
│   │   ├── icons/
│   │   └── images/
│   ├── test/
│   └── pubspec.yaml
├── database/
│   ├── schema_mvp.sql           # 18-table MVP SQL reference
│   └── SCHEMA_REVIEW.md
└── docs/
    ├── SAFRA_MASTER_CONTEXT.md
    ├── API_CONTRACT.md
    ├── DATABASE_ARCHITECTURE_MVP.md
    ├── ARCHITECTURE.md
    └── decision and implementation references
```

## Architecture

```text
Flutter mobile app
        |
        | HTTPS / JSON
        v
FastAPI backend
        |
        +--> Neon PostgreSQL
        +--> Cloudinary
        +--> Firebase Cloud Messaging
```

- FastAPI is the only component with database credentials.
- FastAPI owns authentication, account roles, ownership checks, validation, reservation capacity, status transitions, and file authorization.
- PostgreSQL stores durable application data and notification records.
- Cloudinary stores image and uploaded-file bytes; PostgreSQL stores metadata and public IDs.
- Trip images are public. Reservation attachments require backend authorization.
- PostgreSQL notification records are authoritative. FCM delivery is asynchronous and does not reverse database notification state.
- The backend database schema has 18 MVP tables. Production schema changes must use Alembic migrations.

## Prerequisites

### Backend

- Windows PowerShell or another supported shell
- Python 3.13 or compatible project interpreter
- PostgreSQL database, preferably an isolated Neon development branch
- Optional: Cloudinary credentials for file integration tests

### Mobile

- Flutter SDK compatible with Dart `^3.13.2`
- Android Studio or Xcode depending on target platform
- Chrome or a desktop target for local UI development

## Backend setup

From the repository root:

```powershell
cd backend
python -m venv .venv
.\\.venv\\Scripts\\Activate.ps1
python -m pip install --upgrade pip
python -m pip install -e ".[test]"
Copy-Item .env.example .env
```

Edit `backend/.env` and set at least:

- `DATABASE_URL`
- `MIGRATION_DATABASE_URL`
- `SECRET_KEY`

Use an application/pool-compatible PostgreSQL URL for `DATABASE_URL`. Use a migration-compatible direct URL for `MIGRATION_DATABASE_URL` when Neon pooling requires one. Never put database or Cloudinary secrets in the Flutter app or in source control.

For push delivery, set `FIREBASE_SERVICE_ACCOUNT_JSON` to the complete service account JSON in the backend runtime environment. The backend does not read a credential file from `backend/secrets/`. Set `CRON_SECRET` in Vercel Production for the protected daily retry job configured in `backend/vercel.json`. Push is opt-in from either profile page; reservation, trip, and announcement events create inbox records and per-device delivery jobs in one transaction. The backend makes an immediate best-effort send and retries pending jobs through the cron endpoint. Push titles and bodies remain backend-generated English text until dynamic content localization is implemented.

Start the API:

```powershell
uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

Open the local API documentation at:

- Swagger UI: `http://127.0.0.1:8000/docs`
- OpenAPI JSON: `http://127.0.0.1:8000/openapi.json`

Run migrations:

```powershell
alembic upgrade head
```

Create a migration after reviewing the model/schema changes:

```powershell
alembic revision -m "describe_schema_change"
```

Do not use `Base.metadata.create_all()` for production schema changes.

## Mobile setup

From the repository root:

```powershell
cd mobile
flutter pub get
flutter analyze
flutter test
flutter run
```

By default, `flutter run` connects to the deployed Safra API at `https://safra-woad.vercel.app/api/v1`. Debug, profile and release builds use the same default.

To use a backend running on your computer, start it on port 8000 and run one of the following from `mobile`:

```powershell
# Desktop or web
flutter run --dart-define=SAFRA_API_URL=http://127.0.0.1:8000/api/v1

# Android emulator
flutter run --dart-define=SAFRA_API_URL=http://10.0.2.2:8000/api/v1

# USB-connected Android phone with USB debugging enabled
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=SAFRA_API_URL=http://127.0.0.1:8000/api/v1
```

`SAFRA_API_BASE_URL` is also supported. If both defines are supplied, `SAFRA_API_URL` takes precedence for all clients, including token refresh. Stop and rerun Flutter to change the compiled URL.

## Testing

Run the backend unit and integration suites:

```powershell
cd backend
pytest
```

Run selected tests while developing:

```powershell
pytest tests/unit/test_reservations_api.py
pytest tests/integration/test_mvp_workflow_postgres.py
```

Run mobile tests:

```powershell
cd mobile
flutter test
flutter analyze
```

Integration tests may require environment-specific Neon or Cloudinary configuration. Unit tests do not represent live database or third-party delivery results unless they are explicitly run.

## Database and data rules

- The authoritative MVP schema reference is [`database/schema_mvp.sql`](database/schema_mvp.sql).
- The database is managed through Alembic migrations in [`backend/alembic/`](backend/alembic/).
- The MVP catalog does not contain `wilayas` or `trip_categories` tables. Both clients use matching versioned JSON catalogs.
- Reservation capacity is transactionally authoritative in FastAPI. The trip row is locked and confirmed seats are recalculated before approval.
- Published form versions are immutable. Editing a form creates a new version.
- Reservation submission is idempotent.
- Status history and in-app notification changes are committed in the same database transaction as the triggering event.
- Private local caches must be account-scoped and cleared on logout or account switch.

## Project documentation

- [`docs/SAFRA_MASTER_CONTEXT.md`](docs/SAFRA_MASTER_CONTEXT.md): project scope and MVP boundaries
- [`docs/DECISION_REGISTER.md`](docs/DECISION_REGISTER.md): confirmed and pending product decisions
- [`docs/API_CONTRACT.md`](docs/API_CONTRACT.md): REST API conventions and endpoint surface
- [`docs/DATABASE_ARCHITECTURE_MVP.md`](docs/DATABASE_ARCHITECTURE_MVP.md): entities, relationships, and invariants
- [`docs/ARCHITECTURE.md`](docs/ARCHITECTURE.md): system and component boundaries
- [`backend/BACKEND_GUIDE.md`](backend/BACKEND_GUIDE.md): backend conventions and module responsibilities
- [`mobile/documents/FLUTTER_GUIDE.md`](mobile/documents/FLUTTER_GUIDE.md): mobile architecture and feature guidance
- [`mobile/documents/DESIGN_SYSTEM.md`](mobile/documents/DESIGN_SYSTEM.md): approved colors, typography, spacing, and shapes
- [`docs/NEON_SETUP.md`](docs/NEON_SETUP.md): Neon environments and migration workflow
- [`docs/IMPLEMENTATION_READINESS_CHECKLIST.md`](docs/IMPLEMENTATION_READINESS_CHECKLIST.md): implementation and release readiness

## Current implementation status

The backend foundation, authentication, profiles, trip APIs, dynamic forms, reservation workflows, announcements, notification inbox, and Cloudinary upload authorization have been implemented. Database migrations and unit/integration test suites are present.

The mobile FCM client, backend delivery worker, and database migration are implemented. The production database has been migrated; the backend sender will become live after the next GitHub-triggered Vercel deployment. Physical Android/iOS push delivery remains to be verified.
