# Safra Flutter MVP Development Guide

## 1. Goal and scope

This guide focuses on the **traveler side of the MVP**, which is the user's current development responsibility. Agency-side screens and APIs must still exist where needed to support trip publication, dynamic registration forms, reservation review, announcements and notifications, but do not let future-version designs leak into the traveler MVP.

### Traveler screens visible in the design PDF

The single-page design board includes:

1. Welcome / landing.
2. Role selection (traveler or agency).
3. Sign in.
4. Traveler account registration.
5. Password recovery (delivery channel pending).
6. Home / Explore with departure wilaya, search, category chips and trip cards.
7. Search results.
8. Filters: departure, duration, category and price; availability sorting/filtering shown.
9. Trip details with agency, price, remaining places, included services and schedule.
10. Add companions.
11. Dynamic trip registration form with agency instructions, document/file fields and validation.
12. Review/submit reservation request.
13. My Reservations with status tabs/filters.
14. Reservation details.
15. Withdraw reservation confirmation.
16. Waiting-list status/detail.
17. Trip announcements (broadcast-only).
18. Notifications.
19. Traveler profile and language settings.
20. Offline informational states and cached trip/reservation access.

Do not build the post-MVP payment, QR/check-in, trip-memory, marketplace, itinerary, price calculator, subscription, advanced analytics, promotions or verification-document screens as functional MVP features.

## 2. Recommended packages

Check current stable versions on pub.dev before adding to `pubspec.yaml`; do not blindly copy old version pins.

| Need | Suggested package | Notes |
|---|---|---|
| State management | `flutter_bloc` | Cubits own feature state and receive repositories through dependency injection |
| Routing | `go_router` | Typed/centralized route config, auth redirects |
| HTTP | `dio` | Interceptors, refresh-token handling, cancellation, typed errors |
| Local DB | `drift` + platform SQLite support | Type-safe SQLite, transactions and schema migrations |
| Local key/value prefs | `shared_preferences` | Language/theme/onboarding/local search preferences only |
| Secure token storage | `flutter_secure_storage` | Refresh token and device secrets |
| JSON models | `freezed` + `json_serializable` (optional) | Use if team benefits from immutable DTO/domain models |
| Localization | Flutter `gen_l10n` / `intl` | ARB files; prepare Arabic RTL and French |
| Push | `firebase_messaging` | Register device token with backend; notification tap routing |
| Image handling | Choose a maintained image cache package after review | Cache public trip images; do not cache private form documents by default |
| Forms | Flutter built-in form widgets or a carefully selected package | Dynamic field renderer should be owned by Safra, not locked to one fixed generated form |

Use packages only when they solve a real need. Avoid dependencies with overlapping state/routing/network responsibilities.

## 3. Feature-first folder structure

```text
mobile/
├── pubspec.yaml
├── analysis_options.yaml
├── assets/
│   ├── branding/
│   ├── images/
│   │   └── trips/
│   ├── icons/
│   └── data/
│       ├── trip_categories.json
│       ├── wilayas.json              # confirmed historical 58-entry catalog
│       └── catalog_version.json
├── lib/
│   ├── main.dart
│   ├── bootstrap.dart
│   ├── app/
│   │   ├── app.dart
│   │   ├── app_router.dart
│   │   ├── app_shell.dart
│   │   └── dependencies.dart
│   ├── core/
│   │   ├── config/
│   │   │   ├── app_config.dart
│   │   │   └── environment.dart
│   │   ├── constants/
│   │   ├── errors/
│   │   │   ├── app_exception.dart
│   │   │   └── error_mapper.dart
│   │   ├── localization/
│   │   ├── network/
│   │   │   ├── api_client.dart
│   │   │   ├── auth_interceptor.dart
│   │   │   └── connectivity_service.dart
│   │   ├── security/
│   │   ├── storage/
│   │   │   ├── local_database/
│   │   │   ├── secure_storage.dart
│   │   │   └── preferences_storage.dart
│   │   ├── theme/
│   │   │   ├── safra_colors.dart
│   │   │   ├── safra_typography.dart
│   │   │   ├── safra_spacing.dart
│   │   │   ├── safra_shapes.dart
│   │   │   └── safra_theme.dart
│   │   ├── utils/
│   │   └── widgets/
│   │       ├── buttons/
│   │       ├── fields/
│   │       ├── feedback/
│   │       ├── navigation/
│   │       ├── badges/
│   │       └── images/
│   └── features/
│       ├── auth/
│       │   ├── data/
│       │   ├── domain/
│       │   └── presentation/
│       ├── explore/
│       ├── search/
│       ├── trip_details/
│       ├── booking_form/
│       ├── companions/
│       ├── reservations/
│       ├── waitlist/
│       ├── announcements/
│       ├── notifications/
│       ├── profile/
│       └── agency/                  # only the agency pieces required in shared MVP app
├── test/
│   ├── core/
│   └── features/
└── integration_test/
```

For each feature, keep data/domain/presentation separation proportionate to complexity. A simple feature does not need dozens of boilerplate files.

## 4. Core folder: what to build first

### `core/theme/`

- `safra_colors.dart`: exact palette constants.
- `safra_typography.dart`: Inter text styles and hierarchy.
- `safra_spacing.dart`: spacing constants based on the 4/8 grid.
- `safra_shapes.dart`: radii and borders.
- `safra_theme.dart`: `ThemeData`, input decoration, buttons, app bars, navigation theme.

### `core/widgets/`

Create reusable controls from actual design needs:

- Primary/secondary/outline buttons.
- Validated text field and password field.
- Dropdown/select field and date field.
- File picker field with selected-file/removal/error states.
- Trip card and agency identity row.
- Price label and availability row.
- Reservation status chip (text + icon).
- Empty/loading/error/offline banners.
- Confirmation dialog/bottom sheet.
- Search field, filter chip, section header.
- Bottom navigation and app header.

Avoid creating a universal widget with dozens of unrelated boolean flags. Prefer small composable components and variants.

### `core/storage/`

- `preferences_storage.dart`: language, theme, onboarding flag, local search defaults.
- `secure_storage.dart`: refresh-token lifecycle.
- `local_database/`: Drift database, tables, DAOs, migrations.

### `core/network/`

Configure one Dio instance, base URL by environment, JSON parsing, request IDs, auth header, refresh-token serialization, timeout and retry policy. Do not retry unsafe POST requests automatically unless idempotency is supported.

## 5. Traveler feature boundaries

| Feature folder | Responsibility |
|---|---|
| `auth` | Signup/login/password reset/session lifecycle |
| `explore` | Home feed and currently published trips |
| `search` | Query/filter/sort state and search results |
| `trip_details` | Trip summary/detail, agency snippet, media |
| `booking_form` | Load/render exact published dynamic form version, validate and collect answers/files |
| `companions` | Add/edit/remove participants under trip's companion rules |
| `reservations` | Submit booking online, list own reservations, view detail, withdraw/cancel |
| `waitlist` | Queue status and position where API returns it |
| `announcements` | Read one-way updates for confirmed trips |
| `notifications` | In-app inbox, mark read, notification taps/deep links |
| `profile` | Traveler display/profile details and settings entry |

## 6. State management and data flow

`Widget -> Cubit -> Repository -> (Remote API + Local DAO)`

- Widgets render state and forward user intents.
- Cubits emit immutable states and call repositories. See `lib/app/dependencies.dart` for registration and `lib/core/state/load_cubit.dart` for refresh and account changes.
- Repositories decide local/remote read behavior and map DTOs to UI/domain models.
- Services perform HTTP/SQLite operations only.
- API DTOs must not be used directly as long-lived UI state if field naming/shape is unstable.
- Keep business rules such as capacity and authorization on server.

## 7. Navigation

Use a centralized route table. Proposed traveler routes:

- `/welcome`
- `/auth/role`
- `/auth/login`
- `/auth/register/traveler`
- `/auth/forgot-password`
- `/explore`
- `/search`
- `/trips/:tripId`
- `/trips/:tripId/book`
- `/trips/:tripId/book/companions`
- `/reservations`
- `/reservations/:reservationId`
- `/reservations/:reservationId/withdraw`
- `/waitlist/:reservationId`
- `/trips/:tripId/announcements`
- `/notifications`
- `/profile`

Route access must be driven by authenticated server account type. The app can hide agency screens for a traveler, but FastAPI still enforces all authorization.

## 8. Dynamic registration form renderer

Map server field types to typed Flutter field widgets:

- text -> text field
- textarea -> multiline text field
- number -> numeric input with server validation
- phone -> phone input
- email -> email input
- date -> date picker
- single_choice -> radio/dropdown depending on option count
- multiple_choice -> checkbox group
- file -> file picker with file count/size/type limits from schema

The renderer consumes a versioned form definition. Do not hardcode one agency's questions. Store booking-scoped answers separately from participant-scoped answers. The backend validates everything again.

## 9. Offline behavior

See `mobile/LOCAL_CACHE_SCHEMA.md`. Cache trip details, own reservation snapshots, and authorized announcements. No offline write queue for reservation/cancellation in MVP.

## 10. Testing

- Widget tests for design-system components and dynamic form fields.
- Unit tests for state and validation logic.
- Repository tests with fake API/local data sources.
- Integration tests for auth, trip discovery, booking submission, reservation detail and offline fallback.
- Test long Arabic/French strings and right-to-left layout readiness even if English is first.

## 11. Do not implement in traveler MVP

Payments/refunds, QR tickets/check-in, photo memories, marketplace, subscription purchase, premium generator, calculator, advanced analytics, promotions, automatic verification/OCR, local guides and international travel.
