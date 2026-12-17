# SAFRA-2 Phase 3B Flutter verification report

Traveler and Agency email/password signup now opens a dedicated verification screen after the API accepts the registration. A correct code creates the normal Safra session and the existing session gate opens the Traveler or Agency destination. The implementation is local on `feature/s2-email-verification`, based on Phase 3A commit `71540c8`.

## User workflow and navigation

1. Complete the existing Traveler or Agency form. Flutter submits the validated fields and the current language to the Phase 3A registration endpoint.
2. Verify from the new screen at `/register/verify`. It shows a masked address, delivery status, a six-digit field, and actions to verify, resend, refresh status, or change the address.
3. A replacement clears the entered digits and switches the verification request to the new challenge. Status recovery uses the registered continuation credential and can discover a replacement whose response was lost.
4. Successful verification installs the Safra session. If the backend reports completion after Flutter lost the token response, the app directs the user to sign in and explains that the account is ready.
5. Back and Change email abandon the current attempt and ask the backend to cancel it. Returning to the form from a pushed verification screen preserves the other form fields in memory and asks the user to enter the password again. A restored screen can return to the corresponding role form.

The route is static. GoRouter uses the existing session gate for authenticated role navigation. It resumes an interrupted registration after guest startup and retires the attempt when the user leaves the route. The new screen uses the Safra auth layout, logo, typography, palette, and button styles. Its scrollable form remains usable in a compact viewport with the keyboard open.

## API and Riverpod state

| Request | Flutter behavior |
| --- | --- |
| `POST /auth/register/traveler`, `POST /auth/register/agency` | Reads the `202` response as pending registration and passes the current locale as a query parameter. |
| `GET /auth/registrations/{id}` | Restores server state at guest startup, after returning to the foreground or reconnecting, and after an ambiguous submission. |
| `POST /auth/registrations/{id}/resend` | Sends the current challenge ID. It sends an empty object to recover initial dispatch when the server reports a missing challenge. |
| `POST /auth/registrations/{id}/verify` | Sends the current challenge ID and the code as a string. Only a valid `201` response can proceed to the guarded session write. |
| `DELETE /auth/registrations/{id}` | Cancels an abandoned registration on a best-effort basis. Local retirement takes effect immediately. |

Registration models include the registration and account identifiers, lifecycle state, pending expiry, challenge expiry, delivery state, resend time, and resend availability. The continuation credential is carried in the `Authorization` header. These Dio requests use the existing `skipAuth` path so an account access token cannot replace the credential and pending-route errors cannot trigger normal access-token refresh or cleanup.

The Riverpod controller represents startup, submission, awaiting verification, verification in progress, resend, status refresh, recoverable errors, expiry, cancellation, and completion. The active attempt has a generation guard. Work from an abandoned start, resend, status check, or verification cannot overwrite newer state. The session write runs inside the API client's serialized token queue, checks both the attempt and the account session generation before and after secure storage, and clears a provisional token write if the attempt became stale. A refresh credential received for an abandoned attempt is revoked on a best-effort basis.

The screen derives the countdown from the server's resend timestamp and any `retry_after_seconds` value. Once the timer elapses it reads server eligibility, including the attempt budget. After an ambiguous resend, verification stays disabled until status establishes which challenge is current. Offline state keeps the pending information and disables network actions. Accepted, pending, failed, and uncertain delivery have separate messages. An uncertain submission can still be verified if the recipient receives the message.

## Secure storage and localization

The existing Flutter secure storage stores the API configuration identifier, registration ID, continuation credential, account role, masked email, and pending expiry. Passwords, OTP values, and challenge data are omitted from the saved record. Credentials are cleared on completion, cancellation, expiry, or when the app finds an existing account session at startup. The credential stays out of routes and ordinary preferences.

UI labels and structured registration errors use generated English, French, and Arabic ARB bindings. The input accepts pasted codes and preserves leading zeroes. It also converts Arabic-Indic digits to the ASCII digits expected by the API. Arabic uses RTL layout while the input and address render left to right. The field includes Flutter's platform one-time-code autofill hint. [Flutter one-time-code autofill hint](https://api.flutter.dev/flutter/services/AutofillHints/oneTimeCode-constant.html)

Native autofill depends on the keyboard, operating system, and email client. Widget verification covers the input configuration, pasting, digit normalization, large text, and keyboard insets. Physical-device autofill and inbox delivery remain manual checks for Phase 3B.

## Verification screen

Flutter widget tests rendered the screen at 360 logical pixels using a mock inbox and a sample code. The Arabic capture uses an Arabic-capable Windows font for the test renderer.

| English | French | Arabic |
| --- | --- | --- |
| ![English verification screen](safra-2-phase-3b/verify-email-en.png) | ![French verification screen](safra-2-phase-3b/verify-email-fr.png) | ![Arabic verification screen with left-to-right code](safra-2-phase-3b/verify-email-ar.png) |

## OAuth integration

The signup forms currently start the OTP flow for email/password registration. The future Google signup path can use the existing normal session installation after server-side identity verification. Keep that path separate from the registration continuation routes. When the branches are combined, reconcile the repository methods, the two signup pages, auth routes, and the token-write boundary. A Google flow should apply an equivalent attempt guard if it can complete after navigation. The earlier Phase 3A report records the Alembic heads and merge plan. [Phase 3A report](SAFRA-2-phase-3A-registration-report.md)

## Automated verification

Tests use mocked Dio responses, secure storage, and local in-memory fixtures. The full suite runs with an unused loopback API URL. The offline-cache regression fixtures also use that configured URL for their cache namespace. Coverage includes signup for both roles, incorrect codes, resend replacement and cooldown, expiry, rate limits, duplicate contacts, late responses, startup recovery, secure cleanup, continuation authentication, and ordinary login and logout.

| Check | Result |
| --- | --- |
| Flutter analysis | Zero errors or warnings. Flutter 3.50.2 reports 112 informational SDK deprecations. |
| Full Flutter suite | 243 passed using mocked services and a loopback-only API setting. |
| Backend | Phase 3A API and schema are used as committed |
| Diff check | `git diff --check` passed. |

## Manual Android test

Use the prepared PostgreSQL database `safra_phase3a_manual` on `127.0.0.1:55484` and FastAPI on `127.0.0.1:8003`. If they are stopped, start them from PowerShell. The service manager starts the backend in Conda `cms` and loads the existing ignored `backend/.env`. It performs local configuration checks before startup.

```powershell
$kit = 'C:\Ayyoub\Safra\backend\.pytest_cache\safra-phase3a-manual'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$kit\Manage-SafraPhase3A.ps1" -Action Status
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$kit\Manage-SafraPhase3A.ps1" -Action Start

$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
& $adb devices
& $adb reverse tcp:8003 tcp:8003
Set-Location 'C:\Ayyoub\Safra\mobile'
flutter run --debug --dart-define=SAFRA_API_URL=http://127.0.0.1:8003/api/v1
```

1. Use a USB device with debugging enabled. If several devices are listed, add `-s <serial>` to the ADB commands and `-d <serial>` to Flutter.
2. Register a Traveler using a fresh inbox address or supported alias and a fresh Traveler phone. Repeat for an Agency with a different email address. The database already contains accounts from Phase 3A verification.
3. Check that the app stays signed out before OTP verification. Enter a wrong code once, wait for resend, request a replacement, try the old code, then paste the newest code. Verify the expected role destination and sign in again after logout.
4. Retry with French and Arabic. Increase the system font size, open the keyboard, and check that the verification and resend actions remain reachable and the digits and address stay left to right.
5. Restart or background the app before entering a code and confirm it recovers status for the same attempt. Try switching offline, then reconnect. Use Change email to start over and verify that the earlier code cannot be used in the new flow.

To remove the USB port mapping and stop the local services while retaining test data, exit `flutter run` and run these commands in the same terminal.

```powershell
& $adb reverse --remove tcp:8003
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$kit\Manage-SafraPhase3A.ps1" -Action Stop
```

## Files

| Area | Files |
| --- | --- |
| Navigation | [app.dart](../mobile/lib/app/app.dart), [app_router.dart](../mobile/lib/app/app_router.dart) |
| Auth UI | [auth_layout.dart](../mobile/lib/features/auth/auth_layout.dart), [login_page.dart](../mobile/lib/features/auth/login_page.dart), [register_traveler_page.dart](../mobile/lib/features/auth/register_traveler_page.dart), [register_agency_page.dart](../mobile/lib/features/auth/register_agency_page.dart), [verify_email_page.dart](../mobile/lib/features/auth/verify_email_page.dart), [registration_copy.dart](../mobile/lib/features/auth/registration_copy.dart) |
| State and data | [pending_registration_controller.dart](../mobile/lib/features/auth/pending_registration_controller.dart), [email_registration_models.dart](../mobile/lib/data/models/email_registration_models.dart), [auth_repository.dart](../mobile/lib/data/repositories/auth_repository.dart) |
| Networking and storage | [api_client.dart](../mobile/lib/core/network/api_client.dart), [token_storage.dart](../mobile/lib/core/security/token_storage.dart) |
| Localization | [app_en.arb](../mobile/lib/l10n/app_en.arb), [app_fr.arb](../mobile/lib/l10n/app_fr.arb), [app_ar.arb](../mobile/lib/l10n/app_ar.arb), [app_localizations.dart](../mobile/lib/l10n/app_localizations.dart), [English binding](../mobile/lib/l10n/app_localizations_en.dart), [French binding](../mobile/lib/l10n/app_localizations_fr.dart), [Arabic binding](../mobile/lib/l10n/app_localizations_ar.dart) |
| Tests | [email_verification_test.dart](../mobile/test/features/email_verification_test.dart), [agency_auth_flow_test.dart](../mobile/test/features/agency/agency_auth_flow_test.dart), [agency_repository_test.dart](../mobile/test/features/agency/agency_repository_test.dart), [final_refinements_test.dart](../mobile/test/features/final_refinements_test.dart), [offline_cache_service_test.dart](../mobile/test/core/storage/offline_cache_service_test.dart), [registration_responses.dart](../mobile/test/support/registration_responses.dart) |
| Documentation | This report and the three [verification screen captures](safra-2-phase-3b/) |

## Remaining limitations

If the first registration response never reaches Flutter, there is no continuation to resume. The user can start again within the backend rate limits. While offline, cancellation retires the local attempt immediately. If the server cannot be reached, its pending attempt expires under the existing backend policy. If device secure storage fails to save the continuation, the screen can continue in memory and displays that limitation.

## Physical-device verification

Traveler and Agency email verification flows were manually
tested successfully on a physical Android device using real
Brevo emails and the isolated PostgreSQL backend.
