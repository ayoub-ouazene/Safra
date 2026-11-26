# Copilot Instructions — Safra MVP

Before coding, read:

1. `docs/SAFRA_MASTER_CONTEXT.md`
2. `docs/DECISION_REGISTER.md`
3. The relevant guide under `mobile/` or `backend/`
4. `docs/API_CONTRACT.md` and `docs/DATABASE_ARCHITECTURE_MVP.md` when touching data/API

## Non-negotiable MVP boundaries

- Flutter mobile app; FastAPI backend; Neon PostgreSQL via backend; SQLite/Drift local cache; FCM push.
- MVP database is 18 tables as described in `database/schema_mvp.sql`.
- Do not add payments/refunds, marketplace, sellers, subscriptions, QR/check-in, memories, itinerary generator, pricing calculator, advanced analytics, promotions, OAuth, OCR/document verification, local guides or international travel to MVP.
- New agencies default to `unverified`; they may still publish. Manual verification only, no document scan/OCR.
- No payment tables or payment states in MVP.
- One departure and one destination per trip; multi-day duration is allowed.
- Traveler can register companions only when agency permits.
- Reservations are manually reviewed by agency.
- One-way announcements only; no chat and no participant-to-participant identity exposure.
- Offline is read-only for cached trips, the current user's own reservations, and authorized announcements.

## Engineering rules

- Never let Flutter connect directly to Neon/PostgreSQL.
- Never trust client-supplied role, reservation status, seat availability, price, agency ownership or participant count.
- Keep all permission and business-rule checks in FastAPI.
- Use typed models and repositories; isolate remote/local data sources.
- Do not create a cloud `user_preferences` table for language/theme.
- Do not create a Neon `wilayas` or `trip_categories` table in MVP; use versioned local/backend catalogs.
- `users.account_type` is server-side authorization data, not a local preference.
- Published form versions are immutable; a change creates a new version.
- Reservation submission is idempotent. Confirmation checks capacity in a transaction using a trip-row lock.
- Create status history and in-app notification in the same transaction as the event; dispatch FCM separately.
- Store file bytes in Cloudinary, not PostgreSQL; authorize signed uploads through FastAPI, keep the Cloudinary secret backend-only, and reuse `file_assets.object_key` for the Cloudinary public ID. Keep trip images public and reservation attachments private/authorized.
- Use Alembic migrations, not automatic table creation in production.
- Never hardcode secrets. Never claim tests/migrations were run if they were not.

## Copilot task behavior

- First inspect relevant existing files and summarize the current state.
- Propose a small plan before modifying many files.
- Implement only the requested task.
- Add/adjust tests.
- Run the relevant formatter, analyzer/linter and tests.
- Report files changed, commands run, results, and remaining decisions.
- Preserve approved Figma designs and exact design tokens.
