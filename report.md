# Safra Prompt 00 — Audit Report

Audit completed without modifying project files, installing packages, running migrations, or changing configuration.

## A. Project overview

Repository structure:

- [mobile/](C:/Users/LKTech/Desktop/Safra/mobile/) — Flutter application.
- [backend/](C:/Users/LKTech/Desktop/Safra/backend/) — currently documentation, environment examples, reference catalogs and secret-file placeholders; no implemented FastAPI application source was found.
- [database/](C:/Users/LKTech/Desktop/Safra/database/) — reviewed MVP PostgreSQL schema blueprint.
- [docs/](C:/Users/LKTech/Desktop/Safra/docs/) — product, architecture, decisions, API, offline, readiness and implementation documentation.
- [.github/](C:/Users/LKTech/Desktop/Safra/.github/) — Copilot instructions and implementation prompts.

The approved architecture remains:

| Layer | Current direction |
|---|---|
| Mobile | Flutter |
| Backend | FastAPI |
| Database | Neon PostgreSQL through FastAPI only |
| Local cache | SQLite/Drift |
| Binary storage | Cloudinary through FastAPI |
| Push delivery | Firebase Cloud Messaging |
| Persistent notifications | PostgreSQL |

The mobile project is currently the most developed part of the repository.

---

## B. Configuration audit

### Neon PostgreSQL — **PARTIALLY READY**

Verified:

- Neon/PostgreSQL is documented as backend-only.
- `DATABASE_URL` and `TEST_DATABASE_URL` are represented in [backend/.env.example](C:/Users/LKTech/Desktop/Safra/backend/.env.example).
- Database connection and migration guidance exists in [NEON_SETUP.md](C:/Users/LKTech/Desktop/Safra/docs/NEON_SETUP.md).
- The SQL blueprint is in [schema_mvp.sql](C:/Users/LKTech/Desktop/Safra/database/schema_mvp.sql).

Missing:

- No implemented FastAPI application or database session layer.
- No SQLAlchemy models.
- No Alembic migration implementation.
- No verified database connection.
- No migrations have been run, as required.

### Cloudinary — **PARTIALLY READY**

Verified:

- Cloudinary is consistently selected in the documentation.
- Backend environment variables exist for cloud name, API key, secret and upload folder.
- The database uses `file_assets.object_key` for the Cloudinary public ID.
- Public trip images and private reservation attachments are documented with different access policies.

Missing:

- No Cloudinary adapter or upload service.
- No signed upload endpoint.
- No upload-completion endpoint.
- No authorized download/access endpoint.
- No file metadata validation implementation.

### Firebase / FCM — **PARTIALLY READY**

Verified:

- Flutter dependencies include `firebase_core` and `firebase_messaging`.
- [firebase_options.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/firebase_options.dart) exists.
- Backend environment documentation includes Firebase project and credentials settings.
- The PostgreSQL-authoritative notification architecture is documented correctly.

Missing:

- Firebase is not initialized in [bootstrap.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/bootstrap.dart).
- No FCM permission handling.
- No device-token registration flow.
- No token refresh handling.
- No notification-open/deep-link handling.
- No notification service abstraction.
- No asynchronous backend FCM worker.

The Firebase options file contains platform configuration values, but the repository does not yet demonstrate that Firebase or FCM is operational.

### Environment and secrets — **PARTIALLY READY**

Verified:

- Backend `.env` is ignored by [backend/.gitignore](C:/Users/LKTech/Desktop/Safra/backend/.gitignore).
- Firebase service-account filenames are ignored.
- [backend/.env.example](C:/Users/LKTech/Desktop/Safra/backend/.env.example) documents the intended variables.
- The committed backend ignore file covers Python caches, virtual environments, local databases, logs, uploads, IDE files and secret files.

Issues:

- A backend [secrets/firebase-service-account.json](C:/Users/LKTech/Desktop/Safra/backend/secrets/firebase-service-account.json) path exists in the working tree listing, although the filename is ignored. Its contents were not inspected or exposed.
- The backend implementation that would consume these variables does not yet exist.
- Mobile environment configuration currently only defines a development API URL in [app_config.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/core/config/app_config.dart).

---

## C. Flutter architecture audit

### Current status: **PARTIALLY READY**

Existing dependencies in [pubspec.yaml](C:/Users/LKTech/Desktop/Safra/mobile/pubspec.yaml):

- `flutter_riverpod`
- `go_router`
- `dio`
- `drift`
- `sqlite3_flutter_libs`
- `flutter_secure_storage`
- `shared_preferences`
- `firebase_core`
- `firebase_messaging`
- `intl`
- Code-generation tooling including `build_runner`, `drift_dev`, `freezed` and `json_serializable`

Existing implementation:

- Bootstrap and dependency scope:
  - [bootstrap.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/bootstrap.dart)
  - [app_providers.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/app/app_providers.dart)
- App entry:
  - [main.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/main.dart)
- Theme foundation:
  - [safra_colors.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/core/theme/safra_colors.dart)
  - [safra_typography.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/core/theme/safra_typography.dart)
  - [safra_spacing.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/core/theme/safra_spacing.dart)
  - [safra_shapes.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/core/theme/safra_shapes.dart)
  - [safra_theme.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/core/theme/safra_theme.dart)
- Centralized router:
  - [app_router.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/app/app_router.dart)
- Traveler shell:
  - [app.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/app/app.dart)
- Auth session UX model:
  - [auth_session.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/features/auth/domain/auth_session.dart)
  - [auth_providers.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/features/auth/presentation/auth_providers.dart)
- Prompt 04 model/repository foundation:
  - [safra_models.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/features/shared/domain/safra_models.dart)
  - [safra_dtos.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/features/shared/data/safra_dtos.dart)
  - [repositories.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/features/shared/domain/repositories.dart)
  - [fake_repositories.dart](C:/Users/LKTech/Desktop/Safra/mobile/lib/features/shared/data/fake_repositories.dart)

Already implemented:

- Riverpod dependency/provider foundation.
- `go_router` route table.
- Traveler/public/agency UX route separation.
- Traveler bottom navigation shell.
- Auth-session placeholder state.
- Domain models and fake repositories.
- Safra colors, typography, spacing, shapes and theme.
- Inter font assets.
- Basic boot, theme, routing, serialization and fake repository tests.

Still missing:

- Real authentication data flow.
- Secure token lifecycle.
- Dio API client and interceptors.
- Feature-first presentation screens.
- Real Riverpod feature notifiers/view models.
- Localization setup and ARB files.
- Drift database and DAOs.
- Offline synchronization.
- FCM initialization and notification handling.
- Actual backend integration.
- Reusable design-system components beyond the theme foundation.

Important implementation limitation:

- The current route guards are UX-only placeholder guards. They do not yet load authenticated account type from a backend session, which is consistent with the project rules but not production-ready.

---

## D. Database architecture audit

### Current status: **READY AS A BLUEPRINT / NOT READY AS AN IMPLEMENTATION**

The schema in [schema_mvp.sql](C:/Users/LKTech/Desktop/Safra/database/schema_mvp.sql) supports the required traveler concepts:

- Users and traveler profiles.
- Agency profiles and manual verification.
- User sessions and password reset tokens.
- Cloudinary-backed file metadata.
- Trips and trip media.
- Versioned registration forms and fields.
- Reservations.
- Reservation participants.
- Reservation answers and attached files.
- Reservation status history.
- Trip announcements.
- PostgreSQL notifications.
- FCM push devices.

The design correctly supports:

- One primary traveler plus companions.
- Pending, confirmed, rejected, waitlisted and cancelled reservation states.
- Append-only reservation status history.
- Dynamic form versions.
- Booking-level and participant-level answers.
- Private reservation file attachments.
- One-way announcements.
- PostgreSQL notifications independent of FCM delivery.
- Idempotent reservation submission.
- Transactional capacity checks using a trip-row lock.

The documented 18-table MVP boundary is preserved. No payment or post-MVP tables were found in the reviewed MVP schema.

Remaining implementation work:

- Convert the blueprint into Alembic migrations.
- Create SQLAlchemy models and repositories.
- Add database constraint and transaction tests.
- Implement authorization and ownership checks in FastAPI.
- Verify reservation concurrency and idempotency against disposable PostgreSQL.

---

## E. Figma inspection report

Figma access is confirmed for:

[Safra Figma file](https://www.figma.com/design/7H9t9hVPgnDox6qWJSZ59Z/Safra?node-id=302-864&t=CfPhXo1842Wj4eAg-4)

The requested frame `302:864` was inspected. It contains a horizontally arranged traveler design board with multiple 390px mobile frames.

Verified frame examples:

- `302:864` — design board/container.
- `257:1014` — `Stage A · Featured expeditions`.
- `257:1021` — Home header.
- `257:1032` — Expedition search.
- `258:819` — Featured trip card.
- `257:1069` — Traveler bottom navigation.
- `286:2721` — `V3 · 10 Additional Participants`.
- `286:2728` — Participants page header.
- `286:2735` — Add companions section.

The Explore design visibly includes:

- Departure wilaya selector.
- Safra logo.
- Search field.
- Featured trip cards.
- Trip title and agency identity.
- Verification text.
- DZD price and per-person label.
- Remaining-seat indicator.
- Bottom navigation with four sections.

The participant design visibly includes:

- Back navigation.
- Participants title.
- Add companions heading and explanation.
- Primary booker row.
- Participant metadata.
- Participant status/tag treatment.

Screenshot references found in [docs/design/traveler/](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/):

- [explore page .png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/explore%20page%20.png)
- [search results.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/search%20results.png)
- [filter page.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/filter%20page.png)
- [Trip Details.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/Trip%20Details.png)
- [Dynamic TRIP Registration Form.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/Dynamic%20TRIP%20Registration%20Form.png)
- [adding many participants.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/adding%20many%20participants.png)
- [Request Submitted.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/Request%20Submitted.png)
- [My Reservations.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/My%20Reservations.png)
- [Reservation Details.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/Reservation%20Details.png)
- [Waiting List Status.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/Waiting%20List%20Status.png)
- [trip annoucements.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/trip%20annoucements.png)
- [notifications page.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/notifications%20page.png)
- [profile and settings.png](C:/Users/LKTech/Desktop/Safra/docs/design/traveler/profile%20and%20settings.png)

The Figma board and screenshot directory cover the main traveler post-auth workflow. Authentication frames were not conclusively mapped to individual frame IDs during this audit and should be mapped before implementing those screens.

---

## F. Missing assets and design information

### Missing or incomplete

1. No confirmed frame-to-screenshot index exists in the repository.
2. Authentication screen frame IDs still need explicit mapping:
   - Welcome
   - Role selection
   - Sign in
   - Traveler registration
   - Password recovery
3. The repository has screenshots but no automated visual regression baseline.
4. No implemented reusable trip card, search field, filter chip, reservation status chip, notification row or form-field renderer.
5. No confirmed Figma Code Connect mappings were found in the mobile codebase.
6. No complete localization catalog exists.
7. No functional offline cache implementation exists.
8. No backend implementation exists to validate API behavior against the design flows.
9. The design documentation refers to paths such as `mobile/FLUTTER_GUIDE.md`, while the actual guide currently resides at [mobile/documents/FLUTTER_GUIDE.md](C:/Users/LKTech/Desktop/Safra/mobile/documents/FLUTTER_GUIDE.md). The same path discrepancy applies to several mobile documents.

### Design decision caution

The design contains concepts such as agency verification presentation and waiting-list information. These must remain within the approved decisions:

- Manual verification only.
- No paid verification badge system.
- No automatic six-hour waitlist offer timer unless explicitly approved.
- No payment or checkout workflow.

---

## G. Architectural problems and inconsistencies

1. **Backend source is absent**
   - Documentation describes a complete FastAPI target structure, but no `backend/app/` implementation was found.
   - Backend work cannot yet be validated at runtime.

2. **Firebase is configured but not initialized**
   - `firebase_options.dart` and dependencies exist.
   - Bootstrap does not call `Firebase.initializeApp`.
   - FCM behavior is therefore not verified.

3. **Figma/design documentation path mismatch**
   - Several instructions reference `mobile/FLUTTER_GUIDE.md`.
   - Actual files are under `mobile/documents/`.

4. **Router is currently placeholder-driven**
   - The route structure exists.
   - Most route destinations still render placeholders rather than approved screens.

5. **Auth state is local placeholder state**
   - The current session model supports UX testing only.
   - It is not connected to secure storage, refresh tokens or `/me`.

6. **Prompt 04 models are useful for UI development but not generated API clients**
   - Domain models, DTO wrappers and fake repositories now exist.
   - They are not yet connected to OpenAPI-generated or manually verified FastAPI schemas.

7. **No Drift implementation**
   - Drift is declared as a dependency, but no local database tables, DAOs or migrations exist.

8. **Secret-file hygiene requires attention**
   - The backend ignore rules correctly exclude service-account files.
   - The presence of a service-account path should be checked locally by the project owner and removed from the working tree if it is not intentionally managed through deployment secrets.

9. **Figma inspection board is very large**
   - The selected Figma container includes many horizontally arranged frames.
   - Screen implementation should use direct frame-specific design context rather than relying only on the board container.

---

## H. Readiness assessment

| Category | Status | Assessment |
|---|---|---|
| Flutter architecture | PARTIALLY READY | Foundation, routing, theme and model layers exist; feature screens and services are missing. |
| Backend architecture | NOT READY | Documentation exists, but no FastAPI application source was found. |
| Database architecture | READY AS BLUEPRINT | MVP schema supports the required traveler workflow; migrations and runtime tests are missing. |
| Neon configuration | PARTIALLY READY | Environment documentation exists; no backend connection implementation or verification. |
| Cloudinary configuration | PARTIALLY READY | Variables and architecture are documented; no adapter or endpoints. |
| Firebase/FCM configuration | PARTIALLY READY | Flutter configuration exists; initialization, permissions, tokens and handlers are missing. |
| Design system/assets | PARTIALLY READY | Theme tokens, Inter fonts, logos, trip images and screenshots exist. |
| Figma accessibility/design completeness | PARTIALLY READY | Figma is accessible and traveler designs are present; exact screen/frame index is incomplete. |
| Traveler navigation architecture | PARTIALLY READY | Central route table and shell exist; destinations are placeholders. |
| Offline architecture | PARTIALLY READY | Cache schema and rules are documented; Drift implementation is missing. |
| Mock-data readiness | READY | Typed models, DTOs and fake repositories exist with sample trip/reservation data. |

---

## I. Recommended implementation sequence

1. **Create a Figma screen index**
   - Map each traveler screenshot to its exact Figma frame ID.
   - Capture direct frame design context and verify dimensions/tokens.

2. **Complete the backend skeleton**
   - Create FastAPI application structure.
   - Add configuration, health endpoint, database session and error envelope.
   - Do not add unsupported MVP features.

3. **Convert database blueprint to migrations**
   - Implement Alembic migrations from [schema_mvp.sql](C:/Users/LKTech/Desktop/Safra/database/schema_mvp.sql).
   - Add constraint and transaction tests.

4. **Implement auth/session contract**
   - Backend auth endpoints.
   - Flutter Dio client, secure refresh-token storage and `/me` loading.
   - Replace placeholder auth session state.

5. **Implement traveler read-only discovery**
   - Explore.
   - Search results.
   - Filters.
   - Trip details.
   - Use fake repositories first, then switch to API repositories behind interfaces.

6. **Implement reservation flow**
   - Dynamic form.
   - Companions.
   - Request submission.
   - Reservation list/detail.
   - Withdrawal and waitlist screens.

7. **Implement communication screens**
   - Announcements.
   - PostgreSQL-backed notifications.
   - FCM registration and notification handling.

8. **Implement profile and settings**
   - Traveler profile.
   - Local language/theme preferences.
   - Logout and account-scoped cache clearing.

9. **Implement Drift read-only cache**
   - Cached trips.
   - Own reservations.
   - Authorized announcements.
   - Sync state and stale/offline presentation.

10. **Validate against Figma**
    - Widget tests.
    - Route tests.
    - API contract tests.
    - Targeted visual comparison for each traveler screen.

---

## J. Questions requiring approval

1. Should the documentation path references be standardized to `mobile/documents/...`, or should the files be moved to the paths used by the prompts?
2. Which exact Figma frame set should be treated as the canonical authentication flow?
3. Should Figma frame-specific screenshots be exported and added to a maintained screen-index document, or remain external references only?
4. Should Firebase initialization be included in the next mobile foundation slice, or only when FCM device registration is implemented?
5. Should the backend implementation begin with the health/configuration skeleton or with authentication and database models?
6. What provider should be selected for email/phone verification and password recovery before implementing those flows?
7. Should local reservation data use encrypted SQLite/SQLCipher before offline reservation details are enabled?

No repository files were modified during this audit.