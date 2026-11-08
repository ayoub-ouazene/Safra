# Safra — Master Project Context (MVP v2)

> Read this file before making product or architecture decisions. It is the project handoff document for developers and AI coding agents. It supersedes earlier development-kit descriptions where they conflict.

## 1. Product identity

- Name: **Safra**; Arabic spelling: **سفرة**.
- Market and initial scope: domestic travel within Algeria.
- Product: cross-platform mobile app for Android and iOS.
- Main user groups in the MVP: traveler and agency owner.
- Purpose: connect travelers with trip organizers and centralize discovery, trip information, dynamic registration, reservations, agency review, participant management, announcements, and notifications.
- Safra is not an in-app chat product. Agencies publish one-way announcements to participants.

## 2. Technology direction

| Layer | Choice |
|---|---|
| Mobile | Flutter |
| Backend | FastAPI (Python) |
| Remote database | PostgreSQL on Neon, accessed only by FastAPI |
| Local persistence | SQLite, preferably Drift |
| Push notifications | Firebase Cloud Messaging |
| API style | Versioned REST API, JSON, OpenAPI |
| Migrations | Alembic |
| ORM | SQLAlchemy 2.x (or an explicitly approved equivalent) |
| Validation | Pydantic 2.x |

Never put Neon/PostgreSQL credentials in the Flutter app. The mobile app talks to FastAPI over HTTPS. The backend is the authoritative source for identity, permissions, reservations, participant counts, trip publication, and announcements.

## 3. MVP scope — included

### 3.1 Authentication and accounts

- Traveler and agency-owner registration, login, logout, and session renewal.
- Email and/or phone plus password; the exact verification/recovery delivery provider remains a decision.
- No Google OAuth/social login in MVP.
- No ID-card scanning, OCR, selfie checks, or uploaded agency-license documents during signup.
- One account per agency; no agency staff accounts.
- Server-side `users.account_type` is `traveler` or `agency_owner`.

### 3.2 Agency profile and verification

- Agency registration uses typed fields only.
- New agency profiles start as `unverified`.
- Unverified agencies are allowed to publish trips.
- An agency may be manually changed to `verified` by an internal authorized process; there is no automated verification workflow in MVP.
- UI may distinguish verified and unverified status, but manual verification is not a paid trust-badge system and is not a guarantee of safety, service quality, or legal compliance.
- No agency-document upload/scanning workflow in MVP.

### 3.3 Trip discovery and detail

- Travelers browse currently published trips.
- Search and filters include departure wilaya/location, destination, dates/duration, category, price, and availability as supported by the trip data.
- A trip has one departure location and one destination in MVP.
- Multi-day trips are allowed using start/end dates and a duration; no intermediate route-stop model or route optimizer in MVP.
- Trip publication supports one cover image and optional additional images.
- The exact remaining trip fields may be refined with the team; see `docs/DECISION_REGISTER.md`.

### 3.4 Dynamic registration forms

- Each trip has an agency-configured registration form.
- Supported field types: text, textarea, number, phone, email, date, single choice, multiple choice, and file upload.
- Fields can be required/optional and have options and validation rules.
- Form questions can apply to the booking as a whole or separately to each participant.
- Reservation stores the exact published form version used, so later form edits do not change old submitted answers.
- Customer may register self and companions only when the agency enables companions and configured limits allow it.
- User-submitted files are allowed when requested by a trip form. This is not identity verification or OCR.

### 3.5 Reservation and agency review

- Traveler submits a reservation request; agency manually approves, rejects, or puts it on the waiting list.
- MVP has no payment and no in-app refund flow.
- Traveler can view their own reservations and withdraw/cancel as allowed by the final cancellation rule.
- A cancellation generates an in-app notification for the agency.
- New reservation requests generate an agency notification.
- Agency can inspect request details and form answers, manage participants, and view the waiting-list queue.
- MVP capacity rule proposed for implementation: only `confirmed` reservations consume seats; `pending_review` requests do not hold seats. Agency approval must recheck capacity inside a database transaction while locking the trip row.
- Waiting list is ordered FIFO by `waitlisted_at`, then reservation ID. Automatic timed seat offers are not included unless separately approved.

### 3.6 Announcements and notifications

- Agency can publish trip announcements to accepted/confirmed participants.
- Announcements are one-way: participants cannot send messages or view other participants' identities.
- Traveler receives reservation status notifications and trip announcements.
- Agency receives new-request and traveler-cancellation notifications.
- FCM device tokens are stored server-side; PostgreSQL notification records are authoritative and exist independently of push delivery. An asynchronous worker retries FCM, cleans invalid tokens, and push failures never roll back in-app rows.
- Promotional push campaigns are not MVP.

### 3.7 Profile and preferences

- Traveler profile contains full name and optional home wilaya/city.
- Agency profile contains business/contact details and verification status.
- Preferred language, theme, onboarding completion, and last-used search filters are local device preferences, not cloud user-preference records in MVP.
- `account_type` is not a preference; it is server-side identity/authorization data.

### 3.8 Offline access

- Read-only offline access to previously cached trip details, the traveler's own reservations/details, and announcements the user was authorized to see when synced.
- No offline reservation submission, cancellation, agency approval, seat allocation, or announcement publishing.
- Cached records are account-scoped and cleared on logout/account switch.
- Do not cache private registration uploads in the local database by default.
- Clearly show when data is cached/stale and its last synchronization time.

### Files

Cloudinary is the approved object store. FastAPI signs uploads and keeps `CLOUDINARY_API_SECRET` backend-only. Reuse `file_assets.object_key` as the Cloudinary public ID; trip images are public, while reservation attachments are private and served only through authorization-checked signed delivery.

## 4. MVP scope — excluded

Do not implement or add MVP database tables for:

- Online trip payments, payment credentials, refunds, or payment gateways.
- Agency Pro subscriptions or functional subscription changes. A static/non-functional information preview may exist in the UI, but no subscription backend.
- Marketplace, seller accounts, product listings, orders, or seller subscriptions.
- QR tickets, QR scanning, check-in, or attendance.
- Trip photo/video memories or Google Drive album configuration.
- AI itinerary generator, interactive maps, route optimization.
- Trip cost/pricing calculator.
- Advanced analytics, promotion campaigns, sponsored placements, targeted ads.
- Automated agency verification, OCR, identity-document verification, or agency-document uploads.
- OAuth/Google login.
- Local guide marketplace, destination catalog, international trips.
- In-app chat or participant-to-participant messaging.
- Customer reviews/ratings unless separately approved later.

## 5. Database boundaries

### Server-side PostgreSQL (Neon)

Stores durable multi-user business data: accounts, profiles, agencies, trips, media metadata, versioned registration forms, reservations, participants, form answers, file metadata, status history, announcements, notifications, and push devices.

### Local app storage

- SharedPreferences: language, theme, onboarding state, local search preference and other small device-level settings.
- SQLite/Drift: read-only cached snapshots for trips, own reservations, and authorized announcements; cache metadata and sync cursors.
- Secure storage (OS Keychain/Keystore): refresh token or equivalent long-lived credential.
- Bundled JSON assets: wilaya and trip-category catalogs (versioned), not Neon lookup tables.

### Files

Image and user-uploaded file bytes belong in Cloudinary. FastAPI issues signed uploads and keeps the Cloudinary secret backend-only. PostgreSQL stores metadata and object keys only; reuse `file_assets.object_key` as the Cloudinary public ID. Trip images are public; reservation attachments are private and require authorization-checked signed delivery.

## 6. Wilaya catalog decision

The approved MVP catalog is the historical 58-wilaya list used by the current design. Use matching versioned Flutter and FastAPI JSON catalogs with exactly 58 entries and two-character codes (`mobile/assets/data/wilayas.json` and `backend/reference_data/wilayas.json`). No `wilayas` table is needed in Neon; the schema remains replaceable without lookup tables.

## 7. Data-model design principles

- UUID primary keys for remote records.
- `TIMESTAMPTZ` for timestamps; application displays times in `Africa/Algiers`.
- DZD prices stored as `NUMERIC(12,2)`; no payment records in MVP.
- Use status columns with documented allowed values and a status-history table for reservation transitions.
- Soft/archive state for trips; do not hard-delete trips with reservations.
- Published form versions are immutable; edits create a new version.
- Use database constraints for local invariants and FastAPI transactions for cross-table/business invariants.
- All ownership and role checks happen on the backend, not just in Flutter.

## 8. Team responsibilities (current understanding)

- Team Member 1: project/technical lead, backend architecture and implementation, PostgreSQL, business logic and integrations.
- Team Member 2: Flutter development lead; all members contribute to Flutter.
- Team Member 3: UI/UX design lead; all members contribute to Figma/UI decisions.
- All members collaborate on testing and integration.

## 9. Design system from the approved design PDF

- Font: Inter.
- Ink: `#24342F`
- Muted: `#66817A`
- Background: `#F4F8F5`
- Surface: `#FFFFFF`
- Primary Green: `#16806C`
- Mint: `#7ECFBC`
- Sage: `#DCEFE6`
- Golden Yellow: `#E9B949`
- Pale Yellow: `#FFF4CD`
- Line: `#D7E7E0`
- Page title 24px SemiBold; section 18px SemiBold; card title 15–16px SemiBold; body 14–15px Regular; secondary 13px; caption 12px; button 14–15px Medium/SemiBold.
- Horizontal screen padding 20px; section spacing 24px; component gaps 8–16px; controls 48–52px; card radius 12px; button radius 10px; subtle 1px borders; minimal shadows.

## 10. Development principles

- Feature-first Flutter architecture; views/widgets stay thin; repositories own data access; remote/local data sources are separate.
- FastAPI modules separate routers, schemas, services, repositories, and models.
- No business rules embedded only in UI.
- Every endpoint validates authentication, ownership, role, and input.
- Booking submission is idempotent; agency confirmation uses a transaction with row locking.
- Uploads are validated by size, MIME type, ownership, and purpose.
- Secrets are stored only on backend/environment secret stores or device secure storage.
- Migrations, unit tests, integration tests and regression checks are required.
- Build one vertical slice at a time; do not ask Copilot to generate the entire app in one prompt.

## 11. Open decisions

See `docs/DECISION_REGISTER.md`. Do not silently decide:
- The historical 58-wilaya catalog is confirmed; Flutter and FastAPI must use matching versioned catalogs with exactly 58 entries and two-character codes.
- Email/phone verification and password-reset delivery provider.
- Cloudinary upload transformation/size policy and private attachment delivery details.
- Exact trip fields, category list, age restrictions and publication rules.
- Whether traveler cancellation is immediate or requires agency action once confirmed.
- Whether pending requests can be manually waitlisted before a trip reaches capacity.
- Whether the 6-hour waitlist seat-offer timer in the design is included (currently not approved for MVP).
- Exact local-cache retention and encryption choice.

## 12. Out-of-scope final-version roadmap

The future version may add payments/merchant integration, subscriptions, marketplace, QR ticketing/check-in, trip memories, itinerary and pricing tools, analytics, promotions, automated verification, local guides, destination directory, international trips and other partnerships. These are a roadmap only; do not add their tables or endpoints to the MVP now.
