# SAFRA-23 Phase 3 Android App Links

Safra’s release Android configuration handles the exact `https://safra-travel-dz.vercel.app/reset-password` path. When Android opens a recovery link, the app waits for session restoration, then opens the existing password reset form using an in-memory `PasswordResetEntry`. The website provides download and recovery instructions when a browser opens the link. [SAFRA-23 issue](https://github.com/ayoub-ouazene/Safra/issues/50)

## Site and signing verification

| Check | Evidence |
| --- | --- |
| Website | `https://safra-travel-dz.vercel.app` is the download site listed on GitHub. Its `/downloads/safra.apk` returned HTTP `200` with `application/vnd.android.package-archive`. [Safra repository](https://github.com/ayoub-ouazene/Safra), [Published download](https://safra-travel-dz.vercel.app/downloads/safra.apk) |
| API | The mobile API is configured separately at `https://safra-woad.vercel.app/api/v1`. `PASSWORD_RESET_WEBSITE_ORIGIN` refers to the website above. |
| Release certificate | Android SDK `apksigner verify --print-certs` verified the release APK in `web/public/downloads/safra.apk`. AAPT identified its application ID as `com.safra.app`. The verified certificate SHA-256 is `D4:67:02:D2:40:1C:D3:F4:CC:67:BA:81:50:78:3D:0E:EB:31:4C:3F:F9:B6:74:E0:07:86:DE:A0:F5:14:10:C0`. |
| Public association | The download host’s `/.well-known/assetlinks.json` returned HTTP `404` during implementation. Android verification on that host depends on deploying the association included in this change. |

The association uses `delegate_permission/common.handle_all_urls` for this package and its release certificate. Android’s manifest limits the application entry point to HTTPS and the exact `/reset-password` path. The APK download and homepage stay in the browser. Android requires the association to be served over HTTPS as `application/json` with HTTP `200` and a direct response. [Android intent filters](https://developer.android.com/training/app-links/add-applinks), [Digital Asset Links configuration](https://developer.android.com/training/app-links/configure-assetlinks)

## Recovery flow and security

1. The existing Forgot password screen requests a recovery email. FastAPI uses the explicitly configured `PASSWORD_RESET_WEBSITE_ORIGIN`, includes the 43-character token in `#token=`, and stores its digest with the existing 15-minute lifetime.
2. The Android activity receives the link on cold or warm entry, removes its data from the intent before passing the intent to Flutter’s activity handlers, and exposes the pending value once over a method channel. Flutter’s default Android deep-link routing is disabled so the token stays out of route information. [Flutter deep linking](https://docs.flutter.dev/ui/navigation/deep-linking)
3. Dart accepts the compiled host, HTTPS, the exact path and an omitted or explicit `443` port. The fragment can contain only `token=` followed by 43 URL-safe characters. Encoded or additional parameters, URL credentials, queries and other origins are rejected. The dispatcher retains only the latest waiting link, suppresses duplicate deliveries while an entry is queued or open, and clears its temporary references when the flow ends.
4. The existing typed route handles confirmation. The token is sent in the confirmation body, and FastAPI determines expiry, consumption and session revocation. Opening a link preserves existing sessions. After confirmation, Phase 2’s session gate returns a signed-out user to sign-in and preserves a valid unrelated session.
5. A browser visit renders a static fallback with the existing `/downloads/safra.apk` link. It tells users to install or update Safra, reopen the original email, or request a fresh link from the app. The Vercel route policy blocks scripts, cross-origin resources and form submission on the fallback. The fallback also sets `no-referrer`.

## Brevo delivery preparation

The existing English, French and Arabic templates submit the direct HTTPS URL to Brevo. Brevo documents that click tracking rewrites links. The request already sets `contactPixelTrackingConsent: false` and `removeTrackingPixel: true`. The latter controls the open pixel and supplies no assurance about direct click targets. [Brevo link rewriting](https://help.brevo.com/hc/en-us/articles/209421325-Why-is-the-URL-of-my-links-different-from-what-I-have-chosen), [Transactional API](https://developers.brevo.com/reference/send-transac-email)

On the test Brevo account, check **Settings → Contacts → Per-contact pixel tracking consent** and confirm that recipients without consent are untracked. Inspect the first button URL in a delivered message because privacy and click-redirect behavior can depend on account configuration and client rewriting. If Brevo still wraps the URL, use the account’s transactional click-tracking controls or contact Brevo Support before continuing. The first link must show the exact staging host, the `/reset-password` path, and the complete fragment. Inspect it privately in your inbox, then tap the actual button on the test phone. [Brevo per-contact consent settings](https://help.brevo.com/hc/en-us/articles/37114679474706-About-email-tracking-pixels-and-the-CNIL-recommendation-in-Brevo)

## Automated verification

| Check | Result |
| --- | --- |
| Flutter | **286 passed**, including **47** focused App Link, password recovery, Google sign-in, email OTP and session-gate tests. |
| Flutter analysis | **0 errors and 0 warnings** with `--no-fatal-infos`. The installed SDK reports 122 informational findings. |
| Backend | **214 passed** against disposable local PostgreSQL with mocked email delivery, including the staging recipient allowlist and association preflight. Ruff passed for the staging runner and its tests. |
| Website | Next.js successfully exported the fallback and the association. **3 website tests passed.** Local HTTP checks returned `200 application/json` for the association and `200 text/html` for the fallback without redirects. Next.js ESLint reported **0 errors** and four image warnings on existing showcase pages. |
| Android build and signing | Gradle merged the official-host release manifest and built a local ARM64 staging APK. `apksigner` verified the official Safra certificate. AAPT verified `com.safra.app`, the **Safra Recovery Test** label, the reserved test hostname, the exact reset path and auto-verification in the APK. The installed Flutter SDK required Android Gradle plugin `9.1.1`. [Android Gradle plugin release notes](https://developer.android.com/build/releases/agp-9-1-0-release-notes) |
| Isolated test database | `safra_reset_app_links_stage` was created on loopback and migrated through `20261219_0010`. Live delivery remains opt-in. |

The local APK is `backend/secrets/safra-23-phase3/Safra-Recovery-Stage-LOCAL-ONLY.apk`. Its reserved hostname, `safra-recovery.example.org`, limits it to build and signing verification. Build the device APK below with your public staging hostname.

## Physical verification on Windows

Use a dedicated test phone with USB debugging and the team’s existing ignored `mobile/android/key.properties` pointing to `C:\Ayyoub\keys\safra-release.jks`. Enter signing passwords locally in that file through your existing secure workflow. Use a test Brevo sender and mailboxes you control. The steps below use a separate staging website and a loopback PostgreSQL database named `safra_reset_app_links_stage`.

### 1. Make a staging website available

Deploy the local `web` directory to a **separate staging project**, using the Next.js preset and `web` as the project root when building from the repository. For a staged copy using the Vercel CLI, use the isolated directory below and select your dedicated staging project at the prompt.

```powershell
$repo = 'C:\Ayyoub\Safra'
$kit = Join-Path $repo 'backend\secrets\safra-23-phase3'
$site = Join-Path $kit ('web-preview-' + (Get-Date -Format 'yyyyMMdd-HHmmss'))
$conda = Join-Path $env:USERPROFILE 'miniconda3\Scripts\conda.exe'
$manager = Join-Path $repo 'backend\secrets\safra-23-phase1-manual\manage_safra23.py'
$sdk = Join-Path $env:LOCALAPPDATA 'Android\Sdk'
$adb = Join-Path $sdk 'platform-tools\adb.exe'
$apksigner = Join-Path $sdk 'build-tools\36.0.0\apksigner.bat'

New-Item -ItemType Directory -Path $site -Force | Out-Null
$sources = 'app','components','public','package.json','package-lock.json','next.config.mjs','vercel.json' |
  ForEach-Object { Join-Path $repo "web\$_" }
Copy-Item -LiteralPath $sources -Destination $site -Recurse
Push-Location $site
npx.cmd vercel deploy
Pop-Location
```

Use the public staging HTTPS origin shown by Vercel. Deployment Protection on that staging URL must permit anonymous access, including Google’s Android verifier. Run the association preflight below before requesting real email. It rejects redirects, the wrong certificate or package, and non-JSON responses. [Vercel Deployment Protection](https://vercel.com/docs/deployment-protection)

```powershell
$stageOrigin = 'https://<your-public-staging-host>'
$stageHost = ([Uri]$stageOrigin).Host
Push-Location (Join-Path $repo 'backend')
& $conda run -n cms --no-capture-output python -m scripts.run_password_recovery_stage --origin $stageOrigin --verify-only
Pop-Location
```

### 2. Run the isolated staging API

Start the previous Phase 1 kit to bring up the disposable PostgreSQL cluster. The staging runner verifies that exact cluster and creates its own database. It migrates only that loopback database and binds the staging API to `127.0.0.1:8005`. Run the second command in a terminal you can leave open. It asks for two dedicated recovery mailboxes, an optional separate OTP mailbox, a fixture password and test Brevo credentials. Type the confirmation phrase only after verifying the mailboxes. A recovery request from the phone then sends only to the applicable fixture address.

```powershell
& $conda run -n cms --no-capture-output python $manager start
Push-Location (Join-Path $repo 'backend')
& $conda run -n cms --no-capture-output python -m scripts.run_password_recovery_stage --origin $stageOrigin
Pop-Location
```

For Google sign-in verification, append `--firebase-test-account 'C:\path\to\local-test-service-account.json'` to the staging runner command. The local test credential must match the Android Firebase project, which needs the release signing certificate configured. The runner keeps that credential outside the repository’s application configuration. With an OTP mailbox configured, the existing registration flow can send a verification code only to that additional mailbox.

### 3. Install a signed staging build and check verification

In a second PowerShell terminal, set the variables from step 1 and the same `$stageOrigin` and `$stageHost`. The staging build argument sets the label **Safra Recovery Test**, limits cleartext access to `127.0.0.1`, and keeps the official package ID and release signer. Installing it replaces any installed Safra build on the dedicated test phone. The downloadable APK on the website remains its existing release.

```powershell
Invoke-RestMethod 'http://127.0.0.1:8005/api/v1/health'
& $adb devices -l
$serial = '<authorized device serial>'
$testApk = Join-Path $kit "Safra-Recovery-Test-$stageHost.apk"
$releaseOutput = Join-Path $repo 'mobile\build\app\outputs\flutter-apk\app-release.apk'
$previousOutput = Join-Path $kit ('previous-release-' + [guid]::NewGuid().ToString('N') + '.apk')
$hadRelease = Test-Path -LiteralPath $releaseOutput
if ($hadRelease) { Copy-Item -LiteralPath $releaseOutput -Destination $previousOutput }

Push-Location (Join-Path $repo 'mobile')
try {
    flutter build apk --release --build-number 2 `
      --dart-define=SAFRA_API_URL=http://127.0.0.1:8005/api/v1 `
      "--dart-define=SAFRA_RECOVERY_TEST_HOST=$stageHost"
    if ($LASTEXITCODE -ne 0) { throw 'The staging APK build failed.' }
    Move-Item -LiteralPath $releaseOutput -Destination $testApk -Force
} finally {
    if ($hadRelease) { Move-Item -LiteralPath $previousOutput -Destination $releaseOutput -Force }
    Pop-Location
}

$expectedCert = 'D4:67:02:D2:40:1C:D3:F4:CC:67:BA:81:50:78:3D:0E:EB:31:4C:3F:F9:B6:74:E0:07:86:DE:A0:F5:14:10:C0' -replace ':', ''
$certs = & $apksigner verify --print-certs $testApk
if ($LASTEXITCODE -ne 0 -or -not ($certs | Select-String -SimpleMatch "SHA-256 digest: $expectedCert")) {
    throw 'The staging APK must have the official Safra release certificate.'
}
& $adb -s $serial reverse tcp:8005 tcp:8005
& $adb -s $serial install -r $testApk
& $adb -s $serial shell pm set-app-links --package com.safra.app 0 all
& $adb -s $serial shell pm verify-app-links --re-verify com.safra.app
Start-Sleep -Seconds 30
& $adb -s $serial shell pm get-app-links --user cur com.safra.app
```

Confirm that the **staging hostname** shows `verified` and that opening supported links is enabled on the device. On Android versions without `pm get-app-links`, check **Settings → Apps → Safra Recovery Test → Open by default** and verify the supported domain through a tap. [Android App Link verification and states](https://developer.android.com/training/app-links/verify-applinks)

### 4. Exercise the real email flow

1. Open **Forgot password?** on the test phone and submit the Traveler fixture address. Compare its visible confirmation with an unknown email. Check the received email’s actual button target privately. Wait for the 60-second in-app cooldown before requesting another message.
2. Close the app completely with `& $adb -s $serial shell am force-stop com.safra.app`. Tap the Traveler link in the actual email. Check that the app opens directly on Reset Password, enter and confirm a new password, and verify that sign-in accepts the new password and rejects the old one.
3. Sign out of the fixture, request an Agency link, and leave the app running. Tap the email with Safra in the background. Repeat with the app already foregrounded using the email app’s multi-window mode if available. Check that repeated taps show one reset screen. Reset the Agency password and check both old and new sign-in behavior.
4. Reopen a consumed email and submit the reset form. Confirm that the expired/invalid-link screen offers a fresh link. For expiry, request a new link and leave it unused until after the 15-minute lifetime. A newer successful request also supersedes an earlier link for the same fixture.
5. Check existing Google sign-in and start an email-and-password registration with the separate OTP mailbox if those options were configured. To see the browser fallback, open the actual email on a device without Safra, or disable supported links on the test phone. Verify the download instructions and APK link.
6. Stop the staging API with `Ctrl+C`, remove USB forwarding, and stop the Phase 1 kit when you finish.

```powershell
& $adb -s $serial reverse --remove tcp:8005
& $conda run -n cms --no-capture-output python $manager stop
```

## Production configuration and remaining steps

After approval, deploy the website code to `https://safra-travel-dz.vercel.app` with its current downloadable APK. Verify the public association and fallback with HTTP GET and verify an official-host build on a physical Android device. Build the production APK with the existing release signer and the default production host. After successful live delivery and device verification, the deployment owner can set `PASSWORD_RESET_WEBSITE_ORIGIN=https://safra-travel-dz.vercel.app` on the production API and distribute the reviewed App Links APK through the existing website process. Live delivery and device verification remain pending separately from the automated checks.

## Modified files

| Area | Files |
| --- | --- |
| Android | `mobile/android/settings.gradle.kts`, `mobile/android/app/build.gradle.kts`, `AndroidManifest.xml`, `MainActivity.kt`, `recovery_test_network_security.xml` |
| Flutter | `mobile/lib/app/app.dart`, `password_recovery_app_links.dart`, `password_recovery_navigation.dart`, `password_recovery_pages.dart`, `mobile/pubspec.yaml`, `mobile/pubspec.lock` |
| Website | `web/app/reset-password/page.js`, `web/app/globals.css`, `web/components/apk-path.js`, `web/components/apk-download.js`, `web/public/.well-known/assetlinks.json`, `web/vercel.json` |
| Stage runner and verification | `backend/scripts/run_password_recovery_stage.py`, `backend/tests/unit/test_recovery_stage.py`, `mobile/test/features/password_recovery_app_links_test.dart`, `web/tests/recovery.test.mjs`, `web/package.json`, `docs/API_CONTRACT.md` |
