# SAFRA-23 Phase 2 Flutter password recovery

The email sign-in form now opens password recovery and prefills the address already entered. The request form sends the selected app locale to the Phase 1 API. The reset form takes a short-lived token from an internal navigation entry point, then returns the user to Safra’s usual sign-in flow after confirmation. [GitHub issue #50](https://github.com/ayoub-ouazene/Safra/issues/50), [Phase 1 backend report](SAFRA-23-phase-1-password-recovery-report.md)

## Implementation

| Area | Behavior |
| --- | --- |
| Request a link | The form uses the existing email validator, sends `email` and `locale` to `POST /api/v1/auth/password-reset/request`, and displays identical localized confirmation for any HTTP `202`. After a `202`, the screen offers another request after 60 seconds. PostgreSQL enforces the account-independent limits across visits and devices. |
| Set a new password | The form uses the SAFRA-18 validation for 6–128 Unicode code points and an exact confirmation, including spaces. The two fields have independent visibility controls. HTTP `204` clears the token and passwords. An invalid, expired, superseded or consumed token offers a new-link action. |
| Network and errors | Both calls reuse `AuthRepository` and the shared Dio client with a 30-second receive timeout and unauthenticated request options. The client sends one request per submission. Structured validation maps to localized field feedback. HTTP `503` and connection failures show retryable feedback. |
| State and navigation | Each route has a disposable Riverpod controller. Leaving a request cancels its client-side operation and late responses cannot complete the flow. Confirmation might already have committed on the server when the user leaves. Reset arguments pass through `PasswordResetEntry` in memory. The route URL contains no token and direct navigation without a typed entry opens the request form. |
| Existing sessions | Opening recovery leaves the current session intact. Confirmation creates no session. After a successful reset during an active session, the existing session gate revalidates that session. The reset account proceeds to sign-in when its old credentials are rejected. A valid unrelated session returns to its own role area with the recovery success message. |
| Accessibility and localization | Both screens use Safra’s existing scrollable auth layout, localized feedback and semantic status announcements. English, French and Arabic copy ship with the generated localizations. Arabic uses RTL layout and keeps email entry left-to-right. |

## Verification

| Check | Result |
| --- | --- |
| Focused Flutter auth, recovery and localization | **61 passed** with mocked Dio responses. The recovery tests cover prefill, duplicate submissions, a 13-second response, password validation, token replay, both client cancellation and a late response, and compact layouts with the keyboard open. |
| Full Flutter suite | **279 passed.** This includes the existing Google OAuth, email OTP, registration validation, session-gate and offline flows. |
| Flutter analysis | `flutter analyze --no-pub --no-fatal-infos` passed with **0 errors and 0 warnings**. The installed SDK reports 120 informational deprecations and one style hint. |
| Backend recovery and auth regressions | **172 passed** in Conda `cms` using disposable loopback PostgreSQL databases and test doubles. The separate manual FastAPI environment on port 8004 returned HTTP `200` from its health endpoint. |
| Manual launcher | The loopback-only alternate entry point compiled as a Flutter debug bundle. |

## Screenshots

These Flutter widget renders use a 360 × 760 logical-pixel viewport and test data.

| Request in English | Confirmation in French | Reset form in Arabic |
| --- | --- | --- |
| ![Forgot password form in English](safra-23-phase-2/forgot-en.png) | ![Generic confirmation and resend countdown in French](safra-23-phase-2/confirmation-fr.png) | ![Reset password form in Arabic with RTL layout](safra-23-phase-2/reset-ar.png) |

## Physical Android verification

Physical Android verification is pending a device run.

Use a test phone with USB debugging and the Safra debug build. Use the loopback fixture accounts for this run. From PowerShell, start the existing isolated backend with its mock Brevo inbox and connect the phone’s loopback port to the PC.

```powershell
$repo = 'C:\Ayyoub\Safra'
$kit = Join-Path $repo 'backend\secrets\safra-23-phase1-manual'
$manager = Join-Path $kit 'manage_safra23.py'
$conda = Join-Path $env:USERPROFILE 'miniconda3\Scripts\conda.exe'
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'

& $conda run -n cms --no-capture-output python $manager start
Invoke-RestMethod 'http://127.0.0.1:8004/api/v1/health'
& $adb devices -l
$serial = '<serial from adb devices -l>'
& $adb -s $serial reverse tcp:8004 tcp:8004
Set-Location (Join-Path $repo 'mobile')
flutter run --debug -d $serial --dart-define=SAFRA_API_URL=http://127.0.0.1:8004/api/v1
```

1. Open **Sign in → Continue with email**. Enter `safra23.traveler@example.com` or `safra23.agency@example.com`, then tap **Forgot password?** and check the prefill. Enter an invalid address once and verify that the form identifies it. Restore the fixture address and submit. The mocked backend deliberately waits at least 12 seconds. Check that the button cannot send a second request while the first is pending and that the confirmation has no account-specific details.
2. Inspect the mailbox summary with `& $conda run -n cms --no-capture-output python $manager inspect traveler` or replace `traveler` with `agency`. Repeat with an unknown address to compare the visible confirmation. Check back navigation and repeat in Arabic or French. Increase the phone font size and open the keyboard to check that the submit and back actions remain reachable.
3. Stop the regular Flutter run with `q`. Start the alternate debug target below. Open `mock-inbox\traveler.json` or `mock-inbox\agency.json` under `$kit` in a local editor. Type only the token after `#token=` into the launcher. Keep the token out of shell arguments, build defines, screenshots and console output. If the token has expired while building the debug target, request a fresh link through the loopback request endpoint after cooldown.

```powershell
flutter run --debug -d $serial --target tool/password_recovery_manual.dart `
  --dart-define=SAFRA_API_URL=http://127.0.0.1:8004/api/v1
```

The alternate target is a separate entry point restricted to debug and the exact loopback API. It opens the real reset page through the same typed entry planned for Phase 3 and uses temporary session storage. The backend still validates and consumes the token. To request a fresh mock email from PowerShell while the launcher is open, run the following with the address for your fixture.

```powershell
$body = @{ email = 'safra23.traveler@example.com'; locale = 'en' } | ConvertTo-Json
Invoke-RestMethod -Method Post -Uri 'http://127.0.0.1:8004/api/v1/auth/password-reset/request' `
  -ContentType 'application/json' -Body $body -TimeoutSec 35
```

4. Check both visibility controls and submit mismatched passwords. Enter matching passwords and confirm. Verify the success message and regular sign-in form. Check that the original test password is rejected and the new password is accepted. Relaunch the debug target and use the consumed token to verify the new-link action.
5. Stop the Flutter run with `q` and run the commands below when finished. `reset-fixture traveler` or `reset-fixture agency` restores the fixture’s original password for another run. The Phase 1 harness README lists both fixture passwords.

```powershell
& $adb -s $serial reverse --remove tcp:8004
& $conda run -n cms --no-capture-output python $manager stop
```

## Modified files

| Area | Files |
| --- | --- |
| Login, router and navigation | `mobile/lib/features/auth/login_page.dart`, `password_recovery_navigation.dart`, `mobile/lib/app/app_router.dart` |
| Recovery view and state | `mobile/lib/features/auth/password_recovery_pages.dart`, `password_recovery_controller.dart` |
| Networking and shared validation | `mobile/lib/data/repositories/auth_repository.dart`, `mobile/lib/core/network/api_client.dart`, `mobile/lib/features/auth/registration_validation.dart` |
| Translations | `mobile/lib/l10n/app_{en,fr,ar}.arb` and generated `app_localizations*.dart` |
| Testing | `mobile/test/features/password_recovery_test.dart`, `mobile/test/features/agency/agency_repository_test.dart` (updated API client test double), `mobile/tool/password_recovery_manual.dart` |

## Phase 3

Verify the HTTPS website association and Android signing fingerprints, then pass a token from a verified App Link to `PasswordResetEntry.fromToken(...)` and `entry.open(router)`. Test cold-start and foreground delivery on physical Android and verify that the delivered Brevo button keeps the trusted HTTPS origin and fragment. Phase 2 physical-device verification uses the manual launcher described above.
