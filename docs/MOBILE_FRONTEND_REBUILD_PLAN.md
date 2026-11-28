# Safra Mobile Frontend Rebuild Plan

**Date:** 2026-11-27  
**Primary requirements:** User-provided mobile UI rebuild/issues (this plan)  
**Implementation mode:** Incremental rebuild of the existing Flutter traveler frontend, integrated with the existing FastAPI/Neon backend.  
**Live API:** `SAFRA_USE_API=true` is required for normal app runs; never show fabricated business records in the live experience. Test fixtures belong only in tests.

## Summary

Rebuild the traveler-facing mobile experience so it is attractive, coherent, and truthful: all trips, forms, reservations, profile data, announcements, and notifications are sourced from FastAPI and ultimately the database. Search remains on Explore, filters operate on the complete approved catalogs, reservation flows enforce published form requirements and agency companion rules, and every visible control has a real action. Existing MVP schemas and rules are reused; add backend contract/query behavior where missing. No database lookup tables are added for wilayas/categories/preferences. FCM remains deferred; Drift caching is included as a read-only offline feature after online flows are correct.

## Governing constraints

- User's listed behavior and visual priorities take precedence over conflicting guidance images/docs.
- Flutter communicates only with FastAPI. Neon credentials/business authorization never enter Flutter.
- Reuse existing MVP data before proposing migrations. Current stored trip details already include departure/destination, schedule, requirements, services, price, capacity, companion policy, and dates; current trip media already stores cover/additional image references.
- Wilaya and category codes come from versioned local JSON catalogs; never add Neon catalog tables.
- Reservations are manual agency decisions; only confirmed reservations consume capacity. Pending/waitlisted traveler withdrawal is immediate; confirmed cancellation is a request requiring agency approval.
- Form versions are immutable. Submission carries the exact published version, correctly scoped answers, participants, file references, and idempotency key.
- No payment, refund, marketplace, subscription, OCR, verification, OAuth, chat, QR, or other excluded MVP features.
- FCM configuration and device registration are explicitly deferred; in-app PostgreSQL notifications are in scope.
- Preserve Safra colors/typography where useful, but prioritize clarity, responsiveness, and correct interactions over reference image fidelity.

## Current implementation audit

Known gaps to remove as part of this plan:

- `SAFRA_USE_API` currently defaults off, so sample fixtures are used without an explicit build flag.
- Explore has a fixed departure chip; search navigates to a separate Search Results page; results lack meaningful text query and pagination UI.
- Search endpoint lacks text search and min/max price facets. API returns a list with offset/limit but no total/facets.
- Filters are incomplete and use display strings. Sort selections are not implemented server-side.
- Trip details fetch is not rendered consistently; agency/media and available seats are lost in the detail path. Current model does not fully parse detail agency/media.
- Registration screen contains fabricated title, dates, instructions, primary identity defaults and a fixed national-ID field; dynamic fields omit textarea/number/email/date/multiple choice/file, required validation, and loading/error states.
- Companion page fabricates the second traveler, has hardcoded participant limit, and opens even when companions are disallowed.
- Booking payload does not correctly map booking-scoped answers, participant-scoped answers, and each file field's IDs; participant-order/schema mapping needs contract tests.
- Reservation list hardcodes counts and mixes live rows with mock tabs/cards; it cannot filter statuses coherently or route real IDs in every state.
- Reservation detail is mostly a static card; there is no trip countdown, meeting location, complete trip data, history, or all status-specific controls.
- Request confirmation uses fabricated details and does not open the newly created reservation.
- Profile has fallback identity, no Wilaya selector, no local preferences persistence, and no error/loading state. API profile contract has no phone field; do not fabricate one or add one absent explicit decision.
- Notification cards have sample fallback and incomplete related-announcement routing; mark-one/read-all failure handling is missing.
- Help/terms and notification settings are currently non-functional UI. Do not invent legal/support content; create a factual app information/help page from approved project rules or flag missing approved copy.
- Header shows title left on stacked pages, does not display “Back”, and currently uses SVG only despite user reporting missing rendering; switch to approved PNG asset and correct alignment.
- Some backend routes/contracts needed for requested search facets/text query, reservation edit, and reservation display summaries are absent or underspecified; add only targeted changes and tests.

## Technical context

- **Mobile:** Flutter/Dart, Riverpod, GoRouter, Dio, secure storage, file_picker; Drift is planned for offline cache.
- **Backend:** FastAPI, SQLAlchemy 2, Pydantic 2, Alembic.
- **Remote data:** Neon PostgreSQL only through backend.
- **Object storage:** Cloudinary signed upload via FastAPI; private files via authorized `/files/{id}/access`.
- **Testing:** Flutter analyze/widget tests; FastAPI unit/API tests; direct Neon/Cloudinary integration tests; browser/device acceptance where a shared browser/device is available.
- **Constraints:** no new cloud preferences or catalog tables; only schema migrations where an actual missing durable business datum is established.

## Constitution / policy check

| Principle | Result | Application |
|---|---|---|
| Backend authoritative for identity, roles, ownership, reservation rules, capacity | PASS | All writes and authorization through FastAPI. |
| Never trust client price, capacity, participant count, or status | PASS | Client displays response; backend validates every mutation. |
| Offline is read-only | PASS | Drift cache serves read-only snapshots only. |
| No database `wilayas`, `trip_categories`, or cloud preferences | PASS | Versioned JSON catalogs/local settings only. |
| Immutable form versions and idempotent booking | PASS | Preserve current form version and send stable key. |
| Cloudinary secret backend-only | PASS | Signed upload flow only. |
| MVP exclusions retained | PASS | No payments/marketplace/OCR/chat/etc. |
| User visual/interaction requirements supersede mockups | PASS | Header, Explore search, filter interactions, and data truth follow user request. |

## Applied guidelines

- Flutter feature-first separation: presentation → providers/use cases → repositories → Dio/API models.
- Loading/error/empty/success/offline-cached states for every backend-fed list/detail.
- Responsive layout and keyboard-aware forms; no horizontal overflow at phone widths.
- Material/Inter and existing Safra semantic colors; use PNG brand mark in headers pending verified SVG rendering.
- Backend validation and transaction boundaries remain authoritative; all changed contracts have API tests.

## Implementation steps and tasks

### Phase 1 — Setup and test scaffolding

#### Plan 1.1: Establish live-only runtime configuration and audit tests
- Requirements: REQ-001, REQ-002, REQ-014
- Description: Make `SAFRA_USE_API=true` the normal development/release configuration, document the API URL configuration, move all fixture data exclusively into widget/unit test fixtures, and add a compile/analyzer/widget baseline.

Tasks:
- [ ] T001 [Plan:1.1] Change `mobile/lib/core/network/api_config.dart` so runtime defaults to live API mode; retain an explicit test-only override/provider seam rather than production fallback fixtures.
- [ ] T002 [P] [Plan:1.1] Add `mobile/test/fixtures/` builders for trip, form, reservation, profile, announcement, and notification responses; replace widget assumptions with injected fake repositories.
- [ ] T003 [Plan:1.1] Add mobile run instructions to `mobile/README.md` for API URL, live API mode, Android emulator host, iOS simulator, and web localhost.

### Phase 2 — Foundational shell, API contracts, and reusable states

#### Plan 2.1: Correct stacked/root headers and remove dead UI paths
- Requirements: REQ-003, REQ-014
- Description: Root-tab headers remain left aligned; stacked pages get Back icon + visible Back label, centered title, PNG logo aligned right. Remove dead/no-op actions; retain the bottom bar only where requested.

Tasks:
- [ ] T004 [Plan:2.1] Rebuild `mobile/lib/core/widgets/safra_page_header.dart` with explicit root/stacked variants, centered title, semantic Back label and layout-safe PNG logo.
- [ ] T005 [Plan:2.1] Update `mobile/lib/core/widgets/safra_logo.dart` to use the approved PNG asset, fixed aspect ratio, semantic label, and asset-load fallback that does not masquerade as the brand.
- [ ] T006 [P] [Plan:2.1] Audit all traveler pages and remove dead/no-op buttons, duplicate headers, and mock-only routing from live paths.
- [ ] T007 [Plan:2.1] Add header widget tests for root and stacked layouts, including narrow phone width and back navigation.

#### Plan 2.2: Normalize API response models and operation state
- Requirements: REQ-001, REQ-006, REQ-007, REQ-009, REQ-010, REQ-012
- Description: Add consistent typed models/providers and reusable loading/error/empty/retry widgets. Do not silently replace API errors with fixtures.

Tasks:
- [ ] T008 [Plan:2.2] Add reusable `mobile/lib/core/widgets/async_content.dart` for loading/error/retry/empty states and tests.
- [ ] T009 [P] [Plan:2.2] Correct trip/detail/media/agency models to exactly match OpenAPI response shapes in `mobile/lib/data/models/trip_models.dart`.
- [ ] T010 [P] [Plan:2.2] Correct registration answer/file models in `mobile/lib/data/models/registration_models.dart` to preserve all field types, options JSON, validation JSON, file constraints, and answer scopes.
- [ ] T011 [P] [Plan:2.2] Expand reservation model parsing for list summaries, detail participants/history/trip summary and mutation responses in `mobile/lib/data/models/reservation_models.dart`.
- [ ] T012 [Plan:2.2] Add JSON contract tests for all mobile-consumed trip/form/reservation/profile/notification/file responses in `mobile/test/data_models_test.dart`.

### Phase 3 — User Story 1 (P1): Explore, search, filters, and trip details

#### Plan 3.1: Make Explore the single paginated discovery surface
- Requirements: REQ-004, REQ-005, REQ-006
- Description: Explore loads trips from FastAPI, has editable debounced search and a clickable departure selector, requests pagination, and renders a clear details action. No separate search-results flow in normal navigation.

Tasks:
- [ ] T013 [Plan:3.1] Extend `backend/app/modules/trips/schemas.py` and `router.py` with bounded `query`/text filter, offset pagination metadata, supported sort enum, and min/max price facet response derived from published trips.
- [ ] T014 [Plan:3.1] Implement search text, sort, availability, pagination count and price facets in `backend/app/modules/trips/service.py`, with deterministic ordering and tests in `backend/tests/unit/test_trip_service.py` and `test_trip_schemas.py`.
- [ ] T015 [Plan:3.1] Extend `mobile/lib/data/repositories/trips_repository.dart` and trip providers to pass search/sort/facets/page and consume paginated results.
- [ ] T016 [Plan:3.1] Replace Explore search/navigation and hardcoded location widget in `mobile/lib/features/explore/explore_page.dart` with editable debounced query, all-catalog Wilaya picker, filters summary, pagination/infinite scroll, and async states.
- [ ] T017 [P] [Plan:3.1] Rebuild `mobile/lib/features/explore/remote_trip_card.dart` to show real cover image/agency/status/availability/price and explicit “See trip details” action without fabricated data.
- [ ] T018 [Plan:3.1] Update `mobile/lib/features/shell/traveler_shell.dart` and `mobile/lib/app/app_router.dart` so search remains in Explore and applied filters restore Explore state.

#### Plan 3.2: Rebuild complete filter controls
- Requirements: REQ-005
- Description: All 58 Wilayas and approved category codes; price range sourced from backend facets; supported sort values only; apply returns to Explore.

Tasks:
- [ ] T019 [Plan:3.2] Load all 58 entries from `mobile/assets/data/wilayas.json` in a reusable searchable picker; update `mobile/lib/features/filters/filter_page.dart`.
- [ ] T020 [Plan:3.2] Replace fixed categories and low/medium/high in `mobile/lib/features/filters/filter_page.dart` with approved local category catalog and min/max price range from Explore/backend facets.
- [ ] T021 [Plan:3.2] Remove unsupported “Recommended by Safra”; wire supported sorting values to `TripsRepository` and apply/reset behavior.
- [ ] T022 [Plan:3.2] Add filter widget tests for all catalog codes, query encoding, reset, and Explore refresh.

#### Plan 3.3: Render selected live trip details
- Requirements: REQ-006
- Description: Fetch detail by selected ID, display every stored field and public media, derive availability from backend, and pass selected data to registration.

Tasks:
- [ ] T023 [Plan:3.3] Extend backend detail response to include public trip media, agency name/status, confirmed and available seats from existing tables; add tests in `backend/tests/unit/test_trip_service.py` and integration tests.
- [ ] T024 [Plan:3.3] Update `TripsRepository.getTrip` and detail models for agency/media/availability contract.
- [ ] T025 [Plan:3.3] Rebuild `mobile/lib/features/trip_details/trip_details_page.dart` with live loading/error/not-found, complete structured trip data, real cover, and accurate seat badge.
- [ ] T026 [Plan:3.3] Add details widget tests for date/location/services/requirements/agency/media and narrow layouts.

### Phase 4 — User Story 2 (P1): Registration, participants, files, and submission

#### Plan 4.1: Render and validate every published form field
- Requirements: REQ-007
- Description: Use only the selected trip’s current published form; support all backend field types, required/validation rules and booking/participant scope.

Tasks:
- [ ] T027 [Plan:4.1] Build reusable typed dynamic controls for text, textarea, number, phone, email, date, single/multiple choice and file under `mobile/lib/features/booking_form/widgets/`.
- [ ] T028 [Plan:4.1] Rebuild `mobile/lib/features/booking_form/registration_form_page.dart` to remove hardcoded title, instructions, identity and document fields; fetch trip/form data; validate required fields; show async states.
- [ ] T029 [Plan:4.1] Bind file controls to exact field IDs, allowed MIME types and max file count via `mobile/lib/data/repositories/files_repository.dart`; use authorized completion IDs only.
- [ ] T030 [Plan:4.1] Add unit/widget tests for each field type, required validation, choice validation, file constraints and answer serialization.

#### Plan 4.2: Correct companion and reservation submission flow
- Requirements: REQ-008, REQ-009
- Description: Respect `allow_companions` and max participant count from live trip; create companions blank; validate participants; correctly associate answers and files; submit exact form version idempotently.

Tasks:
- [ ] T031 [Plan:4.2] Remove fabricated companion and primary defaults in `mobile/lib/features/companions/participants_page.dart`; add/remove validated participant forms and skip page when companions are disabled.
- [ ] T032 [Plan:4.2] Correct `participant_answers` payload to send `participant_order`, field IDs and that participant’s values/files; booking answers send their own field-scoped file IDs through `mobile/lib/data/repositories/reservations_repository.dart`.
- [ ] T033 [Plan:4.2] Rebuild `mobile/lib/features/reservations/review_reservation_page.dart` from actual collected participant/answer/price/trip state; submit with stable idempotency key and show backend errors without losing entered data.
- [ ] T034 [Plan:4.2] Rebuild `mobile/lib/features/reservations/request_submitted_page.dart` from actual response and route to the exact newly-created reservation.
- [ ] T035 [Plan:4.2] Add backend tests for participant/file/scope payload and mobile tests for the entire registration→participants→review→submitted journey.

### Phase 5 — User Story 3 (P1): Reservations, status actions, and detail

#### Plan 5.1: Reservation list by real status and detail navigation
- Requirements: REQ-009
- Description: No hardcoded counts/cards; list uses backend summaries and status filters, routes using real IDs, refreshes after all mutations.

Tasks:
- [ ] T036 [Plan:5.1] Extend reservation list API response with trip summary and any fields needed for presentation using existing relations; add ownership/contract tests.
- [ ] T037 [Plan:5.1] Rebuild `mobile/lib/features/reservations/my_reservations_page.dart` with dynamic status counts/tabs, loading/error/empty, refresh, and real reservation IDs.
- [ ] T038 [Plan:5.1] Rebuild `mobile/lib/features/reservations/remote_reservation_card.dart` with status-aware details navigation and date/seat summary.

#### Plan 5.2: Correct edit, withdraw, cancellation, countdown, and waitlist
- Requirements: REQ-009
- Description: Pending/waitlisted requests can be withdrawn and edited under defined backend rules; confirmed cancellation requests agency approval; show full trip info/countdown/meeting location; waitlist order comes from backend.

Tasks:
- [ ] T039 [Plan:5.2] Add narrowly scoped pending/waitlisted reservation update API/service with immutable form-version rules, no change to FIFO waitlisted timestamp, validation and unit/DB tests.
- [ ] T040 [Plan:5.2] Rebuild `mobile/lib/features/reservations/reservation_details_page.dart` with backend trip/participants/history/next action/meeting point and Algiers countdown; add state-specific actions.
- [ ] T041 [Plan:5.2] Rebuild `mobile/lib/features/reservations/waiting_list_page.dart` using actual reservation/trip/queue position, and wire withdrawal to backend.
- [ ] T042 [Plan:5.2] Update dialog/action flows and invalidate list/detail providers after mutation; add tests for pending withdraw, waitlisted withdraw, edit, confirmed cancellation request.

### Phase 6 — User Story 4 (P2): Profile, settings, notifications, help

#### Plan 6.1: Complete profile and local preferences
- Requirements: REQ-010
- Description: Display only real fields from profile API; allow name/home Wilaya/city edits; persist language and notification preference locally. Never fabricate phone or add a cloud preferences table.

Tasks:
- [ ] T043 [Plan:6.1] Add local settings repository/provider for language and notification preference (SharedPreferences or approved local store) and tests.
- [ ] T044 [Plan:6.1] Rebuild `mobile/lib/features/profile/profile_page.dart` with loading/error states, real profile data, searchable Wilaya selector and validated save; use backend PATCH only for full name/home Wilaya/city.
- [ ] T045 [Plan:6.1] Wire notification toggle to local preference and honor disabled state in future FCM work; remove fake “Enabled” label.

#### Plan 6.2: Notifications and Help/Travel Information
- Requirements: REQ-012
- Description: Notification list/read-all/deep links resolve every supported related ID. Help page provides factual approved product behavior; do not fabricate legal terms/contact details.

Tasks:
- [ ] T046 [Plan:6.2] Rebuild `mobile/lib/features/notifications/notifications_page.dart` with real list, errors/retry/empty, mark-one/read-all and appropriate refresh.
- [ ] T047 [Plan:6.2] Route related reservation, trip and announcement notification IDs to corresponding live details; show an in-app notification detail fallback where a link target is absent.
- [ ] T048 [Plan:6.2] Add factual Help & Travel Information screen from approved MVP policy docs; remove non-working row.
- [ ] T049 [Plan:6.2] Add notification/help/deep-link tests and API contract tests.

### Phase 7 — User Story 5 (P2): Offline read-only cache

#### Plan 7.1: Add account-scoped Drift cache after online flows stabilize
- Requirements: REQ-013
- Description: Cache only trips, own reservations/details, and authorized announcements; stale labels/sync time; clear private cache on logout/account switch; no offline writes or private upload caching.

Tasks:
- [ ] T050 [Plan:7.1] Add Drift database, migrations, account-scoped cache tables and repositories under `mobile/lib/data/local/`; no new cloud tables.
- [ ] T051 [Plan:7.1] Add remote/local repository composition and cache public trip pages, owned reservations and authorized announcements with sync timestamps.
- [ ] T052 [Plan:7.1] Add read-only offline UI state and stale-data notices; disable reservation/withdraw/edit mutations offline.
- [ ] T053 [Plan:7.1] Clear user-scoped private cache at logout/account switch; add offline/cache tests including authorization isolation.

### Phase 8 — Final quality gates

#### Plan 8.1: Prove full mobile/backend behavior
- Requirements: REQ-001 through REQ-014
- Description: E2E tests across Flutter/API/Neon, review every route/action and responsive layout; FCM remains deferred.

Tasks:
- [ ] T054 [Plan:8.1] Add Flutter integration tests for search→detail→required form→file upload→submit→list→detail→withdraw/cancellation state.
- [ ] T055 [Plan:8.1] Add integration test for profile edit→readback and notification read/read-all/deep-link flows.
- [ ] T056 [Plan:8.1] Run backend unit/API and direct Neon/Cloudinary integration tests using isolated test data and verified cleanup.
- [ ] T057 [Plan:8.1] Run Flutter analyze, widget/integration tests, Android/iOS builds and Flutter Web live-mode build; report environment gaps clearly.
- [ ] T058 [Plan:8.1] Perform complete page/action audit and browser/device visual test at narrow widths; fix overflow and inaccessible/no-op controls.
- [ ] T059 [Plan:8.1] Verify no fabricated runtime business records remain; test fixture data must reside only in test files.

## Project structure

```text
mobile/lib/
  app/                         # router, guards, transitions
  core/network/                 # Dio, refresh, API config
  core/storage/                 # secure token and local preferences
  core/widgets/                 # headers, async states, dialogs, controls
  data/models/                  # API DTOs
  data/repositories/            # remote/local repositories
  data/local/                   # Drift database and DAOs (Phase 7)
  features/explore/             # paginated feed, query, Wilaya picker
  features/filters/             # catalog filters and price bounds
  features/trip_details/        # live detail, media, schedule, countdown
  features/booking_form/        # dynamic fields and validation
  features/companions/          # participant data only
  features/reservations/        # list, detail, edit, withdraw, response
  features/profile/             # server profile + local preferences
  features/notifications/       # inbox, read state, deep links
  features/help/                # factual help/travel information
backend/app/modules/
  trips/                        # search, facets, detail/media query
  reservations/                 # safe edit/update and display contract
```

## Testing strategy

- **appType:** Flutter cross-platform client + FastAPI REST API + PostgreSQL/Neon + Cloudinary.
- **Critical journeys:** (1) Explore query/filter/pagination→detail, (2) required dynamic form/file→participants→idempotent submission, (3) reservation list→detail→status-specific withdraw/edit, (4) profile edit→readback, (5) notification read/deep-link.
- **Primary validation stack:** Flutter analyzer/widget/integration tests; FastAPI pytest API/unit tests; direct PostgreSQL integration tests against dedicated `TEST_DATABASE_URL`; Cloudinary signed-upload integration tests; Android/iOS builds and Flutter Web live API build; browser/device E2E for actual visual interaction.
- **Fallback matrix:** Database tier: direct Neon/test database when configured; without direct DB credentials, backend unit/API tests only (gap: no DB transaction evidence). Browser tier: shared Chrome/device page + Playwright/Flutter integration where available; if unavailable, widget tests/build only (gap: rendered browser visual behavior unverified). Docker unavailable is not treated as a blocker for direct Neon testing.
- **Environment requirements:** Flutter SDK; FastAPI `.venv`; direct `MIGRATION_DATABASE_URL`/test DB; Cloudinary credentials for upload integration; Chrome/shared browser; Android/iOS toolchain for device builds.
- **Known gaps:** FCM delivery/deep-link cold start remains deferred; browser/device E2E requires shared browser/device; legal/help copy must be approved before adding contractual text.
- **Test data:** UUID-suffixed users/trips/reservations; dedicated integration DB only; teardown all created records/files; never target production data for destructive tests.
- **Acceptance:** all core journeys pass API/DB and mobile integration tests; zero fabricated runtime records; controls have real effects; no unauthorized access; form/status/capacity rules backend-enforced; no phone-width overflow.
- **Validation review:** verify same response contracts as FastAPI OpenAPI, database migrations preserve 18-table boundary unless formally approved, no leaked secrets, authorization and offline rules hold, and every API error has an honest UI state.

## Requirement Mapping

| REQ ID | Description | Plan Items | Implementation Evidence |
|---|---|---|---|
| REQ-001 | No fabricated business data in runtime | 1.1, 2.2, 3.1, 3.3, 4.1, 5.1, 6.1, 6.2, 8.1 | API-mode config, providers, Explore, Search, Details, Forms, Reservations, Profile, Notifications |
| REQ-002 | Preserve backend authority, catalogs, 18-table scope and MVP exclusions | 1.1, 2.2, 3.1, 4.2, 5.2, 7.1, 8.1 | FastAPI services/schemas/tests; no lookup/preferences cloud tables |
| REQ-003 | Correct headers, PNG logo, navigation and transitions | 2.1 | `safra_page_header.dart`, `safra_logo.dart`, router tests |
| REQ-004 | Explore search, feed, pagination and see details | 3.1 | Explore widgets/providers/trips API query tests |
| REQ-005 | Complete Wilaya/category/price/sort filters | 3.1, 3.2 | filter page/catalog provider/trip query facets |
| REQ-006 | Complete live trip detail | 3.1, 3.3 | detail API media/agency contract and page |
| REQ-007 | All dynamic fields, required validation and exact file associations | 4.1, 4.2 | dynamic controls, form/answer serializers, backend validation tests |
| REQ-008 | Companion policy and participant answer correctness | 4.2 | participants page, booking payload, backend reservation tests |
| REQ-009 | Reservation list/detail/edit/withdraw/cancellation/waitlist | 4.2, 5.1, 5.2 | reservation APIs/pages/status tests |
| REQ-010 | Real editable profile, local preferences | 6.1 | profile repo/page/local settings tests |
| REQ-011 | Working notification setting and factual Help page | 6.1, 6.2 | local preferences, help route/page and tests |
| REQ-012 | Live notifications and correct deep links | 6.2 | notification repo/page/router and tests |
| REQ-013 | Read-only offline, account-scoped cache | 7.1 | Drift DB/repos/cache/offline tests |
| REQ-014 | End-to-end and visual quality gates | 1.1, 2.1, 2.2, 3.1, 3.2, 3.3, 4.1, 4.2, 5.1, 5.2, 6.1, 6.2, 7.1, 8.1 | Flutter/backend/browser/device test evidence |
