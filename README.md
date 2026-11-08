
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
├── mobile/                  # Flutter app
├── backend/                 # FastAPI service
├── database/                # MVP SQL reference and schema review
├── docs/                    # Product, architecture, decisions, API, prompts
├── .github/
│   ├── copilot-instructions.md
│   ├── instructions/        # Path-specific Copilot guidance
│   └── prompts/             # Reusable implementation prompts
└── .env.example
```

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

`database/schema_mvp.sql` is a reviewed design blueprint, not a production migration. It has not been executed against a Neon database. Convert it into Alembic migrations, test constraints and transaction behavior against a disposable PostgreSQL database, and review security before production.
