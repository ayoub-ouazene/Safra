# Safra Agency Foundation — Read-only Code Review

**Review date:** 2026-11-26  
**Scope:** Agency Flutter foundation implemented in the current working tree  
**Review type:** Read-only; no source files were modified during this review

## Reviewed areas

- Agency models, repository, providers, and pages
- Dio API client and secure token storage
- GoRouter integration
- Agency unit tests
- Existing backend Agency response schemas and routes
- `docs/API_CONTRACT.md`
- Impact on existing Traveler functionality

## Executive summary

The Agency foundation has a useful initial structure and connects several existing backend endpoints, but it is **not ready for a pull request in its current state**.

The main blocking issue is a response-model mismatch in the reservation decision flow. The backend decision endpoint returns the full `ReservationResponse`, while the Flutter repository parses that response as the smaller reservation list model. The backend operation may succeed, but Flutter will then fail while parsing the response, leaving the UI stale and providing no useful feedback.

The dashboard, profile editor, trip list, and reservation list are reasonable deferred-scope foundations. Authentication lifecycle, route guards, detailed trip management, form management, participant management, waiting-list management, and announcement composition are still incomplete and should remain explicitly deferred or be handled in follow-up work.

---

## Critical issues

### 1. Reservation decision responses use the wrong model

**Files:**

- `mobile/lib/features/agency/agency_repository.dart`
- `mobile/lib/features/agency/agency_models.dart`
- `backend/app/modules/reservations/schemas.py`

`AgencyRepository.decideReservation` parses the response with `AgencyReservation.fromJson`.

`AgencyReservation.fromJson` requires a top-level `trip_id` field. However, the backend decision endpoint returns `ReservationResponse`, whose trip identifier is nested under `trip.id` and whose response also contains participants, status history, and `next_action`.

The backend response shape is conceptually:

```json
{
  "id": "uuid",
  "reference_code": "SFR-0001",
  "status": "confirmed",
  "seat_count": 1,
  "submitted_at": "2026-11-26T10:00:00Z",
  "trip": {
    "id": "trip-1",
    "title": "Trip",
    "destination_wilaya_code": "16",
    "destination_city": "Algiers",
    "starts_at": "2026-12-01T08:00:00Z",
    "ends_at": "2026-12-01T18:00:00Z"
  },
  "participants": [],
  "status_history": [],
  "next_action": "..."
}
```

There is no top-level `trip_id` in that response.

**Impact:**

- Confirm or reject can succeed on the backend and then fail during Dart parsing.
- The provider invalidation after the decision is not reached.
- The reservation list can remain visibly stale.
- The user does not receive a success or failure message.
- The exception is raised from an async callback without a local error handler.

**Required action:**

Use a separate model for the backend reservation detail/decision response, or explicitly map `ReservationResponse.trip.id` into an Agency reservation detail model. Do not parse the decision response as `ReservationListItem`-shaped data.

### 2. Reservation decisions have no loading or error state

**File:** `mobile/lib/features/agency/agency_pages.dart`

The Confirm and Reject buttons call the repository directly. There is no per-reservation mutation state, `try/catch`, success message, error message, retry action, or temporary button disabling.

**Impact:**

Errors such as `INSUFFICIENT_CAPACITY`, `RESERVATION_STATE_CONFLICT`, authorization failures, and network failures are not presented clearly. Users can also tap a decision button repeatedly while the first request is still running.

**Required action:**

Add a mutation state keyed by reservation ID, disable the affected buttons while the request is pending, catch `ApiException`, and display a useful result. Preserve the backend error code so capacity and state conflicts can be handled consistently.

---

## Minor issues

### 1. Navigation is split between GoRouter and imperative routes

The application adds only `/agency` and `/agency/profile` to GoRouter, but the dashboard and trip list use `MaterialPageRoute` for further navigation.

This is inconsistent with the project architecture, which specifies centralized GoRouter navigation. It also prevents clean deep links and route-based state restoration for the trip list and reservation screens.

### 2. The profile route is not reachable from the dashboard

The Agency header displays a chevron, but the header is not tappable and there is no Profile button. The `/agency/profile` route exists, but a user cannot reach it through the visible Agency UI without manually entering the route.

### 3. Dashboard trip cards are not tappable

The full trip list navigates to reservations, but the first three trip cards shown on the dashboard are not wrapped in a navigation handler. Their chevron suggests navigation, but tapping them does nothing.

### 4. Profile controllers are initialized during `build`

`AgencyProfilePage` assigns values to its `TextEditingController`s inside the provider's `data` builder.

This can cause:

- Unexpected cursor or selection changes
- User-cleared values being repopulated after refresh
- Build-time mutation that is harder to reason about

Profile form initialization should occur once when the profile is first loaded, or be represented by notifier-managed form state.

### 5. API errors discard stable error codes and details

`ApiException` currently keeps only the message and HTTP status. The backend error envelope also provides a stable error code, details, and request ID.

Discarding the code makes it harder to handle errors such as:

- `INSUFFICIENT_CAPACITY`
- `RESERVATION_STATE_CONFLICT`
- `AUTH_REQUIRED`
- `FORBIDDEN`

The UI can show a general message, but cannot reliably make code-based decisions.

### 6. The shared API client provider is declared inside the Agency feature

`apiClientProvider` is declared in `agency_provider.dart`. The API client is shared infrastructure and should eventually live under a core provider/bootstrap layer so Auth, Traveler, Loading, and Agency features use one configured client and one token lifecycle.

This is not an immediate runtime failure, but it risks duplicate clients and inconsistent auth behavior as more features are added.

### 7. Agency UI text is hardcoded

Labels such as `Agency dashboard`, `Save changes`, `Confirm`, and `Reject` are embedded directly in widgets.

The Flutter instructions require localization keys and readiness for Arabic RTL and French. This can be deferred for a prototype, but it should be addressed before production readiness.

### 8. The default API URL is not device-friendly

The API client defaults to:

```text
http://localhost:8000/api/v1
```

On a physical device or Android emulator, `localhost` normally refers to the device/emulator rather than the development machine. The compile-time `SAFRA_API_BASE_URL` override exists, but the project does not yet show a complete environment/bootstrap setup that guarantees a usable device URL.

---

## API contract review

### Endpoint connections that match the contract

The following repository calls match the current backend routes and `docs/API_CONTRACT.md`:

- `GET /agency/me`
- `PATCH /agency/me`
- `GET /agency/trips`
- `GET /agency/trips/{trip_id}/reservations`
- `POST /agency/reservations/{reservation_id}/decision`

The reservation list mapping matches the backend `ReservationListItem` shape.

### Endpoint response mismatch

The decision endpoint is different from the list endpoint:

- List endpoint response: `ReservationListItem`
- Decision endpoint response: `ReservationResponse`

The Flutter repository currently treats both as the same `AgencyReservation` model. This is the main API integration bug.

---

## Secure token handling

### Correct aspects

- Tokens are stored with `flutter_secure_storage`.
- Tokens are not stored in `SharedPreferences`.
- The API client injects the access token through a Dio interceptor.
- The access token is restored lazily before the first request.
- `clearSession()` clears both access and refresh token values.
- No token values are logged or exposed in the Agency UI.

### Missing lifecycle functionality

The client stores a refresh token but does not expose a method to read it. There is no implementation for:

- Refreshing an expired access token through `/auth/refresh`
- Rotating refresh sessions
- Revoking the server session through `/auth/logout`
- Coordinating concurrent refresh requests
- Redirecting unauthenticated users through a session-aware router guard

This is incomplete session management rather than an unsafe storage choice. It becomes a production blocker once authenticated navigation and long-lived sessions are required.

---

## Riverpod and state-management review

### Positive aspects

- Repositories are accessed through providers rather than directly from API calls in the widgets.
- Profile, trips, and reservations use typed `FutureProvider`s.
- The reservation provider is parameterized by trip ID.
- Profile and trip refresh use provider invalidation.
- Loading, empty, and error rendering exists for the main read operations.

### Areas needing attention

- Mutations are performed directly from widgets instead of a notifier/view model.
- Profile saving has a local `_saving` flag, but reservation decisions do not have equivalent state.
- There is no mutation state keyed by reservation ID.
- The reservation provider accepts an optional status in the repository, but the provider does not expose status filtering.
- Dashboard refresh waits for trips but does not explicitly await profile refresh.
- Error cards do not provide retry actions.

The current approach is acceptable for an early read-only/read-mostly prototype, but a notifier-based mutation flow is preferable before expanding the feature.

---

## Navigation review

Current GoRouter routes:

- `/`
- `/agency`
- `/agency/profile`

Current gaps:

- No route for the Agency trip list
- No route for Agency trip reservations
- No route for reservation detail
- No route guards based on authenticated server account type
- No redirect for missing or expired sessions
- Some navigation uses `MaterialPageRoute` instead of GoRouter

The root Traveler route remains `/`, and the existing Welcome screen was not modified by the Agency implementation.

---

## Traveler functionality impact

No direct Traveler feature files were changed during the implementation reviewed here.

The existing Welcome page and root route remain intact. Agency routes were added alongside the root route rather than replacing it.

The backend continues to enforce Agency account type and ownership, so opening an Agency API request with a Traveler token should still be rejected by FastAPI. However, the Flutter router currently has no client-side account-type guard, so the navigation UX is incomplete.

The working tree also contains generated platform plugin changes under these locations:

- `mobile/windows/flutter/`
- `mobile/linux/flutter/`
- `mobile/macos/Flutter/`

Those generated changes are outside the Agency Dart implementation and should be reviewed separately before committing.

---

## Missing tests

The current Agency unit test file checks only two JSON mappings:

- Agency profile mapping
- Reservation list-item mapping

Recommended additional tests:

1. Map the actual backend reservation decision/detail response, including nested `trip.id`.
2. Verify repository endpoint paths and query parameters.
3. Verify confirm and reject request payloads.
4. Verify capacity-conflict error handling.
5. Verify Dio bearer-token injection.
6. Verify secure token save, read, and clear behavior.
7. Verify provider invalidation after profile updates and decisions.
8. Verify dashboard loading, empty, and error states.
9. Verify profile validation and save failures.
10. Verify navigation to profile, trips, and reservation review.
11. Verify repeated decision taps are blocked while a request is pending.

The missing decision-response test would have caught the highest-severity issue.

---

## Intentionally deferred functionality

The following items appear to be intentionally outside the approved focused foundation scope, not accidental bugs:

- Agency registration and login UI
- Session provider and route guards
- Refresh-token rotation and logout UI
- Trip creation and editing
- Trip publishing and cancellation UI
- Trip image/media upload
- Registration-form builder
- Detailed reservation participant and answer view
- Confirmed participant roster UI
- Waiting-list management UI
- Announcement composer
- Full Agency contact-field editing
- Localization keys and full Arabic/French support
- Offline Agency cache behavior

These can be delivered in follow-up work, provided the current scope is documented clearly in the PR.

---

## Verification performed

The following commands were run during the review:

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
3 tests passed
```

These checks passed, but they do not cover the reservation decision response path because no test currently exercises the backend `ReservationResponse` shape.

---

## PR readiness

**Status: Not ready for a PR in its current state.**

Before submitting, the foundation should at minimum:

1. Correct the reservation decision response model/mapping.
2. Add loading, success, and error handling for confirm/reject actions.
3. Add a test using the actual backend decision response shape.
4. Preserve backend error codes in the client exception model.
5. Decide whether authentication and route guards belong in this PR or in a prerequisite PR.
6. Replace or document imperative navigation where GoRouter routes are expected.
7. Review and remove unrelated generated platform changes before committing.

The larger Agency features listed as intentionally deferred do not have to block a narrowly scoped foundation PR. The reservation decision parsing bug and lack of mutation error handling do block it.
