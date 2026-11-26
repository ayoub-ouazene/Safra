
# Safra Development Kit — MVP v2

This kit supersedes the earlier full-scope development kit. It is intentionally scoped to the agreed MVP and is designed to guide GitHub Copilot and the development team without mixing future-version features into the first release.

## Start here

1. Read [`docs/SAFRA_MASTER_CONTEXT.md`](docs/SAFRA_MASTER_CONTEXT.md) for the project truth and scope.
2. Read [`docs/DATABASE_ARCHITECTURE_MVP.md`](docs/DATABASE_ARCHITECTURE_MVP.md).
3. Review [`database/schema_mvp.sql`](database/schema_mvp.sql) with the backend developer before creating Alembic migrations.
4. Read [`mobile/FLUTTER_GUIDE.md`](mobile/FLUTTER_GUIDE.md) and [`mobile/DESIGN_SYSTEM.md`](mobile/DESIGN_SYSTEM.md) before building Flutter screens.
5. Read [`mobile/LOCAL_CACHE_SCHEMA.md`](mobile/LOCAL_CACHE_SCHEMA.md) before implementing offline behavior.
6. Use [`docs/COPILOT_PROMPT_SEQUENCE.md`](docs/COPILOT_PROMPT_SEQUENCE.md) to implement one small vertical slice at a time.

## MVP technology direction

- Mobile: Flutter, Android and iOS.
- Backend: FastAPI (Python).
- Remote database: PostgreSQL hosted on Neon. Flutter must never connect directly to Neon.
- Local database: SQLite, preferably through Drift.
- Push: Firebase Cloud Messaging (FCM).
- Design reference: `Safra Design.pdf`; the extracted design foundation is documented in `mobile/DESIGN_SYSTEM.md`.

## MVP database

The MVP SQL blueprint contains **18 relational tables**. It intentionally excludes payments, refunds, marketplace, seller accounts, subscriptions, QR tickets/check-in, memories, itinerary generation, pricing calculator, advanced analytics, promotional campaigns, OAuth, and automated document verification.

The future-version file is a domain roadmap only. Do not implement its future tables now.

## Repository layout

```text
Safra/
├── mobile/                  # Flutter app, assets and future local cache
├── backend/                 # FastAPI service, SQLAlchemy models, Alembic and tests
├── database/                # MVP SQL reference schema
├── docs/                    # Product, architecture, decisions, API and guides
├── .github/
│   ├── copilot-instructions.md
│   ├── instructions/        # Path-specific Copilot guidance
│   └── prompts/             # Reusable implementation prompts
├── backend/.env.example     # Safe backend configuration template
└── .env.example              # Optional repository-level template
```

## Backend/database phase status

The backend/database reconstruction phase is complete for the MVP API surface. The backend currently includes:

- FastAPI authentication, sessions and bearer authorization.
- Traveler and agency profiles, including agency profile updates.
- Agency trip lifecycle, publication, search, detail and cancellation.
- Versioned registration forms and file-field constraints.
- Cloudinary signed upload authorization, Neon file metadata and authorized access URLs.
- Reservation submission with idempotency, companion rules and transactional capacity checks.
- Agency reservation decisions, FIFO waiting lists and confirmed participant rosters.
- Traveler reservation listing, detail and cancellation approval flow.
- One-way trip announcements restricted to confirmed travelers.
- PostgreSQL-backed notifications, read state and push-device registration/revocation.

The live Neon schema is managed with Alembic. The initial schema is followed by the form file-metadata migration [`20261125_0002_form_file_constraints.py`](backend/alembic/versions/20261125_0002_form_file_constraints.py).

Validation completed:

- `60` unit tests passed.
- Direct Neon PostgreSQL integration tests passed.
- Real Cloudinary upload, Neon metadata persistence and authorized access test passed.
- The full combined validation run passed with `64` tests.

FCM delivery credentials and the asynchronous delivery worker are intentionally deferred until the push-configuration phase. SQLite/Drift, Flutter integration and offline behavior belong to later phases.

## Copilot operating rules

- Read the master context and relevant path-specific instructions before editing.
- Do not add post-MVP features or tables to the MVP implementation.
- Do not assume a provider or payment flow that is not approved.
- Make small, testable changes; do not generate the whole app in one operation.
- Never claim a migration, test, or integration was run unless it was actually run.
- Keep domain/business rules in FastAPI; Flutter is not authoritative for permissions, reservation status, or capacity.
- Preserve the approved Figma design and exact design tokens.

## Important unresolved decisions

See [`docs/DECISION_REGISTER.md`](docs/DECISION_REGISTER.md). Confirmed decisions include the historical 58-wilaya catalog, Cloudinary file storage, PostgreSQL-authoritative notifications with asynchronous FCM delivery, and manual agency verification without paid/trust badges. Email/SMS verification and password-reset delivery, plus a few reservation policies, remain open.

## Useful additional references

- [`mobile/TRAVELER_MVP_SCREEN_MAP.md`](mobile/TRAVELER_MVP_SCREEN_MAP.md): traveler screens extracted from the supplied design PDF.
- [`mobile/PUBSPEC_GUIDE.md`](mobile/PUBSPEC_GUIDE.md): dependency and asset setup guidance.
- [`docs/NEON_SETUP.md`](docs/NEON_SETUP.md): Neon environments, pooling and migration workflow.
- [`docs/IMPLEMENTATION_READINESS_CHECKLIST.md`](docs/IMPLEMENTATION_READINESS_CHECKLIST.md): readiness checklist before implementation/release.
- `mobile/lib/core/theme/`: starter Dart files for Safra colors, typography, spacing, shapes and ThemeData.

## Validation status

The backend/database phase has been validated against the configured direct Neon PostgreSQL database. Unit, endpoint workflow, schema, reservation, announcement, notification, and Cloudinary integration tests are passing.

The SQL file [`database/schema_mvp.sql`](database/schema_mvp.sql) remains the reviewed schema reference. Production database changes must continue to use Alembic migrations rather than application startup table creation.

Not yet production-certified: Flutter/mobile integration, SQLite/Drift offline behavior, FCM delivery, deployment infrastructure, load testing, monitoring, backup/restore, and final security/release review.
