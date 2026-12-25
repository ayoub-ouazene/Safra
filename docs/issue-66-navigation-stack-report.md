# Issue 66 — Back navigation in Traveler and Agency flows

Branch `fix/navigation-stack` · [GitHub issue #66](https://github.com/ayoub-ouazene/Safra/issues/66) · [PR #112](https://github.com/ayoub-ouazene/Safra/pull/112)

## Findings and fixes

Safra uses `GoRouter` for role pages, in-app links, and authentication redirects. The Traveler booking wizard adds ordinary Flutter routes above the trip details page. Agency tabs replace the current location, while trip management, billing, and editors are generally pushed above the page that opened them.

| Problem and root cause | Fix |
| --- | --- |
| Back could reopen the booking form while the submission was pending. When the response arrived after the review page had been left, the current-route guard skipped navigation and left the draft in the stack. The existing success cleanup also removed unrelated history down to the first Navigator route. | The review page handles Back through `PopScope` while the request is pending. Success removes the booking form, participants screen and review, using the originating trip route as the stopping point. The receipt and the reservation details opened from it both return to the trip. A failed request keeps the draft and allows the existing retry. |
| The trip details action for an existing reservation replaced the trip route, so Back skipped the page that opened the reservation. | The action pushes reservation details over the trip. |
| The shared app bar used a direct pop. Standalone routes could have an app-bar fallback while Android system Back had no parent route to pop. | The shared header uses `maybePop`, which honors route-level guards. On a standalone route with a configured fallback, both Back controls use that fallback. Guest Explore keeps its app-bar return to Welcome and PR #112 system exit guard. |
| Agency billing and trip management used fixed app-bar destinations and could discard the screen that opened them, including Alerts. The billing return handler checked the base URL, so it could push another billing page during checkout return. Agency profile editing replaced the profile route, and creating a draft replaced the entire stack. | Pushed pages return to their caller. The billing return handler checks the top route. Standalone billing and profile-edit links return to Profile, and standalone trip management returns to Trips. Draft creation replaces the completed editor with the trip preparation screen and keeps the caller beneath it. |
| Standalone check-in and ticket screens had no usable parent. The report page could send Back and Done to different destinations. A standalone Agency form preview without its in-memory snapshot opened a builder with an empty trip ID. | Check-in uses trip management or the restricted offline check-in list as its fallback. Tickets fall back to their reservation. The report exits through the same navigation path from Back and Done. A form preview without its snapshot redirects to the builder for the trip named in the link. |

Back before a booking is submitted still returns to its in-memory answers. The Agency logistics, registration form, and cover editors keep their existing unsaved-change prompts. Reservation idempotency keys, active-reservation checks, and backend uniqueness rules keep their existing behavior. The role redirects, tab routes, and root double-Back exit guard use their existing routing logic.

## Modified files

Paths below are relative to `mobile/`.

| Area | Files |
| --- | --- |
| Routing and shared Back | `lib/app/app_router.dart`, `lib/core/widgets/safra_page_header.dart`, `lib/features/explore/explore_page.dart` |
| Traveler booking and related screens | `lib/features/booking_form/registration_form_page.dart`, `lib/features/trip_details/trip_details_page.dart`, `lib/features/reservations/review_reservation_page.dart`, `lib/features/reservations/reservation_passes_page.dart`, `lib/features/reports/report_agency_page.dart` |
| Agency | `lib/features/agency/billing/billing_app_links.dart`, `lib/features/agency/billing/billing_page.dart`, `lib/features/agency/checkin/checkin_page.dart`, `lib/features/agency/presentation/agency_design.dart`, `lib/features/agency/presentation/agency_expedition_page.dart`, `lib/features/agency/presentation/agency_expedition_preview.dart`, `lib/features/agency/presentation/agency_pages.dart`, `lib/features/agency/presentation/agency_published_trip_page.dart` |
| Regression tests | `test/features/reservation_conflict_test.dart`, `test/features/agency/agency_navigation_test.dart`, `test/features/agency/agency_expedition_lifecycle_test.dart`, `test/features/agency/agency_profile_flow_test.dart` |

## Verification

- All nine focused Flutter tests passed. They cover app-bar and platform Back for solo and group bookings, the receipt and existing-reservation details, preserved drafts, repeated billing returns, Agency deep-link fallbacks, and draft creation and profile editing.
- The final full Flutter suite (`flutter test --no-pub -r expanded --concurrency=4`) reported **396 passed and 37 failed**. The same 37 cases failed when rerun against the starting revision `adadb2a` with the same host setup. The baseline failures include widget settling timeouts and existing UI expectations.
- `flutter analyze --no-pub --no-fatal-infos` exited successfully with zero errors, zero warnings, and 187 informational diagnostics, mostly Flutter SDK deprecations.
- Backend unit suite in Conda `cms` (`python -m pytest tests/unit -q --tb=short --basetemp .pytest_cache/issue-66-unit-verified`) passed all 404 tests. Four Firebase deprecation warnings were reported.

## Verification limits

The installed Flutter 3.50.2 and Dart 3.14.2 Windows toolchain stops at the `dartcv4` OCR build hook because it cannot find a Windows CMake and Visual Studio C++ toolchain. Widget verification used the installed Dart sources with only that hook omitted temporarily in the current checkout. Android Back was exercised through Flutter's platform Back handler in widget tests. Native Android behavior and the PostgreSQL integration suite were outside this run.

## Merge validation with PR #115

The branch already contained merge commit `92ecbc9`, with issue #66 at `6c017d0` and `origin/main` at `0ee1c3f`. Git showed no unmerged paths. The merge carried forward the Pro expiry campaign, migration, dashboard controls, and reminder routing. [PR #115](https://github.com/ayoub-ouazene/Safra/pull/115)

- `mobile/lib/features/reminders/reminder_host.dart` checks the visible GoRouter route before and after claiming a reminder. An editor or Billing page pushed over Profile can leave Profile in the base URL, which previously let an automatic prompt appear over the open screen.
- `mobile/lib/features/notifications/push_controller.dart` still opens Billing for a Pro expiry notification. If Billing is already the active route, it keeps the route underneath it so Back can return to the caller.
- `mobile/test/features/agency/agency_navigation_test.dart` now opens Billing from a Pro expiry alert in the inbox and verifies Back after a checkout return. `mobile/test/features/reminders/reminder_host_test.dart` covers the automatic prompt, suppression over the pushed editor and Billing, and Back to Profile after tapping Renew Pro.

- Post-merge Flutter regression runs passed all **54 tests** across reminders, push handling, reservation submission and idempotency, profile editing, draft editing, and app-bar and platform Back. The runs used the same temporary Windows OCR build-hook workaround described above.
- Post-merge `flutter analyze --no-pub --no-fatal-infos` exited successfully with zero errors, zero warnings, and 188 informational diagnostics.
- The post-merge backend unit suite in Conda `cms` passed all **416 tests**, including 12 Pro expiry cases. It reported four Firebase deprecation warnings. `alembic heads` returned `20261225_0027` as the sole migration head. The migration check covered the revision graph.

## Merge validation with PR #116

Merge commit `1266a69` already contained the price calculator from `origin/main` (`75a5579`) and the issue #66 integration fixes (`2cb5f3f`). Git showed no unmerged paths. [PR #116](https://github.com/ayoub-ouazene/Safra/pull/116)

- `mobile/lib/features/agency/pricing/pricing_page.dart` now handles Android Back on a standalone calculator link and routes the access-error Back button through the same exit logic as the app bar. A completed Pro access check opens the seeded draft only while the calculator is the current route.
- `mobile/test/features/agency/pricing_navigation_test.dart` covers the standalone fallback, the discard prompt, returning to the calculator from a seeded draft, the access-error Back action, and a delayed access result after another page opens.
- The two pricing Flutter test files passed all **11 tests** in the existing checkout using the temporary Windows OCR build-hook workaround described above.
- The two pricing backend test files passed all **25 tests** in Conda `cms`. Pytest reported one warning for its local cache write.
