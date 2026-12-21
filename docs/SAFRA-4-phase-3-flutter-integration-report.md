# SAFRA-4 · Phase 3 Flutter integration

Flutter now handles the three reservation conflicts introduced in Phase 2. When a traveler already has an active reservation, Review shows its status and opens the existing reservation from the server response. The draft stays available while the traveler views the reservation. [GitHub issue #31](https://github.com/ayoub-ouazene/Safra/issues/31) · [Phase 1 investigation](SAFRA-4-phase-1-investigation.md) · [Phase 2 implementation](SAFRA-4-phase-2-implementation.md)

## Implementation

- The reservation repository decodes the HTTP 409 error envelope. It recognizes `ACTIVE_RESERVATION_EXISTS`, `IDEMPOTENCY_KEY_CONFLICT` and `RESERVATION_STATE_CONFLICT` and keeps the existing error path for unrelated failures. A known conflict marks traveler reservation and trip data stale while keeping saved offline snapshots. Review also invalidates the relevant Riverpod list, trip and reservation detail providers. [Repository](../mobile/lib/data/repositories/reservations_repository.dart) · [API contract](API_CONTRACT.md#L61)
- A rapid second tap is ignored synchronously and the button stays disabled while the request is pending. The booking form owns the submission attempt through participant entry and Review. A retry with the same payload reuses its UUID, including when the traveler goes back a step and reopens Review. Changing the payload or opening a new booking draft creates a new UUID on the next explicit submission. The app never generates a fresh key as an automatic response to a 409 or a connection failure. [Booking form](../mobile/lib/features/booking_form/registration_form_page.dart) · [Participants](../mobile/lib/features/companions/participants_page.dart) · [Review](../mobile/lib/features/reservations/review_reservation_page.dart)
- A delayed success can refresh current data. It changes the current route only while Review is still the top route. If another page is covering Review, returning to it shows an explicit detail action. A replay for a later or terminal status opens Reservation Details so the traveler sees the actual status. [Review](../mobile/lib/features/reservations/review_reservation_page.dart)
- Trip Details uses the four active statuses explicitly. `pending_review`, `confirmed`, `waitlisted` and `cancellation_requested` all lead to the existing reservation. `rejected`, `cancelled_by_traveler` and `cancelled_by_agency` allow the normal booking action when the trip is published, seats are available and the backend can be reached. [Trip Details](../mobile/lib/features/trip_details/trip_details_page.dart) · [Reservation statuses](../mobile/lib/data/models/reservation_models.dart)

## Before and after

| Scenario | Phase 2 Flutter behavior | Phase 3 behavior |
| --- | --- | --- |
| A stale Review is submitted after another device books the same trip | The API rejects the new request and Review falls back to the server message. | Localized message, active status and an action to open the existing reservation. Trip and reservation data refresh. |
| A key is used on a different trip | Generic backend message. | Localized explanation with the reviewed answers still visible. The attempt cannot be submitted again from that Review screen. |
| Reservation state changes while submission is being resolved | Generic backend message. | Localized feedback with an explicit retry using the same UUID and payload. |
| Slow response, double-tap or timeout | One call per in-flight Review. A retry on that same screen keeps the key. | The in-flight guard stays in place. An unchanged draft can also reuse its key after leaving and reopening Review. A late response does not replace another route. |
| Rebook after rejection or completed cancellation | Trip Details allowed an eligible new booking. | Same eligibility with an explicit active-status set. A new draft uses a fresh key. |
| Multiple travelers in one reservation | The group and its individual answers submit together. | Same behavior. The widget test checks both travelers, per-person answer order, the file reference and the resulting seat count. |

## Screenshots

These are Flutter widget captures of the same stale-review conflict. They show the booking draft, pending-review status and the action to open the existing reservation. Arabic uses right-to-left layout.

| English | French | Arabic |
| --- | --- | --- |
| [![English conflict screen](safra-4/conflict-en.png)](safra-4/conflict-en.png) | [![French conflict screen](safra-4/conflict-fr.png)](safra-4/conflict-fr.png) | [![Arabic conflict screen in right-to-left layout](safra-4/conflict-ar.png)](safra-4/conflict-ar.png) |

## Verification

| Check | Result |
| --- | --- |
| Focused Flutter tests | 27 passed, including widget captures in English, French and Arabic. |
| Full Flutter suite | 309 passed with a loopback-only API base URL. |
| Flutter 3.50.2 analysis | Zero errors or warnings. The SDK reported 123 informational diagnostics. Analysis exited successfully with `--no-fatal-infos`. |
| Local Android API smoke | PostgreSQL 17.12 migrated to `20261220_0011` in Conda `cms`. Verified all three fixture logins, five published trips, active waitlist and cancellation conflicts, same-key replay and cross-trip key conflict over loopback HTTP. The test added no reservations and queued no push deliveries. |
| Local fixture script | Ruff passed. Seeding populated the disposable database and a repeat seed preserves test activity. |

Flutter tests covered the three 409 codes, active statuses, stale trip data, navigation to an existing reservation, terminal rebooking, double-tap, manual retry, network timeout, late navigation, group bookings, localization and enlarged text. The full Flutter suite ran with a loopback-only API base URL. Backend enforcement was unchanged from Phase 2.

## Physical Android test

The prepared cluster is at `backend/secrets/safra4-android/data`. PostgreSQL listens on `127.0.0.1:55449` when started and FastAPI uses `127.0.0.1:8005`. The fixture database is retained on disk. The verification servers were stopped after the smoke check. The fixture setup uses the existing password login flow. [Fixture launcher](../backend/scripts/safra4_android.py)

| Role | Email | Purpose |
| --- | --- | --- |
| Traveler | `safra4.amel@example.com` | Primary traveler with seeded history and open trips. Use the same account on two devices for the stale-review race. |
| Traveler | `safra4.yacine@example.com` | Independent traveler for same-trip bookings and group verification. |
| Agency | `safra4.agency@example.com` | Tassili Horizons, owner of all five test trips. |

The password for these three local fixtures is `Safra4-local-demo!`. Each trip has a published form with a required Meal preference answer for each participant. Djanet and the Tassili and Tikjda Weekend Hike start open for both travelers. For Amel, Oran Coast and Old Town starts rejected, Ghardaia and the M’Zab Valley starts with cancellation requested, and Bejaia Coast Trail starts waitlisted.

### Start the local services

1. Open PowerShell and start the prepared PostgreSQL cluster. Keep this terminal open. Use the directory containing your local PostgreSQL 17 binaries if the embedded path has moved.

   ~~~powershell
   $kit = 'C:\Ayyoub\Safra\backend\secrets\safra4-android'
   $pg = Join-Path $env:TEMP 'safra-phase1-pgtools\node_modules\@embedded-postgres\windows-x64\native\bin'
   & "$pg\postgres.exe" -D "$kit\data" -h 127.0.0.1 -p 55449
   ~~~

2. Open a second PowerShell terminal and start the isolated FastAPI server. The working directory is the Android kit so the application stays away from `backend/.env`. The seed command checks the local database and is safe to repeat.

   ~~~powershell
   $backend = 'C:\Ayyoub\Safra\backend'
   $conda = 'C:\Users\PC\miniconda3\Scripts\conda.exe'
   Set-Location -LiteralPath "$backend\secrets\safra4-android"
   $env:PYTHONPATH = $backend
   $env:DATABASE_URL = 'postgresql+psycopg://safra4_local@127.0.0.1:55449/safra4_android'
   $env:MIGRATION_DATABASE_URL = $env:DATABASE_URL
   $env:SECRET_KEY = 'safra4-android-local-only-7ae5-44bf-912a-f273cf'
   $env:BREVO_API_KEY = ''
   $env:FIREBASE_SERVICE_ACCOUNT_JSON = ''
   $env:CLOUDINARY_API_KEY = ''
   $env:CLOUDINARY_API_SECRET = ''
   $env:CLOUDINARY_CLOUD_NAME = ''
   & $conda run -n cms --no-capture-output python "$backend\scripts\safra4_android.py" seed
   & $conda run -n cms --no-capture-output python "$backend\scripts\safra4_android.py" serve
   ~~~

3. Connect a USB-debugging Android device. In a third terminal, check the local API, forward the device’s port, and run the workspace debug build. Repeat for a second device to exercise stale Review with two sessions. Use the serial shown by ADB and preserve any installation you need to keep.

   ~~~powershell
   Invoke-RestMethod http://127.0.0.1:8005/api/v1/health
   $adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
   & $adb devices
   $device = '<serial>'
   & $adb -s $device reverse tcp:8005 tcp:8005
   Set-Location -LiteralPath 'C:\Ayyoub\Safra\mobile'
   flutter run -d $device --debug --dart-define=SAFRA_API_URL=http://127.0.0.1:8005/api/v1
   ~~~

### Exercise the booking flows

1. **Same traveler on two devices.** Sign in as Amel on both devices and open Review for Djanet on each before submitting. Submit on the first device. On the second, tap Submit twice rapidly. Verify the conflict shows Pending review, opens the same reference code, and allows Back to return to the preserved Review. Return to Trip Details and verify it shows the existing reservation.
2. **Active statuses and rebooking.** Sign in as the agency on a second device and confirm the Djanet request. As Amel, verify Trip Details opens that confirmed reservation. Check Bejaia for the waitlisted state. On Ghardaia, confirm the cancellation-requested reservation still prevents rebooking. Approve cancellation from the agency account, return to the trip as Amel and verify eligible rebooking. Oran exercises a fresh request after rejection. The integration tests also cover `cancelled_by_agency` with a terminal fixture on a published trip.
3. **Companions and different travelers.** On Tikjda, submit from Amel with one companion and answer the form for both. Sign in as Yacine and submit separately for Tikjda. The agency should see two requests, with two participants on Amel’s request.
4. **Slow connection and Back.** Keep Review open while interrupting the local API or connection. Verify the draft is still visible after the failure and retry manually once the service returns. Leave Review while a submission is in flight and check that a late response does not open another screen.
5. **Languages and layout.** Repeat the stale-review conflict with fresh booking fixtures if needed. Check English, French and Arabic and increase Android’s font size. The Arabic action should remain reachable with right-to-left alignment.

Stop `flutter run` and remove each USB reverse mapping with `adb -s <serial> reverse --remove tcp:8005`. Stop FastAPI and PostgreSQL from their terminals. To stop PostgreSQL from a separate terminal, use `pg_ctl.exe -D "$kit\data" -m fast -w stop` from the same PostgreSQL bin directory. The fixture database is retained.

## Modified files

| Area | Files |
| --- | --- |
| Flutter submission and state | [Reservation repository](../mobile/lib/data/repositories/reservations_repository.dart), [reservation model](../mobile/lib/data/models/reservation_models.dart), [Review](../mobile/lib/features/reservations/review_reservation_page.dart), [booking form](../mobile/lib/features/booking_form/registration_form_page.dart), [participants](../mobile/lib/features/companions/participants_page.dart), [Trip Details](../mobile/lib/features/trip_details/trip_details_page.dart) |
| Localization | [English](../mobile/lib/l10n/app_en.arb), [French](../mobile/lib/l10n/app_fr.arb), [Arabic](../mobile/lib/l10n/app_ar.arb) and the generated [base](../mobile/lib/l10n/app_localizations.dart), [English](../mobile/lib/l10n/app_localizations_en.dart), [French](../mobile/lib/l10n/app_localizations_fr.dart) and [Arabic](../mobile/lib/l10n/app_localizations_ar.dart) bindings |
| Tests | [HTTP conflict parsing](../mobile/test/core/network/reservation_conflict_response_test.dart), [review and navigation](../mobile/test/features/reservation_conflict_test.dart), [trip eligibility](../mobile/test/features/trip_details_test.dart) |
| Android setup and evidence | [Fixture launcher](../backend/scripts/safra4_android.py) and the screenshots above |

## Remaining risks and limitations

- Physical Android testing is prepared and still pending. The screenshots come from the Flutter widget runner, with local fonts loaded for legible Arabic rendering. Cross-trip key reuse and the transient reservation state conflict are covered by HTTP-response tests because the normal UI does not offer a way to force those errors on a device.
- Draft answers and keys live in memory for the booking flow. Leaving the entire flow or restarting the process ends that draft. After an uncertain submission followed by an app restart, open My Reservations to check the outcome. PostgreSQL still enforces active uniqueness across devices and restarts.
- Trip and reservation refresh can fall back to saved data if connectivity fails. The offline mutation guard still applies and the backend decides eligibility when the traveler can submit online.
- Production rollout and historical reconciliation remain as described in Phase 2. Production Neon and Vercel were untouched, no real notifications were sent and the changes remain uncommitted and unpushed.
