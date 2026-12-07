# Safra post-MVP, offline, localization, and FCM integration report

## Repository and merge state

- Working branch: `integration/post-mvp-fcm-localization`.
- Initial state: an active `git merge --no-ff --no-commit` with 18 unmerged paths and the teammate's automatically merged files already staged. No reset, stash, merge abort, branch change, commit, push, or deployment was performed.
- First parent (`HEAD`): `53d03c9aa1ffd508a940715f6a295f4f39901d39` (post-MVP improvements and offline mode).
- Second parent (`MERGE_HEAD`): `c90e596555bf3953d1fe20f994ebb319eead2f39` (localization and FCM, including `e7a7864`).
- Actual `git merge-base HEAD MERGE_HEAD`: `03407b897fc868013154c488d462c3503049ffe1`. The request named `c018589` as the common baseline, but Git reports `03407b8`; `c018589` remains the previously verified stable main commit.
- Final state: 84 staged paths (including this report), zero unstaged paths, and zero unmerged paths. `MERGE_HEAD` remains present and awaits the user's merge commit.

## Conflict resolution, path by path

| Conflicted file | Resolution |
| --- | --- |
| `mobile/lib/app/app.dart` | Combined offline connectivity, session and cache listeners, reconnection feedback, locale delegates and locale state, router, and push controller attachment. Reconnection retries device registration without blocking cache refresh. |
| `mobile/lib/app/app_router.dart` | Kept role and session gates and localized the unavailable-session copy. Push routes still pass through these guards. |
| `mobile/lib/core/widgets/profile_logout_button.dart` | Kept local-only logout during outage, provider invalidation, and push cleanup. Push revocation runs while the old authenticated session is still available. |
| `mobile/lib/core/widgets/traveler_bottom_bar.dart` | Kept the unread notification badge and localized tab labels. |
| `mobile/lib/features/agency/presentation/agency_design.dart` | Kept the agency badge and notification invalidation, with localized tab labels. |
| `mobile/lib/features/agency/presentation/agency_pages.dart` | Kept the newer versioned form editor, historical reservation detail, direct attachment opening and separate Download action, and shared agency notification screen. Applied localized interface copy to these flows. |
| `mobile/lib/features/auth/register_agency_page.dart` | Kept the expanded agency fields and validation; localized labels, help, validation, and actions. |
| `mobile/lib/features/booking_form/registration_form_page.dart` | Kept the offline cache-miss state and the localized form error/retry interface. |
| `mobile/lib/features/explore/explore_page.dart` | Kept cached trip presentation and localized the saved-trip count. |
| `mobile/lib/features/notifications/notifications_page.dart` | Kept cached inbox, offline mark-read restrictions, and localized traveler-style cards and actions for both roles. |
| `mobile/lib/features/profile/profile_page.dart` | Kept the read-only traveler profile and dedicated edit route; added language and push settings and localized labels/actions. |
| `mobile/lib/features/reservations/my_reservations_page.dart` | Kept the last-synced indicator and localized title. |
| `mobile/lib/features/reservations/review_reservation_page.dart` | Kept the file-upload error handling and localized review copy. |
| `mobile/lib/features/trip_details/trip_details_page.dart` | Kept the cached-data warning and offline reservation restriction; localized the surrounding interface without translating agency-authored content. |
| `mobile/pubspec.yaml` | Combined Drift, SQLite, connectivity, storage, attachment opening, Firebase, shared preferences, and Flutter localization dependencies. |
| `mobile/pubspec.lock` | Regenerated with `flutter pub get` after merging dependencies. |
| `mobile/windows/flutter/generated_plugin_registrant.cc` | Preserved registrations for both dependency sets; generated tooling kept the file consistent. |
| `mobile/windows/flutter/generated_plugins.cmake` | Preserved both plugin groups and verified generated output. |

The larger three screen conflicts were resolved from the newer post-MVP functional implementations and then localized. Existing form/version and attachment logic was retained rather than replacing it with the earlier localized screens.

## Automatically merged files reviewed

- `mobile/lib/main.dart`: Firebase startup is now guarded so initialization failure does not prevent `runApp` or offline content access. Shared preferences still supply persisted language and push preferences.
- `mobile/lib/data/repositories/notifications_repository.dart`: the teammate's request sent `firebase_installation_id` and `locale`, while the existing backend requires `fcm_token` and `platform`. The client now sends the backend's actual schema. An isolated request-contract test checks this.
- `mobile/lib/features/notifications/push_controller.dart`: uses the existing token backend contract, retries on reconnection/resume, invalidates the shared notification provider, avoids duplicate in-flight registration for the same token, and checks the notification recipient before routing. It no longer references the removed agency-specific notification provider.
- `mobile/lib/app/session_gate.dart`, `mobile/lib/providers/api_providers.dart`, and `mobile/lib/providers/offline_cache_providers.dart`: existing account-scoped cache, offline identity restoration, session gates, and repository wiring remain. The push controller uses one shared inbox state.
- `mobile/lib/core/widgets/safra_page_header.dart` and role bottom bars: localization and RTL behavior coexist with the current branding and badge layouts.
- `mobile/android/app/build.gradle.kts`, `AndroidManifest.xml`, `MainActivity.kt`, Android Firebase config, and backup/data-extraction rules: package, namespace, activity, Firebase client, notification permission/channel, and cache-backup restrictions align.
- `mobile/ios/Runner.xcodeproj/project.pbxproj`, `Info.plist`, and entitlements: bundle ID and Firebase options align in source; iOS signing/APNs and physical delivery were not verified on this Windows host.
- `mobile/macos/Flutter/GeneratedPluginRegistrant.swift`: contains the union of the dependency registrations after package resolution.
- Reservation detail, form, and attachment repositories: no private signed URL was added to the offline cache; attachment access still requests a fresh authorized backend URL and uses a separate storage client without the Safra bearer token.

## Preserved functionality and behavior

- Post-MVP: published expedition form editing; draft/publish version workflow; stable field keys and historical form answers; revision conflicts; agency-only attachment access; direct PDF/image opening and distinct download; expanded agency registration; dedicated traveler editing; shared notification UI.
- Offline: Drift database and generated schema, secure session identity, account/role/backend isolation, cached read-only screens, offline banners/empty states, last-sync times, blocked mutations, reconnection refresh, logout cache lifecycle, and Android backup restrictions. No offline mutation queue was added.
- Teammate: English/French/Arabic locale persistence and RTL, generated ARB classes, catalog/date/status translations, language setting, Firebase client configuration, push permission preference, foreground/local notification handling, background/tap routing, and token cleanup.
- Integration decisions: the backend token schema remains authoritative. The mobile app uses the currently deprecated FCM token methods because the backend has no Firebase Installation ID endpoint. The Android/iOS installation-ID opt-in flags were removed to avoid mixing incompatible registration modes. This is a compatibility bridge, not a new backend contract.

## Localization coverage

The existing ARB/`LocalizedText` architecture now covers offline and backend-unavailable banners, reconnection feedback, cache-miss/empty states, last synchronization with day/time placeholders, saved-trip count, offline action restrictions, attachment open/download/error copy, form publication/draft messages, the new agency profile fields, and traveler edit actions. All new keys exist in English, French, and Arabic. `flutter gen-l10n` and the translation lookup generator completed, and the catalogs were checked for matching keys. Agency/traveler-authored text, filenames, labels saved in form history, and names remain unchanged rather than being translated as interface copy.

The additional `mobile/tool/build_translation_lookup.mjs` mirrors the existing Python generator so the lookup can be regenerated on this Windows machine where Python is unavailable. It produces the same lookup structure from the English ARB catalog.

## Dependencies, platform identity, and security

- `flutter pub get` resolved the combined dependency graph. No Drift schema changed in this merge, so its generated database code was not regenerated and remains identical to the first parent.
- Android `applicationId` and namespace are `com.safra.app`, `MainActivity` is in `com.safra.app`, and `google-services.json` contains a matching Android client whose app ID matches `firebase_options.dart`. The manifest has `POST_NOTIFICATIONS`; backup and device-transfer rules exclude files, databases, and preferences. The iOS bundle ID is also `com.safra.app` in the project and Firebase options.
- Changing from `com.example.mobile` to `com.safra.app` creates a different installed application identity. Existing secure storage, SQLite cache, and sessions do **not** migrate automatically. Existing users will need to sign in again and refresh offline content; the two Android packages may coexist. This requires an explicit release/migration decision before distribution.
- Push registration uses the authenticated `/me/push-devices` endpoint and stores the returned device ID in memory. Logout revokes before server logout where reachable, then deletes the local token; recipient IDs and role-gated routes limit account crossover. Offline revocation cannot be confirmed until a server is reachable, and native background notification privacy still needs device verification.
- The Firebase Android configuration is client configuration, not a service-account secret. No server credential was added; no production database, storage, or service was accessed or changed.

## Verification

| Check | Result |
| --- | --- |
| `flutter pub get` | Passed; lockfile regenerated. |
| `flutter gen-l10n` | Passed after catalog additions. Flutter needed local Dart cache access outside the workspace sandbox. |
| `node tool/build_translation_lookup.mjs` | Passed. |
| English/French/Arabic ARB key comparison | Passed; no missing keys. |
| `flutter analyze --no-pub` | Passed with no issues on the final source. |
| `flutter test --reporter compact` | Passed, 109 tests, including new push-contract, Arabic offline, French form editor, and French attachment tests. |
| `flutter build apk --debug` | Passed, including a final incremental build after the last push status adjustment. Only a local debug APK was generated. |
| `pytest tests/unit` | Could not execute: `pytest` (and Python) are absent from PATH and no backend virtual environment is present. |
| Isolated backend integration tests | Not run: no isolated PostgreSQL test environment is configured. The existing Neon test reads `DATABASE_URL` and was deliberately not run to avoid touching production. |
| `git diff --name-only --diff-filter=U`, `git ls-files -u` | Empty; all 18 conflicts resolved. |
| `git diff --check`, `git diff --cached --check` | Passed. |
| Conflict-marker scan | Passed for affected mobile source, tests, platform files, and dependency manifests. |

Existing Flutter tests emit a nonfatal `tap()` hit-test warning in `profile_lifecycle_test.dart` and a Drift warning when a test creates multiple `LocalCacheDatabase` instances. Both appeared before the new final tests and did not fail the suite. The initial unmerged tree could not provide a meaningful clean compilation baseline; analysis initially exposed integration errors in push provider wiring and imports, which were corrected.

## Remaining limitations and physical-device verification

1. End-to-end FCM delivery was **not** verified. The repository contains token registration, inbox endpoints, and client message handling, but no backend notification sender/worker was found. Confirm the intended delivery infrastructure and credentials before claiming push delivery works. The Firebase token API used for the existing backend contract is deprecated in `firebase_messaging` 17; a future coordinated backend/client migration to installation IDs is needed before its removal.
2. Backend unit and isolated integration tests remain unexecuted in this environment because Python/pytest and an isolated PostgreSQL test instance are unavailable. Run them before merging or deploying backend changes from the first parent.
3. On physical Android and iOS devices, verify permission prompts, registration and token refresh, foreground/background/terminated notifications, cold-start deep links, logout/account switching, offline reconnection, and attachment open/download with actual platform viewers. Verify APNs entitlements and iOS signing on macOS.
4. Test an upgrade/install strategy for the changed Android application ID. Existing local data will not follow the new package automatically.

## Review readiness

The merge is resolved and staged for code review, with no merge commit made. Flutter analysis, tests, and Android debug build pass as recorded above. Approval for the merge commit should account for the unrun backend tests, unverified physical-device FCM behavior, the missing sender/worker, and the app-ID migration decision. No production deployment or migration was performed.
