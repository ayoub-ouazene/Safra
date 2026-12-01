# Safra Agency Frontend Implementation Report

**Date:** 2026-11-26  
**Scope:** Complete Agency Flutter frontend implementation and focused backend compatibility fix  
**Branch:** Current feature branch  
**Commits/pushes:** None

## Summary

Implemented a functional Agency frontend using the existing Safra Flutter architecture, Riverpod, GoRouter, Dio, secure token storage, and the approved Safra design tokens.

The implementation goes beyond API models and repositories. It includes real screens, forms, navigation, mutation handling, loading/error/empty states, Cloudinary image upload integration, registration-form editing, reservation review, announcements, alerts, and agency profile editing.

The previous Agency foundation review findings were also addressed, including the reservation decision response mismatch, missing error-code preservation, incomplete navigation, inaccessible profile navigation, and missing reservation mutation states.

## Screens implemented

### Agency dashboard

- Agency Portal header
- Agency identity and verification status
- Published/draft/trip metrics
- Recent trips
- Recent reservation requests
- Profile and alerts quick actions
- Refresh behavior
- Loading, empty, and retryable error states

### Agency trips

- My Expeditions listing
- Search by trip title or destination
- Status filtering
- Published, draft, completed, and cancelled indicators
- Empty states
- Create-trip action
- GoRouter navigation to trip management

### Trip creation and editing

- Trip title
- Description
- Category selection from bundled catalog
- Departure Wilaya, city, and location
- Destination Wilaya, city, and location
- Price in DZD
- Capacity
- Start and end dates
- Duration
- Companion settings
- Maximum participants per reservation
- Schedule details
- Requirements
- Client-side validation
- Draft creation and draft editing through existing backend endpoints

### Trip management

- Trip summary and status
- Publish draft trip
- Cancel published trip with confirmation dialog
- Reservation requests
- Registration form builder
- Form preview
- Announcement composer
- Participants roster
- Waiting-list read view
- Trip media upload

### Reservations

- Request listing
- Search by reservation reference
- Status filtering
- Reservation status badges
- Reservation detail screen
- Participant details
- Status history mapping
- Confirm request
- Reject request
- Rejection reason dialog
- Per-reservation loading state
- Capacity-conflict and API error feedback
- Refresh after decisions

### Registration forms

- Load current/draft form
- Form title and instructions
- Add question field
- Edit question label
- Edit field type
- Edit answer scope
- Toggle required/optional
- Delete question
- Save draft form
- Traveler-facing preview

### Trip media

- Select a local image with `file_picker`
- JPEG, PNG, and WEBP support
- Upload progress
- Existing FastAPI presign flow
- Direct Cloudinary upload
- Existing FastAPI complete-upload flow
- Public trip-image behavior preserved
- Upload errors shown to the user

### Announcements

- Announcement title
- Announcement body
- Urgent flag
- Publish through existing endpoint
- Success and error feedback

### Alerts

- Agency notification list
- Read/unread presentation
- Mark notification as read
- Loading, empty, and retryable error states

### Agency profile/settings

- Agency identity summary
- Agency name editing
- Contact email editing
- Phone display
- Wilaya selection
- City
- Address
- Description
- Website URL
- Form validation
- Save/loading/success/error states

## Design references followed

The implementation followed the Agency screenshots in `docs/design/agency/`, including the following flows:

- Agency Portal dashboard
- My Expeditions
- New Expedition
- Manage Expedition
- Registration Form Builder
- Form Preview
- Requests list
- Reservation request detail
- Participants Roster
- Waiting List Queue
- Broadcast Announcement
- Agency Settings

Shared design patterns applied:

- Safra teal primary actions
- Sage and pale-yellow supporting surfaces
- Dark charcoal text
- Rounded cards and controls
- Compact metadata rows
- Status badges with text and color
- Chevrons for drill-down navigation
- Bottom navigation for Home, Trips, Alerts, and Profile
- Existing Inter typography and spacing tokens

MVP-only boundaries were preserved. The following screenshot concepts were not implemented as functional features because they are outside the approved MVP or unsupported by the backend:

- Functional subscriptions
- Agency team permissions
- Automated verification
- OCR/document verification
- Automatic waitlist assignment
- Payment or refund flows

## Foundation fixes

### Reservation response model

The backend decision endpoint returns the full reservation detail response with a nested `trip` object. Flutter now uses separate mappings:

- `AgencyReservation.fromListJson`
- `AgencyReservation.fromDetailJson`

The decision response now correctly reads `trip.id`, participants, status history, and `next_action`.

### API error preservation

`ApiException` now preserves:

- Human-readable message
- HTTP status code
- Backend error code
- Backend details
- Backend request ID

This allows the UI to distinguish errors such as capacity conflicts and reservation state conflicts.

### Session handling

The shared API client now supports:

- Secure access-token restoration
- Secure refresh-token storage
- Refresh-token reading
- Access-token refresh through `/auth/refresh`
- Refresh-session rotation
- Concurrent refresh coordination
- Session clearing after refresh failure
- Dio disposal through the shared provider

### Shared API provider

The API client provider was moved to the shared core network layer:

- `mobile/lib/core/network/api_client_provider.dart`

The Agency feature consumes this shared provider rather than creating a feature-specific competing client.

### Navigation

Agency screens now use GoRouter routes instead of the previous imperative `MaterialPageRoute` paths.

Added routes include:

- `/agency`
- `/agency/trips`
- `/agency/trips/new`
- `/agency/trips/:tripId`
- `/agency/trips/:tripId/edit`
- `/agency/trips/:tripId/requests`
- `/agency/reservations/:reservationId`
- `/agency/trips/:tripId/participants`
- `/agency/trips/:tripId/waiting-list`
- `/agency/trips/:tripId/form`
- `/agency/trips/:tripId/form/preview`
- `/agency/trips/:tripId/announcements`
- `/agency/trips/:tripId/media`
- `/agency/alerts`
- `/agency/profile`

### Profile and trip interactions

- Agency profile summary is now tappable.
- Dashboard trip cards are now tappable.
- Dashboard “View all” uses GoRouter.
- Bottom navigation connects the Agency Home, Trips, Alerts, and Profile sections.
- Profile form controllers initialize once rather than repopulating values on every build.

### Retry and mutation states

- Shared retryable error card added.
- Empty-state card added.
- Profile save state implemented.
- Announcement publish state implemented.
- Media upload state and progress implemented.
- Reservation decision state tracked per reservation.
- Decision controls are disabled while a request is active.

## Backend changes

One narrowly scoped backend compatibility change was made:

- [backend/app/modules/forms/schemas.py](C:/Ayyoub/Safra/backend/app/modules/forms/schemas.py)
  - Changed `FormResponse.id` from `UUID` to `UUID | None`.

Reason: the existing form service returns an empty draft response with `id: None` when no registration form has been saved yet. The schema now matches the existing service behavior and allows the Agency form builder to render an empty form state.

No database migrations were required.

No backend endpoint architecture was duplicated.

## API endpoints integrated

### Agency profile

- `GET /agency/me`
- `PATCH /agency/me`

### Trips

- `GET /agency/trips`
- `POST /agency/trips`
- `PATCH /agency/trips/{trip_id}`
- `POST /agency/trips/{trip_id}/publish`
- `POST /agency/trips/{trip_id}/cancel`

### Forms

- `GET /agency/trips/{trip_id}/registration-form`
- `PUT /agency/trips/{trip_id}/registration-form/draft`
- `POST /agency/trips/{trip_id}/registration-form/publish`

### Reservations

- `GET /agency/trips/{trip_id}/reservations`
- `GET /agency/reservations/{reservation_id}`
- `POST /agency/reservations/{reservation_id}/decision`
- `GET /agency/trips/{trip_id}/participants`
- `GET /agency/trips/{trip_id}/waiting-list`

### Announcements

- `GET /agency/trips/{trip_id}/announcements`
- `POST /agency/trips/{trip_id}/announcements`

### Files

- `POST /files/presign-upload`
- Direct Cloudinary upload using the returned authorization
- `POST /files/complete-upload`

### Notifications

- `GET /me/notifications`
- `PATCH /me/notifications/{notification_id}/read`

### Authentication/session support

- `POST /auth/refresh`

## Files created

### Core infrastructure

- [api_client_provider.dart](C:/Ayyoub/Safra/mobile/lib/core/network/api_client_provider.dart)
- [async_state_widgets.dart](C:/Ayyoub/Safra/mobile/lib/core/widgets/feedback/async_state_widgets.dart)

### Agency data and catalog support

- [agency_catalogs.dart](C:/Ayyoub/Safra/mobile/lib/features/agency/agency_catalogs.dart)

### Agency presentation

- [agency_pages.dart](C:/Ayyoub/Safra/mobile/lib/features/agency/presentation/agency_pages.dart)
- [agency_forms.dart](C:/Ayyoub/Safra/mobile/lib/features/agency/presentation/agency_forms.dart)
- [agency_widgets.dart](C:/Ayyoub/Safra/mobile/lib/features/agency/presentation/agency_widgets.dart)
- [agency_media_widgets.dart](C:/Ayyoub/Safra/mobile/lib/features/agency/presentation/agency_media_widgets.dart)

### Tests

- [agency_repository_test.dart](C:/Ayyoub/Safra/mobile/test/features/agency/agency_repository_test.dart)
- [agency_navigation_test.dart](C:/Ayyoub/Safra/mobile/test/features/agency/agency_navigation_test.dart)
- [agency_widget_test.dart](C:/Ayyoub/Safra/mobile/test/features/agency/agency_widget_test.dart)

## Files modified

- [backend/app/modules/forms/schemas.py](C:/Ayyoub/Safra/backend/app/modules/forms/schemas.py)
- [mobile/lib/app/app_router.dart](C:/Ayyoub/Safra/mobile/lib/app/app_router.dart)
- [mobile/lib/core/network/api_client.dart](C:/Ayyoub/Safra/mobile/lib/core/network/api_client.dart)
- [mobile/lib/core/security/token_storage.dart](C:/Ayyoub/Safra/mobile/lib/core/security/token_storage.dart)
- [mobile/lib/features/agency/agency_models.dart](C:/Ayyoub/Safra/mobile/lib/features/agency/agency_models.dart)
- [mobile/lib/features/agency/agency_repository.dart](C:/Ayyoub/Safra/mobile/lib/features/agency/agency_repository.dart)
- [mobile/lib/features/agency/agency_provider.dart](C:/Ayyoub/Safra/mobile/lib/features/agency/agency_provider.dart)
- [mobile/lib/features/agency/agency_pages.dart](C:/Ayyoub/Safra/mobile/lib/features/agency/agency_pages.dart)
- [mobile/pubspec.yaml](C:/Ayyoub/Safra/mobile/pubspec.yaml)
- [mobile/pubspec.lock](C:/Ayyoub/Safra/mobile/pubspec.lock)
- [agency_models_test.dart](C:/Ayyoub/Safra/mobile/test/features/agency/agency_models_test.dart)

## Dependencies added

- `file_picker: ^11.0.3`
- `uuid: ^4.6.0`

`file_picker` is used for trip cover image selection. `uuid` is used for upload idempotency keys.

## Tests added or updated

### Model tests

- Agency profile mapping
- Reservation list-item mapping
- Nested reservation decision/detail mapping
- Form mapping
- Announcement mapping

### Repository tests

- Reservation endpoint and status-filter integration
- Reservation decision payload and response mapping

### Navigation tests

- Agency route registration in GoRouter

### Widget tests

- Agency trips screen rendering
- Trip editor rendering

## Commands executed

```text
cd mobile
flutter pub get
```

Result: dependencies resolved successfully.

```text
dart format lib test
```

Result: formatting completed successfully.

```text
flutter analyze
```

Result:

```text
No issues found!
```

```text
flutter test
```

Result:

```text
11 tests passed.
```

An Android debug build was also attempted:

```text
flutter build apk --debug
```

The build could not start because Java is not configured in the environment:

```text
JAVA_HOME is not set and no 'java' command could be found in your PATH.
```

A focused backend test was attempted after the form schema compatibility change:

```text
python -m pytest tests/unit/test_forms_api.py
```

The configured Python environment does not have pytest installed:

```text
No module named pytest
```

Therefore, backend tests cannot be reported as passed.

## Scope protection and cleanup

- No commits were created.
- No push was performed.
- Traveler screens were not intentionally modified.
- Existing generated Flutter platform files were restored after dependency/build validation.
- Temporary OCR output (`eng.traineddata`) was removed.
- No database migration was added.
- No payment, subscription, marketplace, team-account, OCR, verification, or automatic waitlist functionality was introduced.

## Known limitations

1. Authentication UI and account-type route guards are not implemented because the existing application does not yet contain a complete authentication presentation layer.
2. Waiting-list support is read-only because the backend exposes no agency operation for “Offer Seat”. The screenshot action was not faked.
3. Trip media upload depends on configured Cloudinary credentials and a reachable Cloudinary service.
4. Localization keys are not yet available in the project, so Agency labels remain English literals.
5. The dashboard’s recent reservation section aggregates reservation lists across the agency’s first ten trips because the current backend has no dedicated dashboard-summary endpoint.
6. The screenshots show verified agencies and team access, but the MVP rules explicitly keep agencies unverified by default and exclude staff accounts.
7. The Android build still requires a Java/JDK installation and `JAVA_HOME` configuration.
8. Backend pytest/Ruff validation remains pending until those tools are installed in the configured backend environment.

## Final status

The Agency frontend is substantially implemented and the Flutter code passes formatting, static analysis, and tests. The main remaining environmental blockers are Java for Android builds and missing backend test tooling. The supported Agency API flows are connected without inventing unsupported backend operations.
