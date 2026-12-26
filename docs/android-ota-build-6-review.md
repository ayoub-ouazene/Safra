# Android OTA compatibility and project review · 26 December 2026

**Keep the current patch off Build 5.** The ARM64 candidate uses five Material glyphs absent from the installed font. Its OCR binary also differs from the installed one. Even a successful artifact download would leave these compatibility problems. Other Dart changes that fit Build 5’s original native and asset surface can be assessed separately.

## Evidence from the staging attempt

| Release | Archived APK and exported AAB | Staging result |
| --- | --- | --- |
| ARM32 `0.1.0+4005` | Identical OCR payload across both containers, SHA-256 prefix `1dcc1f2dc4ed` | 523 native differences. The CLI created local patch artifacts. |
| ARM64 `0.1.0+4006` | Identical OCR payload, `e9c1c3ff45fb` | 463 native differences. The candidate OCR hash starts with `15bc8e176146`. |
| x86_64 `0.1.0+4007` | Identical OCR payload, `f8471d1dfe85` | The group stopped before this ABI. |

All three original manifests identify Shorebird **1.6.162**, Flutter **3.50.4** and revision `6ca4322a606c51d0dc77c709144e9cf9fa49b0fd`. The installed CLI checkout matches. The tracked Android project, dependency manifest and lock matched the Build 5 tag at investigation time. The installed `dartcv4 2.2.2` hook builds OpenCV with CMake. Its Android hook input used NDK `28.2.13676358` and API 24. Both ARM64 binaries contain the same build timestamp but embed different Git revisions, `375143a-dirty` and `021a9f0-dirty`. The diff includes function code and read-only data. A matching dependency version alone cannot establish binary equivalence.

Build 5 used the default icon tree shaker. All three release fonts have SHA-256 prefix `6f8cbcc7e801` and contain 144 mapped glyphs. The failed ARM64 candidate has 149. Its additional code points are `E14B`, `E5F9`, `E5FA`, `E5FD` and `EF7F`. The staging CLI explicitly reported that the changed font would be omitted.

The ARM64 artifact URL was signed at **14:42:50 UTC** with a one-hour lifetime. The failed request in `1798295343916_shorebird.log` was at **16:52:21 UTC**, over an hour after expiry. Earlier downloads succeeded. The log contains no storage response body or evidence of a completed group publication. Each future check requests a single release and runs with closed stdin so warning prompts cannot idle until expiry. A retry must obtain a fresh URL. [Shorebird patch guide](https://docs.shorebird.dev/code-push/patch/) · [Troubleshooting](https://docs.shorebird.dev/code-push/troubleshooting/)

## Reproducing Build 6

Proposed build numbers are **4008** (ARM32), **4009** (ARM64) and **4010** (x86_64), under `android-build-6`. Retain the original Build 5 distribution APKs in immutable release storage. Place them under `mobile/build/shorebird-android/android-build-5`. The tool pins their complete SHA-256 hashes, the dependency lock, app manifest and Dart OCR binding sources. A dependency or OCR upgrade requires review of these pins and a new native baseline.

From `mobile`, activate `cms` and resolve packages using the release SDK’s `flutter pub get --enforce-lockfile`. The helper checks the SDK revision from the generated package map. Use the existing Windows Android signing setup and Shorebird 1.6.162 on PATH. Run commands one at a time in the checkout.

```powershell
# Exercise the real build hook against each verified original library.
foreach ($abi in 'armeabi-v7a','arm64-v8a','x86_64') {
    python tool/ota/android.py verify $abi
    if ($LASTEXITCODE) { throw "Hook check failed for $abi" }
}
# Prepare the three local signed exports when a release build is authorized.
./tool/build-shorebird-android.ps1
# After the Build 6 releases exist on Shorebird, dry-run each member separately.
python tool/ota/android.py patch-check arm64-v8a
```

Release and patch commands use `--no-tree-shake-icons`. An Android-only hook bundles the verified native binary under the original FFI asset ID. The Dart implementation, ML Kit, ONNX and camera plugins remain part of the app. The helper stages the reviewed package in `.dart_tool/safra-ota`, temporarily selects it in the build package map and restores the map on exit. An interrupted build may leave `.dart_tool/pre-ota-package-config.json`. Once the build process has stopped, restore that file as `package_config.json` before retrying. Ordinary app development uses the upstream package.

The release wrapper checks the signed APK, AAB, full SDK font and release metadata. Keep each export for future comparisons. The patch check compares the candidate AAB’s Android module, including DEX, resources, native libraries and assets, against that ABI’s original Build 6 AAB. Dart AOT code is the permitted difference. The explicitly selected `stage` mode repeats this check before sending to the staging track. Keep production promotion separate. No compatibility override flags are used.

## Attached project review

| Findings | Changes |
| --- | --- |
| 1–3 · Payments, ended trips, stale admin tabs | Payment reconciliation and webhooks reload and lock checkout then agency. Each paid checkout extends once. Edit, withdrawal and agency decisions check the locked trip deadline, including equality. Admin decisions require the exact submission ID displayed. |
| 4 and 10 · Identity and verification | Camera lifecycle transitions serialize controller release and initialization. Reader and photo cleanup wait for in-flight capture. Rejected agencies see the correction reason in their private profile. The dashboard labels its visibility. |
| 5, 8 and 9 · Agency dashboard and navigation | One owner-scoped activity request returns whole-agency pending requests, confirmed seats and the latest five reservations. Missing trip management links show a localized message and a route to Trips. |
| 6, 7 and 11 · Traveler and agency flows | Editing capacity preserves the traveler input and shows an over-capacity error. Explore keeps its pagination offset and cards on failure, offers retry and reschedules departure checks. Switching to sign-in carries the return destination through the existing router validation. |
| 12–15 · Prices and tests | Both website trip pages use one two-decimal formatter. Widget fixtures include the matching participant and advance through repeating auth animations in bounded steps. Applied the 17 reported Dart fixes. |

Deploy the compatible backend with the dashboard before updating the mobile client. Existing reservations and reviews require no data migration for these fixes.

## Verification and limits

All three ABIs passed the standalone Dart hook check and a local release-mode Gradle AAB packaging check with Shorebird Flutter 3.50.4. Each packaged OCR library matched its original SHA-256, and each packaged font matched the full SDK font. The pre-existing failed ARM64 candidate was restored after each bundle check.

The Conda `cms` backend suite passed **446 tests**, including stale checkout and agency state, exact trip deadlines and totals across eleven trips. The website passed **15 tests**. Dart library analysis completed with 99 informational diagnostics and zero errors or warnings. The backend fixture exercises stale reads in separate database sessions. Simultaneous PostgreSQL lock contention and live payment callbacks remain unverified.

All **56 affected Flutter tests** passed across the verification runs. The combined run passed 54 and exposed two off-screen test taps. The corrected auth navigation and Explore retry suites passed all three tests on rerun. The broader signup test also exposed server-side field errors appearing on the ID step. Both email and Google agency signup now return to the editable fields when the server rejects one.

The Windows widget entry point is `tool/test-widgets.ps1`. It uses the existing package resolution, keeps SQLite’s hook enabled and isolates host OCR for UI tests. Full native Windows OCR tests need CMake on PATH and Visual Studio C++ Desktop build tools with a Windows SDK. Device camera permission, background/resume, interrupted recognition and a subsequent successful rescan still require an Android device. Use a test ID and keep its images and text out of logs.

A server-backed Build 6 patch dry run and device OTA installation require an uploaded Build 6 release. The local checks created verification AABs. No APK or patch was published.

## Integration with origin/main

The local feature branch `feature/build-6-review-integration` fast-forwarded from `021a9f0` to `7ff3172`, incorporating PR #123 (UI and website) and PR #125 (consent-based live traveler location). Git reapplied the uncommitted review fixes without textual conflicts. The pre-integration recovery stash is `e90d889`. Local main remains at `021a9f0`.

Build 6 must include the teammate’s native Android location service and manifest permissions in its initial release. The integrated backend also requires Alembic revision `20261226_0029` after `20261226_0028` for revocable trip-location shares. The release signing configuration, dependency lock and pinned OCR inputs carried forward.

Post-integration verification passed 447 backend tests in `cms` and 15 website tests. Across 13 Flutter suites, 97 cases passed in the first run and the remaining four auth cases passed on rerun after adapting their taps to the redesigned scrollable welcome page. Coverage includes the new consent and Pro eligibility checks, location sharing, reminders, trip management and the earlier review fixes.
The integrated ARM64 release-mode AAB compiled the new Kotlin location service and passed the Build 6 OCR and full-font byte checks. ARM32 and x86_64 packaging results above predate this integration. Physical-device location sharing and server-backed Shorebird delivery remain unverified.
