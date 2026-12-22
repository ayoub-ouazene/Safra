# SAFRA-29 · Add confirmed trips to Google Calendar

## Implementation

**Add to Google Calendar** appears alongside tickets, announcements, and cancellation on the traveler's confirmed reservation details. Safra checks the reservation again through the existing owner-authorized API endpoint when the traveler taps the action. Offline, server-unavailable, and startup connectivity states disable the action with localized guidance. A stale confirmation, failed live read, or account switch during verification prevents the launch. The action is available in English, French, and Arabic. [GitHub issue #62](https://github.com/ayoub-ouazene/Safra/issues/62)

Safra opens an encoded Google Calendar HTTPS template in the operating system's external handler. On Flutter web, the launcher targets the current tab because a browser can block a new tab after the asynchronous eligibility check. Google Calendar handles its own sign-in. Travelers can review, edit, and save the event and set reminders there. Opening the URL reports no event creation in Safra. [Google Calendar template format](https://support.google.com/calendar/thread/81344786/how-do-i-generate-add-to-calendar-link-from-our-own-website?hl=en) · [Flutter URL launcher](https://pub.dev/packages/url_launcher/versions/6.3.3) · [Web launcher behavior](https://pub.dev/documentation/url_launcher_web/latest/)

### Event data and privacy

- Title, departure, return, and meeting point come from the freshly loaded trip summary. The location joins the available departure city and meeting-point description. An empty location is omitted.
- Offset-bearing API timestamps are converted to UTC, preserving the departure and return instants across locales and multi-day trips. The template includes `Africa/Algiers` as the event time zone. Missing dates, invalid dates, and ranges without a positive duration prevent launch. Calendar parameter names and timestamps stay independent of the UI locale.
- The description uses localized text and the existing public `tripShareUrl(tripId)`. That path matches the public Next.js trip route. The template receives only public trip information. The reservation identity, passenger names, contacts, answer data, attachments, ticket codes, and tokens stay inside Safra.
- Email/password and Google sign-in both lead to Safra's existing authenticated traveler state. The feature uses the same traveler endpoint for both and adds no Calendar account access, API credentials, OAuth scopes, or device calendar permissions.

A read-only HTTPS check returned HTTP 200 for the Google template endpoint and the public Safra trip listing. In-app link routing is covered by the existing trip-sharing tests. [Safra public trips](https://safra-travel-dz.vercel.app/trips) · [Public trip route](../web/app/trips/%5BtripId%5D/page.js)

## Branch and dependencies

The starting revision was `403c114` on `fix/offline-trip-images`. GitHub confirmed that the remote branch had the identical revision and that remote `main` was still `a14b972`, the branch's base. No teammate commits required integration at verification time. Issue #67's code and tests remain part of the branch.

The direct dependency is `url_launcher 6.3.3`. Offline resolution added its Android, iOS, and macOS implementations. The existing Linux and Windows implementations were already in the lockfile. Flutter registered the macOS implementation and kept the existing unrelated local registrant, lockfile, and generated localization changes. Flutter's minimum Android SDK is 24, matching the launcher's requirement.

| Area | Files |
| --- | --- |
| Calendar | [Template builder](../mobile/lib/features/reservations/google_calendar_event.dart), [action and launcher](../mobile/lib/features/reservations/reservation_calendar_action.dart), [details screen](../mobile/lib/features/reservations/reservation_details_page.dart), [live reservation read](../mobile/lib/data/repositories/reservations_repository.dart) |
| Localization | [English ARB](../mobile/lib/l10n/app_en.arb), [French ARB](../mobile/lib/l10n/app_fr.arb), [Arabic ARB](../mobile/lib/l10n/app_ar.arb), and generated `app_localizations*.dart` |
| Dependency | [Flutter manifest](../mobile/pubspec.yaml), [lockfile](../mobile/pubspec.lock), [macOS registration](../mobile/macos/Flutter/GeneratedPluginRegistrant.swift) |
| Tests and device kit | [Calendar URL tests](../mobile/test/features/google_calendar_event_test.dart), [reservation widget tests](../mobile/test/features/reservation_calendar_action_test.dart), [isolated Android fixtures](issue-62/fixture.py) |

## Verification

| Check | Result |
| --- | --- |
| Baseline full Flutter suite | 343 passed, 1 failed. The expedition-management test expected seven action rows and rendered nine. [Existing assertion](../mobile/test/features/agency/agency_expedition_lifecycle_test.dart#L312) |
| Focused Flutter suite | 111 passed. Includes the 26 new Calendar tests and regressions for offline covers, registration, reservation uniqueness, tickets, check-in, sharing, sign-in, and profiles. |
| Full Flutter suite | 369 passed. The single failure was the same expedition action-count assertion as on the baseline. |
| Flutter 3.50.2 analysis | Passed with `--no-fatal-infos`. Zero errors and warnings, with 146 informational diagnostics. |
| Local fixture smoke test | Passed three logins, all six reservation statuses, traveler ownership checks, UTC departure and return times, the meeting point, an active QR pass, two distinct covers, and zero push deliveries. |
| Physical Android verification | Passed, as reported by the requester after the implementation checks. |
| Screenshot cleanup | All tracked application and website assets are present. Repository Markdown has no broken local image links. |

The Flutter tests use a fake Calendar launcher. They verify the public event data, time zones and encoding, status and role gates, unavailable connections, stale confirmations, account changes, repeated taps, localized errors, and enlarged text. They exercise the existing ticket, sharing, and offline reservation flows without creating calendar entries.

## Physical Android verification

The disposable fixture uses PostgreSQL 17 on `127.0.0.1:55462` and FastAPI on `127.0.0.1:8062`. Its data is stored under `backend/secrets/issue-62-android/data` at the existing Alembic head `20261221_0013`. Email, push delivery, and external uploads are disabled server-side. The fixture serves two local covers through the existing issue #67 test route. Both services were stopped after the smoke check.

| Account | Email |
| --- | --- |
| Amel, traveler | `safra4.amel@example.com` |
| Yacine, second traveler | `safra4.yacine@example.com` |
| Tassili Horizons, agency | `safra4.agency@example.com` |

All three local accounts use the fixture password `Safra4-local-demo!`. Amel has a confirmed multi-day Djanet trip departing at **08:30** Algeria time and ending at **18:00** two days later. The Calendar location is **Algiers · Gare routière d’Alger — entrée principale**. Tikjda is pending, Bejaia is waitlisted, an Oran reservation is cancelled, and Ghardaia is cancellation-requested. The confirmed reservation also has a QR ticket.

### Start PostgreSQL

In a PowerShell terminal, leave the database process running. Point `$pg` at your PostgreSQL 17 binaries if the embedded tools have moved.

```powershell
$kit = 'C:\Ayyoub\Safra\backend\secrets\issue-62-android'
$pg = Join-Path $env:TEMP 'safra-phase1-pgtools\node_modules\@embedded-postgres\windows-x64\native\bin'
& "$pg\postgres.exe" -D "$kit\data" -h 127.0.0.1 -p 55462
```

### Start FastAPI and the local images

Use a second terminal and the existing Conda `cms` environment. `prepare` is safe to repeat and keeps existing fixture reservations.

```powershell
$kit = 'C:\Ayyoub\Safra\backend\secrets\issue-62-android'
$fixture = 'C:\Ayyoub\Safra\docs\issue-62\fixture.py'
$conda = 'C:\Users\PC\miniconda3\Scripts\conda.exe'
Set-Location -LiteralPath $kit
$env:PYTHONPATH = 'C:\Ayyoub\Safra\backend'
$env:DATABASE_URL = 'postgresql+psycopg://safra62_local@127.0.0.1:55462/safra62_android'
$env:MIGRATION_DATABASE_URL = $env:DATABASE_URL
$env:SECRET_KEY = 'safra62-calendar-disposable-device-fixture'
$env:ACCESS_TOKEN_EXPIRE_MINUTES = '120'
$env:BREVO_API_KEY = ''
$env:FIREBASE_SERVICE_ACCOUNT_JSON = ''
$env:CLOUDINARY_CLOUD_NAME = ''
$env:CLOUDINARY_API_KEY = ''
$env:CLOUDINARY_API_SECRET = ''
& $conda run -n cms --no-capture-output python $fixture prepare
& $conda run -n cms --no-capture-output python $fixture serve | Tee-Object -FilePath "$kit\device-api.log"
```

### Run Safra over USB

Use a test device where it is safe to install a debug build with app ID `com.safra.app`. Connect with USB debugging enabled and substitute the device serial reported by ADB.

```powershell
Invoke-RestMethod http://127.0.0.1:8062/api/v1/health
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
& $adb devices
$device = '<serial>'
& $adb -s $device reverse tcp:8062 tcp:8062
Set-Location -LiteralPath 'C:\Ayyoub\Safra\mobile'
flutter run -d $device --debug --dart-define=SAFRA_API_URL=http://127.0.0.1:8062/api/v1
```

### Exercise the traveler flow

1. Sign in as Amel. In My Reservations, open the confirmed Djanet booking and tap **Add to Google Calendar**. If Google prompts for a sign-in, use your own test Calendar account. Inspect the event review page and confirm the title, both times, and the full meeting point. A device in a different time zone may display equivalent local times.
2. Check the event description's Safra link. It should follow the public `https://safra-travel-dz.vercel.app/trips/<trip id>` pattern. The local-only trip ID is absent from production, so the website may show the existing unavailable-trip page. Save the event manually only if you want to verify Google Calendar reminders.
3. Open the pending Tikjda, waitlisted Bejaia, cancelled Oran and cancellation-requested Ghardaia reservations. The Calendar action should be absent. Return to Djanet, switch off Wi-Fi and mobile data, and check that the Calendar button is disabled with guidance.
4. Repeat the Djanet check with French and Arabic and increase the Android font size. The Arabic action and guidance should flow right to left, and the Calendar event should preserve both times and the meeting-point text.
5. Reconnect and load Djanet and Tikjda covers in Explore. Go offline, keep the USB reverse mapping, force-stop Safra, and reopen it from the launcher within the local token lifetime. Both covers should still appear. Run the request count before and after the offline read. It should stay the same.

   ```powershell
   $log = 'C:\Ayyoub\Safra\backend\secrets\issue-62-android\device-api.log'
   @(Select-String -LiteralPath $log -Pattern '^safra62-cover GET ').Count
   ```

Stop the debug run, remove the reverse mapping with `& $adb -s $device reverse --remove tcp:8062`, and stop both services. The isolated database remains available for another session.

## Remaining limitations and rollout

- Version one **does not automatically update, synchronize, or delete events** if a reservation is cancelled or a trip changes. Travelers manage saved events in Google Calendar. The public link points to Safra for updated trip information.
- Android rollout requires a normal new APK with the launcher plugin. Backend, API, PostgreSQL schema, website, and Vercel configuration require no changes.

## Historical screenshot cleanup

The cleanup removed 7 tracked verification images and 97 ignored review captures. It also removed the now-empty `docs/issue-65` directory. The older capture directories cited by the SAFRA-2, SAFRA-4, SAFRA-18, SAFRA-20, and SAFRA-23 reports were already absent. Their stale links were removed while their written verification was retained. The current Flutter suite still has its fixtures and source assets. The two review files named `build/agency-integration-review-20261130/design.png` and `build/visual-review/references.png` were preserved because their source or ownership could not be established. Design assets under `docs/design`, product assets, and verification scripts were preserved.

### Updated reports

- [SAFRA-2 Phase 3B](SAFRA-2-phase-3B-flutter-verification-report.md)
- [SAFRA-4 Phase 3](SAFRA-4-phase-3-flutter-integration-report.md)
- [SAFRA-18](SAFRA-18-registration-validation-report.md)
- [SAFRA-20](SAFRA-20-implementation-report.md)
- [SAFRA-23 Phase 2](SAFRA-23-phase-2-flutter-recovery-report.md)
- [Issue #65](issue-65-default-registration-questions-report.md)
- [Issue #67](issue-67-offline-trip-images-report.md)

### Removed files

```text
build/agency-integration-review-20261130/after-dashboard.png
build/agency-integration-review-20261130/after-expeditions.png
build/agency-integration-review-20261130/after-owned-expedition.png
build/agency-integration-review-20261130/after-traveler.png
build/agency-integration-review-20261130/before-dashboard.png
build/agency-integration-review-20261130/before-expeditions.png
build/agency-integration-review-20261130/dashboard-comparison.png
build/agency-integration-review-20261130/expeditions-comparison.png
build/agency-integration-review-20261130/role-comparison.png
build/agency-profile-duration-review/after-duration.png
build/agency-profile-duration-review/after-profile.png
build/agency-profile-duration-review/before-duration.png
build/agency-profile-duration-review/before-profile.png
build/identity-review/edge-before-agency-1100.png
build/identity-review/edge-before-agency-360.png
build/identity-review/edge-before-agency-390.png
build/identity-review/edge-before-agency-430.png
build/identity-review/edge-before-agency-form-390.png
build/identity-review/edge-before-agency-trips-390.png
build/identity-review/edge-before-bookings-390.png
build/identity-review/edge-before-login-390.png
build/identity-review/edge-before-profile-390.png
build/identity-review/edge-before-traveler-1100.png
build/identity-review/edge-before-traveler-360.png
build/identity-review/edge-before-traveler-390.png
build/identity-review/edge-before-traveler-430.png
build/identity-review/edge-before-traveler-profile-390.png
build/identity-review/edge-before-welcome-390.png
build/visual-review/after-agency-1100.png
build/visual-review/after-agency-360.png
build/visual-review/after-agency-390.png
build/visual-review/after-agency-430.png
build/visual-review/after-login-1100.png
build/visual-review/after-login-360.png
build/visual-review/after-login-390.png
build/visual-review/after-login-430.png
build/visual-review/after-profile-1100.png
build/visual-review/after-profile-360.png
build/visual-review/after-profile-390.png
build/visual-review/after-profile-430.png
build/visual-review/after-traveler-1100.png
build/visual-review/after-traveler-360.png
build/visual-review/after-traveler-390.png
build/visual-review/after-traveler-430.png
build/visual-review/after-welcome-1100.png
build/visual-review/after-welcome-360.png
build/visual-review/after-welcome-390.png
build/visual-review/after-welcome-430.png
build/visual-review/agency-comparison.png
build/visual-review/agency-widths.png
build/visual-review/before-agency-1100.png
build/visual-review/before-agency-360.png
build/visual-review/before-agency-390.png
build/visual-review/before-agency-430.png
build/visual-review/before-login-1100.png
build/visual-review/before-login-360.png
build/visual-review/before-login-390.png
build/visual-review/before-login-430.png
build/visual-review/before-profile-1100.png
build/visual-review/before-profile-360.png
build/visual-review/before-profile-390.png
build/visual-review/before-profile-430.png
build/visual-review/before-traveler-1100.png
build/visual-review/before-traveler-360.png
build/visual-review/before-traveler-390.png
build/visual-review/before-traveler-430.png
build/visual-review/before-welcome-1100.png
build/visual-review/before-welcome-360.png
build/visual-review/before-welcome-390.png
build/visual-review/before-welcome-430.png
build/visual-review/edge-after-agency-1100.png
build/visual-review/edge-after-agency-360.png
build/visual-review/edge-after-agency-390.png
build/visual-review/edge-after-agency-430.png
build/visual-review/edge-after-login-390.png
build/visual-review/edge-after-profile-390.png
build/visual-review/edge-after-traveler-1100.png
build/visual-review/edge-after-traveler-360.png
build/visual-review/edge-after-traveler-390.png
build/visual-review/edge-after-traveler-430.png
build/visual-review/edge-after-welcome-390.png
build/visual-review/edge-before-agency-1100.png
build/visual-review/edge-before-agency-360.png
build/visual-review/edge-before-agency-390.png
build/visual-review/edge-before-agency-430.png
build/visual-review/edge-before-login-390.png
build/visual-review/edge-before-profile-390.png
build/visual-review/edge-before-traveler-1100.png
build/visual-review/edge-before-traveler-360.png
build/visual-review/edge-before-traveler-390.png
build/visual-review/edge-before-traveler-430.png
build/visual-review/edge-before-welcome-390.png
build/visual-review/login-comparison.png
build/visual-review/profile-comparison.png
build/visual-review/traveler-comparison.png
build/visual-review/traveler-widths.png
build/visual-review/welcome-comparison.png
docs/issue-65/builder-ar.png
docs/issue-65/builder-en.png
docs/issue-65/builder-fr.png
docs/issue-65/preview-companion.png
docs/issue-65/preview-primary.png
docs/issue-67/explore-offline-restart.png
docs/issue-67/explore-online.png
```

## Working tree

The screenshot cleanup was committed separately in `6714b38`. The SAFRA-29 index contains the Flutter feature, tests, localizations, URL launcher dependency and registration, this report, and the fixture script. The pre-existing Linux and Windows registrant changes, macOS Firebase registration order, base localization formatting, and `listen` and `test_api` lockfile changes remain unstaged in the working tree.
