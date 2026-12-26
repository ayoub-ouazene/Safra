# Issue #57 — Shorebird integration

**Build 5 is a historical release.** Its original script is available at the `android-build-5` tag. The current script prepares Build 6. The first staging attempt exposed incompatible native and font changes. [Incident findings and Build 6 procedure](android-ota-build-6-review.md)

Safra Android Build 5 uses three Shorebird APKs under one Safra app ID and one GitHub release. The local build script prepares signed APKs and separate Shorebird upload exports. It uses the existing Android signing configuration, `com.safra.app`, and the production API default `https://safra-woad.vercel.app/api/v1`. Android already declares `INTERNET`. The Shorebird engine checks for updates at startup, downloads a patch in the background, and runs it on a subsequent launch. This requires the user to install Build 5 once. [Issue #57](https://github.com/ayoub-ouazene/Safra/issues/57) · [Shorebird Android release guide](https://docs.shorebird.dev/code-push/release/)

## Modified files

| File | Change |
| --- | --- |
| `mobile/pubspec.yaml` | Set the base Android build number to `4005`. The build script supplies the individual codes for the other two APKs. |
| `mobile/android/app/build.gradle.kts` | Restrict packaged native plugin libraries to the ABI selected by a single Flutter target. The Gradle filter follows the Flutter target for both the APK and the Android App Bundle. |
| `mobile/tool/build-shorebird-android.ps1` | Build and export each ABI without upload. Verify the package, version, ABI, minSdk, official certificate, Shorebird asset, and key native libraries. Save the APK under its existing distribution filename and print its size and SHA-256. |
| `mobile/README.md` | Link the mobile build workflow to this runbook. |
| `docs/issue-57-shorebird-integration-report.md` | Record verification, account setup, release and patch procedures. |

## APK distribution and Build 4 upgrade

The Build 4 APKs below were inspected with Android SDK `aapt` and `apksigner`. Each local APK's SHA-256 matched the published GitHub asset. All three use `com.safra.app`, `versionName` `0.1.0`, minSdk `24`, targetSdk `36`, and signing certificate SHA-256 `D4:67:02:D2:40:1C:D3:F4:CC:67:BA:81:50:78:3D:0E:EB:31:4C:3F:F9:B6:74:E0:07:86:DE:A0:F5:14:10:C0`. [Published Build 4 assets and hashes](https://github.com/ayoub-ouazene/Safra/releases/expanded_assets/android-build-4)

| Device ABI | Build 4 versionCode | Build 4 APK size | Build 5 Shorebird release | Build 5 Flutter check size | GitHub asset name |
| --- | ---: | ---: | --- | ---: | --- |
| `armeabi-v7a` | 1004 | 78.34 MiB | `0.1.0+4005` | 79.40 MiB | `app-armeabi-v7a-release.apk` |
| `arm64-v8a` | 2004 | 96.37 MiB | `0.1.0+4006` | 97.31 MiB | `app-arm64-v8a-release.apk` |
| `x86_64` | 4004 | 109.06 MiB | `0.1.0+4007` | 110.12 MiB | `app-x86_64-release.apk` |

Flutter's `--split-per-abi` gave Build 4's APKs different Android version codes. Shorebird rejects this flag because the updater must match the exact release's `versionName` and `versionCode`. Run `shorebird release android --artifact apk --target-platform` once per architecture with an explicit build number. Each APK carries one ABI's native payload, including OpenCV and ONNX Runtime, and all three original ABI options remain available. Each Build 5 code exceeds the highest published Build 4 code, `4004`. The package ID and certificate must also match for Android to replace the existing installation and preserve its data. Use this as the artifact check, then verify retained data on a device before distribution. [Shorebird Android APK and architecture options](https://docs.shorebird.dev/code-push/release/) · [Android app signing](https://developer.android.com/studio/publish/app-signing)

The first single-target ARM32 Flutter build still carried ARM64 and x86-64 plugin libraries. The APK advertised three ABIs and measured 172.37 MiB, even though Dart was compiled only for ARM32. The Gradle change clears Flutter's default ABI set when a single target is requested and uses the matching Android ABI. Shorebird's `--target-platform` still controls compilation and patch targeting. Shorebird's `releases get-apks --no-universal` command produces debug-signed APKs for testing, while `release android --artifact apk` produces the APK for distribution. [Flutter's default Android ABI filters](https://docs.flutter.dev/release/breaking-changes/default-abi-filters-android) · [Shorebird Android artifacts](https://docs.shorebird.dev/code-push/release/)

Place the three releases in the same Shorebird patch group `android-build-5`. For a future Android APK release, allocate fresh version codes above `4007` for all its ABIs. Build 5 remains the public GitHub release label.

## Account setup

In Windows PowerShell, install the official CLI and open a new PowerShell window to load its updated `PATH`.

```powershell
irm https://shorebird.dev/install.ps1 | iex
```

```powershell
Set-Location C:\Ayyoub\Safra\mobile
shorebird upgrade
shorebird login
shorebird init --display-name Safra
shorebird doctor
shorebird flutter precache --flutter-version=3.50.4
```

Complete browser sign-in and select the organization on the free **Hobby** plan. Hobby includes 5,000 patch installs per month and supports staging, patch groups, and rollback. Use Shorebird's default managed patch signing. APKs are separately signed by Safra's existing Android keystore via `mobile/android/key.properties`. The app ID is public. Retain the generated `mobile/shorebird.yaml` and `shorebird.yaml` asset entry in `mobile/pubspec.yaml` with the source after review. If Safra already has a Shorebird app, recover its existing YAML and asset entry from the owner instead of registering a second app. [Installation](https://docs.shorebird.dev/getting-started/) · [Initialization](https://docs.shorebird.dev/code-push/initialize/) · [Pricing](https://shorebird.dev/pricing/) · [Patch signing](https://docs.shorebird.dev/code-push/guides/patch-signing/)

## Build 5 release procedure

From `C:\Ayyoub\Safra\mobile`, run the local build with the current CLI (1.6.161 or newer for patch groups during upload). Use JDK 17, the installed Android SDK and Build Tools, and the Android NDK and CMake required by Flutter and `dartcv4`. Make sure the Android SDK and package caches are available and the original Safra signing properties point to the production keystore. The script pins Shorebird's Flutter `3.50.4` and supplies the three build numbers explicitly. It uses the default Dart entrypoint and production configuration. [Flutter version selection](https://docs.shorebird.dev/getting-started/flutter-version/) · [Build without publishing](https://docs.shorebird.dev/code-push/ci/sign-then-publish/)

```powershell
powershell -ExecutionPolicy Bypass -File tool/build-shorebird-android.ps1
```

The script runs these three CLI builds. It verifies and copies `build/app/outputs/flutter-apk/app-release.apk` after each build because the next build overwrites that path.

```powershell
$build5 = 'build/shorebird-android/android-build-5'
shorebird release android --no-upload --artifact apk --flutter-version 3.50.4 `
  --target-platform android-arm --build-name 0.1.0 --build-number 4005 --export-dir "$build5/armeabi-v7a"
shorebird release android --no-upload --artifact apk --flutter-version 3.50.4 `
  --target-platform android-arm64 --build-name 0.1.0 --build-number 4006 --export-dir "$build5/arm64-v8a"
shorebird release android --no-upload --artifact apk --flutter-version 3.50.4 `
  --target-platform android-x64 --build-name 0.1.0 --build-number 4007 --export-dir "$build5/x86_64"
```

The three APKs sit alongside the export directories. Keep the APKs with their corresponding exports from the same run. The script fails if the output directory already exists. For a fresh run, supply `-OutputDirectory` with a new path and use that path consistently in the following commands. Keep the Android Build 4 assets available for QA and reinstall tests.

**After approval to publish the production Shorebird releases**, upload the validated exports from the same `mobile` directory. If an upload fails after another succeeds, check the Shorebird Console and resume with the remaining exports from this run.

```powershell
$build5 = 'build/shorebird-android/android-build-5'
shorebird release --upload-from "$build5/armeabi-v7a" --patch-group android-build-5
shorebird release --upload-from "$build5/arm64-v8a" --patch-group android-build-5
shorebird release --upload-from "$build5/x86_64" --patch-group android-build-5
shorebird patch-groups info --name android-build-5 # CLI 1.6.162 or newer
```

After device validation and separate approval to publish the GitHub release, use the approved source commit as the tag target. From `mobile`, with `$build5` set as above and `$approvedCommit` set to that commit's SHA, run:

```powershell
gh release create android-build-5 --repo ayoub-ouazene/Safra --target $approvedCommit `
  --title 'Safra Android - Build 5' --notes 'Signed Shorebird APKs for ARM64, ARM32 and x86-64.' `
  "$build5/app-arm64-v8a-release.apk" "$build5/app-armeabi-v7a-release.apk" "$build5/app-x86_64-release.apk"
gh release view android-build-5 --repo ayoub-ouazene/Safra --json url,assets
```

After approval for the website rollout, update the tag and exact published byte counts in `web/lib/android-apks.js`, then update `web/README.md` and `web/tests/android-apks.test.mjs`. Keep ARM64 first so `/downloads/safra.apk` and the shared download buttons continue to resolve through the existing GitHub Releases mechanism. Run `npm.cmd test` in `web`, deploy via the existing website workflow, and verify that each published URL downloads the APK with its recorded SHA-256. [Existing website release procedure](../web/README.md#android-releases)

## Patch, staging, promotion and rollback

From `mobile`, build a Dart-only fix on the Build 5 release source plus any previously shipped patches for this release group. The commands explicitly supply each release's original version and build number. Shorebird selects the original Flutter revision and Android architecture. Keep the release's entrypoint, API configuration, lockfile and native toolchain inputs. Inspect the dry run for any native, build-flag, or asset differences. Flutter asset patching is available on the selected Flutter line, so also review intentional asset changes and patch size. Rebuild the APK for changes to Android Gradle, the Flutter engine, native plugins or their libraries, native assets, or Android resources. Changes to Dart code calling the native OCR, ONNX, OpenCV, Firebase, or SQLite APIs still require runtime smoke tests. [Patch options](https://docs.shorebird.dev/code-push/patch/) · [Patch groups](https://docs.shorebird.dev/code-push/patch-groups/) · [Patchable content](https://docs.shorebird.dev/flutter-concepts/how-flutter-builds-your-app/)

```powershell
foreach ($buildNumber in 4005, 4006, 4007) {
    shorebird patch android --patch-group android-build-5 --release-version "0.1.0+$buildNumber" `
      --build-name 0.1.0 --build-number $buildNumber --track staging --dry-run
    if ($LASTEXITCODE -ne 0) { throw "Patch dry run failed for $buildNumber" }
}
# After approval to upload a staging patch:
foreach ($buildNumber in 4005, 4006, 4007) {
    shorebird patch android --patch-group android-build-5 --release-version "0.1.0+$buildNumber" `
      --build-name 0.1.0 --build-number $buildNumber --track staging
    if ($LASTEXITCODE -ne 0) { throw "Staging patch failed for $buildNumber" }
}
```

Record the staged patch number for each release and verify each on a device or compatible emulator. After approval for stable, verify the group's latest patches still match the tested staging builds, then promote them to a limited rollout. Increase it only after reviewing results on each ABI.

```powershell
shorebird patches promote --patch-group android-build-5 --platforms android --rollout 10
shorebird patches rollout --patch-group android-build-5 --platforms android --percentage 100
```

With approval for rollback, use the group operation when the group's latest patches are the ones to withdraw. For a specific release, supply its recorded patch number instead. Clients learn of the rollback while online and switch on a later launch to an eligible previous patch or the APK's embedded code. Verify that switch on a device. Reverting Dart code cannot undo writes already made to local or remote data. For a bad APK or native dependency, ship a corrected APK with a higher code. [Rollback behavior](https://docs.shorebird.dev/code-push/rollback/)

```powershell
shorebird patches rollback --patch-group android-build-5 --platforms android
# For an individual release, after setting $patchNumber to the affected patch number:
shorebird patches rollback --release-version '0.1.0+4006' --patch-number $patchNumber --platforms android
```

## Android device verification

1. On an authorized test device, run `adb devices -l` and `adb -s $device shell getprop ro.product.cpu.abilist` with `$device` set to its serial number. Match the Build 4 and Build 5 APKs to its ABI. Use a test account. Install the published Build 4 APK on the test device if needed, sign in, set a distinctive preference, and cache a representative trip. Record `versionCode` and `firstInstallTime` with `adb -s $device shell dumpsys package com.safra.app`.
2. Run `adb -s $device install -r $build5Apk` with `$build5Apk` set to the matching signed APK from the script. Confirm installation succeeds, `versionCode` increases, and `firstInstallTime`, the test session, preferences and offline cached data persist. Check OCR on a sample document, camera and scanner flows, Firebase sign-in and FCM with a test account, and the app's normal API, App Links and offline flows. Repeat per supported ABI where hardware or an emulator is available.
3. For an approved staging patch, use a separate disposable test device or emulator. Android `shorebird preview` reinstalls the app and clears its data. Open the staged release with the commands below, using the matching release version for the device. A debug-signed preview can test patch delivery. For certificate-dependent Firebase flows in preview, use Shorebird's `--ks` and `--ks-key-alias` options with the official keystore and `file:` references for `--ks-pass` and, if needed, `--ks-key-pass`. [Android preview signing](https://docs.shorebird.dev/code-push/preview/)

   ```powershell
   shorebird preview --platform android --release-version '0.1.0+4006' --track staging --device-id $device
   adb -s $device logcat -s flutter
   ```

4. Confirm the updater log shows the expected release version and staging channel, then let the download finish while the app is open. From a second PowerShell with `$device` set, force-stop and relaunch the app using the commands below. Verify the intended Dart change and patch number while the Android `versionCode` stays the same, then repeat the native smoke tests. On the device used for the in-place upgrade, check that the official APK stays on `stable` and receives the correct patch only after approval and promotion. [Device logs](https://docs.shorebird.dev/code-push/device-logs/) · [Tracks](https://docs.shorebird.dev/code-push/tracks/)

   ```powershell
   adb -s $device shell am force-stop com.safra.app
   adb -s $device shell am start -n com.safra.app/.MainActivity
   ```

## Verification results and remaining checks

| Check | Result |
| --- | --- |
| Actual Build 4 APKs | Three matching GitHub SHA-256 hashes. `aapt` confirmed the Android versions, package, minSdk and each ABI. `apksigner` confirmed the same signing certificate on all three. |
| Signed Android compatibility builds | Passed with local Flutter 3.50.2 and Dart 3.14.2. Ran `flutter build apk --release --no-pub --target-platform <target> --build-number <code>` for all three Build 5 targets, plus `flutter build appbundle --release --no-pub --target-platform android-arm64 --build-number 4006`. These builds exercise the Gradle and native toolchains. Build 5 distribution uses the APKs produced by Shorebird after account setup. |
| Build 5 artifact inspection | All three Flutter check APKs have only their intended ABI, the expected code, the official signing certificate, `com.safra.app`, minSdk `24`, targetSdk `36`, and the production API URL in the compiled app. Each contains the same 12 native library filenames as its Build 4 counterpart, including OpenCV, ML Kit OCR, ONNX Runtime and SQLite. Each merged manifest includes the Firebase initialization provider, Internet permission and the production App Links host. The ARM64 app bundle contains only ARM64 libraries and matches the official certificate. |
| Local data compatibility | The Build 4 tag and this branch use the same Drift database and secure token storage. The offline session store still uses the same storage key and serialized fields. |
| Existing website downloads | All 13 website tests passed, including asset links, the legacy redirect and shared App Links. |
| Release script | PowerShell parsed the script. The missing-initialization check stopped before building or uploading, and the APK metadata checks matched the signed Build 4 ARM64 fixture. |
| Flutter analysis | `flutter analyze --no-pub` reported 194 diagnostics and exited `1`. The output included the existing Material API deprecations. |
| Windows host Flutter tests | `flutter test --no-pub` stopped in `dartcv4`, which needs a Windows system CMake and Visual Studio C++ toolchain. Android builds exercise their own native toolchain. |
| Shorebird configuration and signed artifacts | Pending Safra's account-owner initialization. Use `shorebird doctor` and the local build script to confirm the generated config, check the signed APKs and record their actual sizes. |
| Device upgrade and patch delivery | ADB listed no authorized device, and the local emulator acceleration check reported no hypervisor driver. The physical data-retention and staging-patch checks are pending the signed Shorebird artifacts and a test device. |

The Android build logs reported upcoming Flutter tooling requirements for Gradle, AGP and Kotlin. The existing ONNX Runtime and ML Kit plugins still apply the Kotlin Gradle plugin. The local signed Android builds completed with those warnings. Actual Shorebird APK sizes and device runtime behavior remain release verification items.
