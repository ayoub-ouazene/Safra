# Issue #68 · Published trip updates

Agency owners can edit upcoming published trips and notify affected travelers. Travelers can open the updated reservation or public trip from their inbox. The existing registration form, seat allocation, reservation history, and QR passes carry through the update. [GitHub issue #68](https://github.com/ayoub-ouazene/Safra/issues/68)

## Integration with trip memories

The merge combines the issue #68 commit `7cee5685c19fc69c297b52e5cbed49895573d8fa` with `origin/main` at `b42f46c780b936f0fe68af0f7ccd0b1b4a9bab99`, the merge commit for PR #89. Git reported one conflict in `mobile/lib/l10n/notification_copy.dart`. It now handles both the structured published-trip update and the trip memories announcement. The separate agency and traveler routes, inbox destinations, and push refresh targets are retained. Published-trip editing remains available before departure and the memories editor becomes available after the trip ends. Calendar, QR tickets, check-in, agency verification, ID scanning, and offline trip covers use their existing flows.

The merged English, French, and Arabic ARBs retain both sets of strings and placeholders. Flutter generated all four localization source files from those ARBs. The integration also adds a three-language memories inbox navigation test and coverage for both push cache targets. [Notification copy](../mobile/lib/l10n/notification_copy.dart) · [Widget tests](../mobile/test/features/trip_memories_integration_test.dart)

The existing disposable Android database upgraded in place from `20261222_0017` to `20261222_0018`, the current Alembic head. The fixture kept the Djanet itinerary, bookings, and QR passes and added **Tikjda Memories Fixture**, a completed trip with a confirmed Amel reservation. The fixture rejects a non-empty `GOOGLE_DRIVE_API_KEY` and the existing external service settings. No hosted database was used. PR #89's optional `GOOGLE_DRIVE_API_KEY` enables the Drive access check and gallery in a configured environment. Issue #68 itself requires no additional variables. [Trip memories migration](../backend/alembic/versions/20261222_0018_trip_memories.py) · [Fixture script](issue-68/fixture.py)

### Integration verification

| Check | Fresh `b42f46c` baseline | Integrated working tree |
| --- | --- | --- |
| Full backend on disposable PostgreSQL at `20261222_0018` | 348 passed, 28 failed, 2 skipped | 361 passed, the same 28 failed, 2 skipped |
| Focused backend for published updates and memories | | 24 passed, including all 13 published-trip cases and 11 memories cases |
| Full Windows Flutter Dart and widget suite | 353 passed, 17 failed | 372 passed, the same 17 failed |
| Focused Flutter for notifications, memories, Calendar, QR passes, check-in, covers and localization | | 60 passed, including four new integration cases |
| Disposable Android fixture API smoke | | Retained the edited Djanet itinerary and two active QR passes. Published, edited, and removed memories for the separate finished trip. Verified one inbox row, no-key gallery behavior, and both lifecycle gates. Cleared the smoke-test memories and notification for the next run. |

The backend failure lists match exactly. They include existing registration and SQLite timestamp assertions, the expected table list in the database test, and the reservation migration test that upgrades to `head` but still asserts `20261220_0011`. The production Cloudinary integration and the PostgreSQL parallel-form test were skipped under the local configuration. The backend runs used separate loopback test databases for main and the integrated tree. Google Drive, Cloudinary, Brevo, and FCM credentials were absent throughout.

The Flutter failure lists also match exactly. The ordinary latest-main Windows host test command reached the `dartcv4` native build hook and stopped because the Windows system CMake toolchain was unavailable. The comparison then ran both commits in temporary test exports with the same Dart package sources and the `dartcv4` hook omitted. SQLite's native assets remained enabled. The Android development build uses the untouched package configuration and the original OCR hook.

## Root cause and implementation

The branch `feature/s2-published-trip-updates` started clean at `fc6283f`, which matched GitHub `main` at verification time. The source already contained PR #86 for Google Calendar and PR #87 for ID scanning. The existing `PATCH /agency/trips/{trip_id}` routes through `TripService.update_draft()`, which accepts drafts only. Published logistics were read-only in Flutter, and the existing trip notifications covered cancellation and agency announcements.

- Added owner-authorized GET and PATCH at `/api/v1/agency/trips/{trip_id}/published-details`. GET returns the current trip, opaque `revision`, and `operations_locked` flag. PATCH requires `expected_revision` and accepts partial updates. The draft endpoint and published registration form use their existing routes. [API contract](API_CONTRACT.md)
- The allowlist covers the title, description, exact departure and return instants, departure and destination wilayas and cities, departure meeting point, and destination location description. Wilaya codes use the existing catalog. The server requires an offset, stores UTC, validates a future departure and ordered times, and recalculates the inclusive 1–365 calendar days in Algeria time. A same-instant return is permitted under the existing trip-duration rule.
- Pricing, currency, capacity, companions, participant limits, ownership, form versions, reservation answers and statuses, QR identities, and check-in history are outside the payload. Unexpected fields and explicit nulls return 422. Bookings in the existing status and capacity model remain valid after an update.
- The server accepts updates only while the trip is published and its departure is in the future. Departure also controls the existing reservation deadline. Once check-in has opened, the schedule and both locations are locked, even after check-in closes. Title and description remain available until departure. Cancelled, completed, archived, and departed trips are ineligible.
- PATCH takes the same trip row lock as booking creation, cancellation, and check-in. It checks the current revision under that lock and returns a conflict for a stale edit that would change data. It reads eligible recipients in one SQL snapshot without acquiring reservation-row locks. This avoids reversing the lock order used by reservation decisions. The trip, inbox rows, and queued device-delivery rows commit together. Retrying the same values is a no-op and creates no further notification.
- The Flutter expedition screen offers a dedicated **Edit trip details** action. The form uses the live server version, localized wilaya controls, Algeria date and time, a before-and-after review, and confirmation. Input survives a failed save. A conflict prompts the agency to reload, and successful saves refresh the expedition. An offline device cannot load or submit the editor and changes are never queued.

## Notifications, offline data, and Calendar

- Active reservation states are `pending_review`, `confirmed`, `waitlisted`, and `cancellation_requested`. The service selects distinct active traveler accounts. An active booker gets a reservation target. A verified, active linked companion gets a public trip target unless they also own an active reservation on that trip. Unlinked companions receive updates through their booker. Cancelled and rejected bookings, unrelated travelers, unverified linked companions, and agencies are excluded.
- Inbox notifications identify the trip and changed fields via `data_json.trip_title` and `data_json.changed_fields`. The linked resource shows the current values, including later edits. The inbox and editor render in English, French, and Arabic. Existing unread controls and agency notification preferences remain in use. An unavailable public trip uses the existing unavailable state. A cancelled or unavailable trip does not revive the booking or make Calendar eligible.
- Push dispatch starts after commit and uses the existing per-device FCM delivery and retries. In-app persistence and push delivery are separate outcomes. An FCM failure leaves the trip and inbox rows intact. The underlying device notification uses the existing English fallback. The inbox localizes the same update when opened.
- The agency save invalidates public trip listings and details, agency trips, reservation snapshots, and the waiting list. Push receipt and an online inbox tap refresh the relevant traveler trip and reservation collections. Existing user and role checks apply to saved data. An offline device may show the last synchronized details until it reconnects. Persistent cover files stay in their separate cache. [Offline synchronization](OFFLINE_SYNC.md)
- Reservations and QR passes still use the original IDs. Fresh reservation and pass reads include the revised trip information. Check-in continues to validate the live trip. Google Calendar keeps its existing confirmed, owner-authorized live read from PR #86. Newly opened templates use the latest title, exact UTC instants, and meeting point with the public Safra link. Already-saved Google Calendar events require any changes to be made in Calendar. No additional OAuth scopes or credentials are involved. Public trip URLs are unchanged and the website uses its existing cache policy.

## Modified files

| Area | Files |
| --- | --- |
| Trip API and transaction | [`router.py`](../backend/app/modules/trips/router.py), [`schemas.py`](../backend/app/modules/trips/schemas.py), [`published_updates.py`](../backend/app/modules/trips/published_updates.py) |
| Agency Flutter flow | [`app_router.dart`](../mobile/lib/app/app_router.dart), [`agency_models.dart`](../mobile/lib/features/agency/agency_models.dart), [`agency_repository.dart`](../mobile/lib/features/agency/agency_repository.dart), [`agency_expedition_page.dart`](../mobile/lib/features/agency/presentation/agency_expedition_page.dart), [`agency_published_trip_page.dart`](../mobile/lib/features/agency/presentation/agency_published_trip_page.dart) |
| Inbox and translations | [`notification_models.dart`](../mobile/lib/data/models/notification_models.dart), [`notifications_page.dart`](../mobile/lib/features/notifications/notifications_page.dart), [`push_controller.dart`](../mobile/lib/features/notifications/push_controller.dart), [`notification_copy.dart`](../mobile/lib/l10n/notification_copy.dart), [`l10n.dart`](../mobile/lib/l10n/l10n.dart), the English, French, and Arabic ARBs and generated localizations |
| Automated verification | [`test_published_trip_updates_postgres.py`](../backend/tests/integration/test_published_trip_updates_postgres.py), [`agency_expedition_lifecycle_test.dart`](../mobile/test/features/agency/agency_expedition_lifecycle_test.dart), [`reservation_calendar_action_test.dart`](../mobile/test/features/reservation_calendar_action_test.dart) |
| Documentation and device fixture | [`API_CONTRACT.md`](API_CONTRACT.md), [`OFFLINE_SYNC.md`](OFFLINE_SYNC.md), [`fixture.py`](issue-68/fixture.py), this report |

## Original issue #68 verification

| Check | Baseline at `fc6283f` | With issue #68 |
| --- | --- | --- |
| Full backend with local PostgreSQL and explicit pytest temp directory | 336 passed, 28 failed, 3 skipped in the snapshot. The single snapshot-only failure passed when rerun with the tracked website association file present. | 350 passed, 27 failed, 3 skipped. All 27 failures also occurred on the baseline. |
| Focused PostgreSQL integration | | 35 passed, 1 skipped. The skipped test requires a separate reservation migration-test database. Includes all 13 new cases and the SAFRA-4 regression tests. |
| Full Flutter Dart and widget suite | 353 passed, 17 failed | 368 passed, the same 17 failed |
| Focused new Flutter widget tests | | 15 passed across the published editor, notification navigation and refresh, and Calendar template generation |
| Focused Flutter regression tests | | 64 passed, including persistent offline covers, QR passes, check-in, notification behavior, Calendar and localization |
| Flutter analysis | 160 informational diagnostics, no errors or warnings | Passed with `--no-fatal-infos`. 161 informational diagnostics, no errors or warnings. The additional diagnostic is the Flutter SDK's `material.dart` deprecation notice on the new screen. |
| Ruff `check` over `backend/app` and `backend/tests` | 256 findings | 255 findings. The new backend module, tests and device fixture pass both targeted Ruff checks and formatting. |
| Loopback API smoke | | Eight local logins, authorization isolation, one schedule and meeting-point edit, four eligible inbox rows, two excluded travelers, an identical retry and two stable QR passes. Zero push delivery rows. |

The unchanged backend failures include legacy schema or publication expectations, an agency registration assertion, and SQLite fixtures comparing naive timestamps with aware UTC timestamps. The original Flutter expedition assertion fails before reaching the action count because the agency-verification reminder intercepts the publish tap. An isolated baseline probe using a verified agency fixture reached the original assertion and reproduced **7 expected, 9 rendered**. The tracked assertion and its original fixture stayed as written.

The standard Windows Flutter run could resolve the locked OCR source packages after repairing the local package configuration, but the merged `dartcv4` hook required a system CMake and Windows C++ toolchain. For the comparable host runs, only that unavailable native build hook was omitted through a temporary `package_config.json` entry pointing to the same installed `dartcv4` Dart sources. SQLite native assets still built normally. The package configuration was restored afterward. Android still uses the normal dependency and build workflow. The workaround verifies Dart and widget behavior and leaves native OCR packaging for an Android build.

The test commands below use the existing Flutter SDK and `cms` Python. Backend commands ran with `PYTHONPATH` pointing to the selected backend, blank external provider configuration, and fixture databases on `127.0.0.1:55468`. The `DATABASE_URL` and `SAFRA_RESERVATION_TEST_POSTGRES_URL` database was `safra_reservation_test_api_issue68`. OTP and password reset used `safra_otp_test_issue68` and `safra_reset_test_issue68` via their existing test environment variables. The baseline used the same commands and test settings in a temporary export of `fc6283f`.

```powershell
# From the isolated backend fixture directory, with the loopback test settings
$kit = 'C:\Ayyoub\Safra\backend\secrets\issue-68-android'
$backend = 'C:\Ayyoub\Safra\backend'
$python = 'C:\Users\PC\miniconda3\envs\cms\python.exe'
$env:PYTEST_ADDOPTS = '-p no:cacheprovider'
& $python -m pytest "$backend\tests" --basetemp "$kit\pytest-full-final" -q --tb=short
& $python -m pytest "$backend\tests\integration\test_published_trip_updates_postgres.py" "$backend\tests\integration\test_reservation_uniqueness_postgres.py" --basetemp "$kit\pytest-focused-final" -q --tb=short

# From the repository root
& $python -m ruff check backend/app backend/tests
& $python -m ruff check backend/app/modules/trips/published_updates.py backend/tests/integration/test_published_trip_updates_postgres.py docs/issue-68/fixture.py
& $python -m ruff format --check backend/app/modules/trips/published_updates.py backend/tests/integration/test_published_trip_updates_postgres.py docs/issue-68/fixture.py

# From mobile
flutter test --no-pub -r expanded
flutter test --no-pub -r expanded --name '^published details|^server failure retains|^rejects return before|^has no published editor|^offline published management|published editor and confirmation|trip update opens' test/features/agency/agency_expedition_lifecycle_test.dart test/features/reservation_calendar_action_test.dart
flutter test --no-pub -r expanded test/features/reservation_calendar_action_test.dart test/features/announcements_notifications_test.dart test/features/offline_trip_covers_test.dart test/core/storage/trip_cover_cache_test.dart test/features/reservation_passes_test.dart test/features/push_account_transition_test.dart test/features/agency/checkin_page_test.dart test/l10n
flutter analyze --no-pub --no-fatal-infos
```

The backend has no configured static type-checking command. The PostgreSQL retry test substitutes an FCM sender while exercising persistence and delivery status. The Android fixture uses live local PostgreSQL and FastAPI for the smoke check. Both fixture services were stopped afterward and the database was retained.

## Physical Android verification

The fixture is isolated at `C:\Ayyoub\Safra\backend\secrets\issue-68-android`. PostgreSQL 17 uses local port `55468` and database `safra68_android`. FastAPI uses loopback port `8068`. The fixture uses Alembic head `20261222_0018` and disables Drive API access, external email, Firebase push delivery, and Cloudinary uploads. It contains test identities and data only.

| Role or reservation on Djanet and the Tassili | Email |
| --- | --- |
| Owning agency, Tassili Horizons | `safra4.agency@example.com` |
| Unrelated agency | `safra68.other-agency@example.com` |
| Amel, confirmed with a companion and two QR passes | `safra4.amel@example.com` |
| Yacine, confirmed | `safra4.yacine@example.com` |
| Nadia, pending | `safra68.pending@example.com` |
| Samir, waitlisted | `safra68.waitlisted@example.com` |
| Lina, rejected | `safra68.rejected@example.com` |
| Karim, unrelated traveler | `safra68.unrelated@example.com` |

Use `Safra4-local-demo!` for the fixture accounts. The local API smoke check changed Djanet's meeting point to **Central station - Platform 2** and departure to **09:30 Algeria time**. Its four eligible inboxes contain that update. Make a distinct change to identify the new notification during device testing.

### Start PostgreSQL

In one PowerShell terminal, run the existing PostgreSQL binaries. If the cluster directory was removed, initialize it with the same fixture username. Leave `postgres.exe` running.

```powershell
$kit = 'C:\Ayyoub\Safra\backend\secrets\issue-68-android'
$pg = Join-Path $env:TEMP 'safra-phase1-pgtools\node_modules\@embedded-postgres\windows-x64\native\bin'
if (!(Test-Path -LiteralPath "$kit\data\PG_VERSION")) {
    New-Item -ItemType Directory -Path $kit -Force | Out-Null
    & "$pg\initdb.exe" -D "$kit\data" -U safra68_local -A trust -E UTF8
}
& "$pg\postgres.exe" -D "$kit\data" -h 127.0.0.1 -p 55468
```

### Start FastAPI from Conda `cms`

In a second PowerShell terminal, use the exact loopback settings. Running `prepare` again preserves the fixture accounts, reservations, and current trip edits.

```powershell
$kit = 'C:\Ayyoub\Safra\backend\secrets\issue-68-android'
$fixture = 'C:\Ayyoub\Safra\docs\issue-68\fixture.py'
$conda = 'C:\Users\PC\miniconda3\Scripts\conda.exe'
Set-Location -LiteralPath $kit
$env:PYTHONPATH = 'C:\Ayyoub\Safra\backend'
$env:DATABASE_URL = 'postgresql+psycopg://safra68_local@127.0.0.1:55468/safra68_android'
$env:MIGRATION_DATABASE_URL = $env:DATABASE_URL
$env:SECRET_KEY = 'safra68-device-fixture-key-0123456789-abcdef'
$env:BREVO_API_KEY = ''
$env:FIREBASE_SERVICE_ACCOUNT_JSON = ''
$env:GOOGLE_APPLICATION_CREDENTIALS = ''
$env:GOOGLE_DRIVE_API_KEY = ''
$env:CLOUDINARY_CLOUD_NAME = ''
$env:CLOUDINARY_API_KEY = ''
$env:CLOUDINARY_API_SECRET = ''
& $conda run -n cms --no-capture-output python $fixture prepare
& $conda run -n cms --no-capture-output python $fixture serve
```

### Connect an authorized device and run Safra

Use a test Android device with USB debugging enabled and approve its prompt. Substitute the device serial. Android uses the ordinary development build, including the merged OCR dependencies.

```powershell
Invoke-RestMethod http://127.0.0.1:8068/api/v1/health
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
& $adb devices
$device = '<serial>'
& $adb -s $device reverse tcp:8068 tcp:8068
Set-Location -LiteralPath 'C:\Ayyoub\Safra\mobile'
flutter run -d $device --debug --dart-define=SAFRA_API_URL=http://127.0.0.1:8068/api/v1
```

1. Sign in as the owning agency. Open Djanet in Expeditions and select **Edit trip details**. Check the prefills and confirm that pricing, seat capacity, companions and forms are outside the editor. Try a return before departure, then choose valid times and a distinct meeting point. Review the changes, verify the notification warning, save, and check the displayed schedule and meeting point.
2. Sign in as Amel. Check for a new unread **Trip updated** notification. Open it, verify the updated details and confirmed status, and open the QR tickets. Check the Calendar template for the new time and meeting point. Google manages saving and reminders on its own review screen. Repeat the inbox check as Yacine, Nadia and Samir.
3. Check that Lina and Karim received no new trip update. Confirm that the unrelated agency cannot access the editor. Sign back in as the owner, review without changes, and check that the inbox notification count does not increase. Disable Wi-Fi and mobile data while keeping the USB connection and verify that Safra blocks the edit.
4. Repeat with English, French and Arabic and a larger Android system font. Verify RTL labels, scrolling with the keyboard, date and time pickers, and the confirmation. Open agency check-in last. Once it starts, confirm that dates and locations are locked while the title and description remain editable until departure.
5. As the owning agency, open **Tikjda Memories Fixture** and publish `https://drive.google.com/drive/folders/SafraFixtureOnly2026`. The test link uses the unchecked access state. As Amel, open the resulting inbox notification or the completed reservation's memories action. Confirm that the page shows the agency message and the gallery-unavailable guidance. Leave the external Drive button unopened for this synthetic link. As Karim, confirm the completed trip's memories are unavailable.

Stop the debug run, remove the reverse mapping with `& $adb -s $device reverse --remove tcp:8068`, and stop FastAPI with Ctrl+C. Stop PostgreSQL with `& "$pg\pg_ctl.exe" -D "$kit\data" -m fast -w stop` to retain the data. To reset only the Android fixture, leave local PostgreSQL running, stop FastAPI, and use the `cms` connection below. Rerun `prepare` afterward.

```powershell
& $conda run -n cms python -c "import psycopg; db = psycopg.connect('postgresql://safra68_local@127.0.0.1:55468/postgres', autocommit=True); db.execute('DROP DATABASE IF EXISTS safra68_android WITH (FORCE)'); db.close()"
& $conda run -n cms --no-capture-output python $fixture prepare
```

## Original issue #68 production rollout

| Requirement | Result |
| --- | --- |
| Neon migration | **No.** The existing trip timestamp, notification, and push-delivery tables support the feature. |
| Vercel backend redeployment | **Yes.** Deploy FastAPI to expose the two additive endpoints. The website can continue using its existing read contract. |
| New environment variables | **No.** The feature reuses the existing database, notification and Firebase configuration. |
| New signed Android APK | **Yes.** The published-trip editor, localized inbox and refresh behavior are included in a new mobile build. |

## Remaining limitations

- Physical Android verification is ready to run. ADB saw no attached device during this work. No on-device keyboard, Google account, or live FCM verification took place.
- Offline clients can display stale data until their next successful refresh. Android and iOS system push previews use the existing English fallback while the Safra inbox localizes the notification.
- Existing Calendar events are managed in Google Calendar. The trip's public website may reflect changes after its existing cache revalidates.

## Original issue #68 working tree

`feature/s2-published-trip-updates` has 22 modified tracked files and five new files, with an empty index. Both `git diff --check` and `git diff --cached --check` passed. Flutter's incidental plugin registrations and dependency resolution changes were excluded. The branch was left local with no commit, push, merge, deployment, PR, or APK publication.
