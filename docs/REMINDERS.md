# Safra contextual reminders

The backend owns eligibility, account preferences, frequency limits and audit records. Flutter owns presentation and safe timing. This uses existing FastAPI, PostgreSQL, Riverpod, GoRouter and FCM integrations; no new service credentials or analytics SDK is required.

## Default rules

| Reminder | Eligibility | Limit |
| --- | --- | --- |
| Agency Pro expiry | Active Pro period expires within 3 days | One contact per expiry date; opens billing, invalidated by renewal or expiry |
| Agency check-in | Published trip starts within 1 day or is running, has confirmed participants, and check-in has not been opened | Twice per trip, at least 3 days apart; expires when the trip ends |
| Agency memories | Non-cancelled trip ended at least 1 day ago, has participants, no memories folder, and ended within the last 30 days | Twice per trip, 3 days apart |
| Agency verification | Agency has an upcoming trip, is not verified or under review, and has not opted out | Twice per account, 14 days apart |
| Agency forms | Upcoming trip with no bookings and a basic form of at most 3 active fields without choice/file fields | Once per account |
| Agency sharing | Upcoming published trip; no successful trip-share action recorded | Once per account |
| Traveler ticket | Confirmed reservation on a published, unfinished trip; tickets not previously viewed | Once per account |
| Traveler memories | Participated in an ended trip with memories shared in the last 14 days; memories not previously opened | Once per account |
| Traveler companions | At least 2 completed trips OR an account at least 60 days old, no companion booking, and an available upcoming trip allowing companions | Once per account |
| Traveler discovery | Account at least 50 days old, no reservation requests at all, and available upcoming trips | Once per account; optional push requires separate opt-in and an active push device |
| Agency Pro | Account at least 10 days old, has an upcoming trip, and no current Pro entitlement | **Paused by default**, at least 14 days apart |
| Guest signup | 5 different valid trip detail pages viewed | Twice per device, 14 days apart; guest history stays locally on the device |

The dashboard can enable/pause rules, set priority, repeat limits, timing, and guest/companion count thresholds. Safety floors retain a minimum 50-day discovery age, 14-day Pro interval, and 3 distinct guest trip views. Campaign changes are version-checked and audited. Text is reviewed EN/FR/AR copy in the backend catalog; dashboard templates never supply arbitrary URLs or HTML.

## Display and history

- Automatic sheets appear only on settled main screens after startup, while online and in the foreground. Forms, searches with keyboard/focus, scans, checkout flows, nested pages and other dialogs suppress them.
- At most one automatic sheet per app/account session; signed-in accounts have a global 48-hour gap between optional reminder contacts, including queued reminder pushes. A two-minute account-wide claim lease prevents competing devices showing a suggestion simultaneously.
- An impression is acknowledged after the sheet draws. Eligibility is rechecked then; a cancellation, disabled campaign or completed task can invalidate the suggestion.
- Close, swipe and Back mean “later.” Explicit “Don’t show this again” suppresses the campaign for that account. Guest choices are saved locally. Account history survives reinstallation and other devices.
- Successful ticket/memories views and shares record feature use. Check-in, shared folders, booking status, plan and verification eligibility use actual backend data.
- Tips/trip reminders, Pro offers and trip discovery push have separate preferences in Profile → Reminders & tips. Trip reminder pushes respect the tips preference and active device notification registration. Discovery push is off until a traveler opts in. Booking/account alerts retain their existing behavior.
- The existing authenticated `/api/v1/internal/push-dispatch` cron queues suitable reminders through the transactional notification outbox. Check-in, post-trip agency memories, first unviewed tickets and opted-in discovery support push. It does not send guest pushes or educational/Pro marketing pushes. Repeated scheduler runs do not create duplicate contacts. A guidance scheduling error does not block the normal push dispatcher.
- Events and rule audit records contain identifiers, timestamps and administrator attribution, never ID photos, tokens or form answers. There is no new third-party behavior-tracking SDK. Retention follows the existing account/audit policy; there is no new automatic retention purge.

## Test immediately on a phone

1. Apply migrations through `20261225_0025`, run the updated backend locally, and run `dashboard` with `SAFRA_API_URL=http://127.0.0.1:8000/api/v1`.
2. For USB debugging, run `adb reverse tcp:8000 tcp:8000`, then from `mobile` run `flutter run --debug --dart-define=SAFRA_API_URL=http://127.0.0.1:8000/api/v1`.
3. Open the dashboard at `http://localhost:3001/reminders`. Enter the email of your signed-in test account and choose a reminder for its role. Click **Send in-app preview**.
4. Open/resume a main app screen. A sheet marked **TEST PREVIEW** appears without waiting for dates, bookings or cooldowns. It uses the app’s current language. Its buttons close the preview and record only test events; they never execute a trip or payment action.
5. For the next 30 minutes, further previews arrive about every 5 seconds while the main screen is idle. Camera/forms/background state pause display. Queued previews expire after 10 minutes and a new unviewed preview replaces the previous one.
6. Use **End preview session** to cancel pending previews and restore normal rules immediately. Previews do not consume real frequency limits or change opt-outs. The activity tabs separate test and real events.
7. For guest or quick layout previews, use **Reminder previews** on the debug welcome page or Profile → Reminders & tips. Every catalog message can be opened immediately, including paused campaigns, without recording any history. This route is absent from release builds.

Normal rules can be checked with synthetic test accounts/trips matching the table. Do not change a real trip’s dates, reservations or billing merely to trigger a preview. A preview tests presentation; it does not establish real eligibility or grant access to a feature.

## Developer verification

- Backend: `backend/.venv/Scripts/python.exe -m pytest backend/tests/unit/test_reminders_api.py` (run from `backend` with path `tests/unit/test_reminders_api.py`).
- Dashboard: `npm run build` in `dashboard`.
- Flutter: `flutter test test/features/reminders` and `dart analyze` on changed files. Tests cover response handling, narrow French/Arabic layouts, large text, guest history, cooldowns and opt-outs.
- If the existing OCR dependency's Windows native hook blocks `flutter test` because CMake/Visual Studio are unavailable, run `powershell -ExecutionPolicy Bypass -File tool/test_reminders.ps1` from `mobile`. It tests the actual production widgets and local history in a temporary Flutter harness, without building OCR or an APK. It does not modify project dependencies.

No migration changes or production sends are performed by the preview UI.

## Background notifications and production readiness

Migration `20261225_0026` enables push defaults for untouched check-in, agency memories and ticket campaigns, while preserving campaigns already edited by an administrator. Migration `20261225_0027` adds Pro expiry reminders, enabled for in-app and push. Each campaign can be paused or have push disabled from the dashboard. Pro expiry respects tips/reminder preferences and the shared 48-hour gap. Renewal invalidates the old reminder and starts a new expiry scope; existing payment and downgrade behavior is unchanged.

| Push | Delivery window / action |
| --- | --- |
| Agency Pro expiry | Within 3 days before expiry; opens billing to renew. Works for monthly and yearly plans. The date includes the year (Algeria time). |
| Agency check-in | Before departure, within the configured advance window; opens the trip’s check-in page |
| Agency memories | After the configured post-trip delay, while no folder has been shared; opens memories management |
| Traveler ticket | First-time ticket guidance within 24 hours before departure for an unviewed confirmed ticket; opens that ticket |
| Traveler discovery | At least 50 days with no booking requests, available trips and explicit discovery opt-in; opens Explore |

Travelers already receive the existing `trip_memories` notification when an agency publishes memories. That event is retained without adding a duplicate push from the educational memories tip.

The worker rechecks current user, agency, trip, campaign, preferences, context and expiry before sending or retrying. Expired/cancelled/removed/suspended contexts are skipped. Messages include Android TTL and APNs expiry. Optional reminders use the same outbox and device registration as existing reservation notifications. Inbox copy is stored in three languages and follows later language changes; system push text uses the account’s last synchronized language. Push taps use allowlisted campaign destinations and identifiers, never arbitrary payload URLs. Opening an individual push records `push_opened`; marking all notifications read does not count as opening them.

Normal reminders, FCM handlers and tap navigation are included in release builds. Only the debug preview menu/route is excluded. A visual preview bypasses dates and usage rules and sends no push, so it does not establish that production eligibility or delivery works.

Before distributing an APK:

1. Deploy the backend and dashboard containing these changes, with migrations through `20261225_0027`. Confirm the hosted `/api/v1/reminders/catalog` endpoint is available.
2. Build against the production HTTPS API, using the default `ApiConfig` or an explicit production `SAFRA_API_URL`; do not carry the USB `127.0.0.1` override into a distributed APK.
3. Keep the existing production `FIREBASE_SERVICE_ACCOUNT_JSON`, `CRON_SECRET`, database and admin settings configured. Firebase client/server projects must match. Register a real device by signing in and enabling notifications.
4. Verify scheduler frequency. The checked-in Vercel Hobby schedule runs daily. It supports daily checks but can miss short departure windows and late-created trips. Reliable short-window reminders require an external scheduler calling the same authenticated endpoint periodically, or a Vercel plan supporting a more frequent schedule. No external service, paid plan or schedule upgrade is enabled automatically.
5. Install a release APK and test notification receipt with the app in the foreground, background and normally closed, plus tap navigation. Android force-stop from device settings prevents FCM delivery until the app is reopened; operating-system notification permissions and device connectivity also apply.

Automated tests mock FCM and cover queueing, duplicate suppression, opt-outs, expiry, cancellation, delivery retries and navigation. They do not prove an installed APK’s operating-system delivery. Dashboard preview actions remain isolated from real sends.
