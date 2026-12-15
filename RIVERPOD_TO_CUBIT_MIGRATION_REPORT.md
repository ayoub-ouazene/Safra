# Safra | Riverpod to Cubit migration

15 December 2026 · Sprint 1 · Local review copy

## Outcome and scope

Safra now uses Flutter Bloc for state management. All 162 automated tests passed. Flutter analysis still exits 1 on the same 104 SDK deprecation notices found at baseline. The debug APK built with the project's documented Android dependency validation flag. Physical Android testing, live FCM delivery and visual sign-off remain open.

The migration covers the Flutter app, tests, dependencies, the existing Flutter guide and two review documents. Backend, web, deployment, database schema, credentials, Firebase configuration, assets, native splash resources and the published APK have no changes. No release was published.

## Recovery and Git checks

| Check before editing | Result |
| --- | --- |
| Workspace | `C:\Ayyoub\Safra` |
| Branch | `feature/riverpod-to-cubit` |
| Initial status | Clean, including untracked files |
| HEAD and `feature/final-version` | `71e9243795de32e66592f17e1179750bdfe2e666` |
| `backup/before-cubit-migration` and local tracking ref `origin/backup/before-cubit-migration` | Same full hash as HEAD |
| Reference inspected with Git show, grep and diff | `origin/Cubits` at `b6a47c9ac4b484a57fac3fa14380374277e6713d` |

The remote-tracking names above are local Git refs. No branch switch, merge, commit, push, stash operation or backup modification occurred. The baseline remains recoverable from the named refs. Work is unstaged on the authorized branch. No OAuth changes were integrated.

## What the reference branch contributed

The comparison against the release baseline covered 82 mobile files. The reference contains Cubits for authentication actions, session, locale, connectivity, Explore, trip details, profile, reservations and agency catalogs. It combines repository and Bloc injection with Riverpod reads. Its application still uses Riverpod for router ownership, shared preferences, session construction, API and cache dependencies, agency actions and queries, push setup and numerous widgets. There are 39 library files referencing Riverpod in that branch.

The reference retains Drift, revalidation of observed cache entries, reconnect push synchronization, account cleanup, translations and Firebase event handlers. It bridges a session stream to a GoRouter listener. These findings come from source inspection. No device execution of the reference branch was performed. Its mixed ownership, capture of repositories through nonreactive reads, duplicate auth code paths, and incomplete disposal and stale-response guards make wholesale adoption risky. The baseline includes the newer startup animation, Android launch assets, destination readiness for deep links and splash tests. The older reference does not include them.

Adapted pieces include the auth operation/status model, repository calls and field errors, Explore filters and request generations, the session snapshot concept, and nullable locale persistence. The current session logic uses a synchronous value listener for routing and cache invalidation. The existing connectivity and FCM services retain their lifecycle responsibilities. The original screens, layout code, validation, role routing, API client, data models and repository implementations remain the behavioral reference. No directory replacement or branch merge was used.

## Original architecture and migration plan

The initial scan found Riverpod references in 46 library files and 30 test files. There were 55 named provider declarations. The app bootstrapped preferences through a scope. Consumer widgets watched futures and read repositories, and state notifiers tracked mutations. Several providers existed only to turn ChangeNotifier callbacks into invalidations. Tests supplied overrides and listened through containers. The generated Dart database file belongs to Drift. No Riverpod generator output or active StreamProvider, NotifierProvider or AsyncNotifierProvider was found.

The migration sequence was to verify recovery and baseline behavior, separate dependency ownership from reactive state, migrate session and router wiring, replace cache invalidation, migrate traveler and agency flows, integrate locale and push settings, then port tests and verify the final graph. The mapping below records the implemented replacements. Provider names in the left column are historical.

| Original provider or mechanism | Replacement and lifecycle |
| --- | --- |
| ProviderScope, Ref, WidgetRef, Consumer widgets | `SafraDependencies`, ordinary Flutter widgets, typed reads and subscriptions, BlocBuilder, BlocConsumer, BlocListener and context.select |
| sharedPreferencesProvider, localeControllerProvider | Preferences still come from main. LocaleCubit restores and writes the saved language. |
| startupContentReadyProvider, startupRouteReadyProvider | StartupCubit tracks landing readiness and the exact deep-link route. |
| sessionGateProvider, sessionProvider, appRouterProvider | SessionCubit verifies the session and exposes a stable refresh listener. AppServices owns one router. The unused secondary session future was retired. |
| tokenStorageProvider, apiClientProvider, dioProvider, authRepositoryProvider | ApiClient and SessionCubit retain the existing secure-storage defaults. AppServices supplies the shared client, its Dio instance and AuthRepository. |
| connectivityServiceProvider, connectionStatusProvider | AppServices owns ConnectivityService. ListenableBuilder and app lifecycle callbacks observe its live status. |
| localCacheDatabaseProvider, offlineCacheProvider, offlineAccountProvider | AppServices owns LocalCacheDatabase and OfflineCacheService. The current account comes from verified session ID and role. |
| cacheRevisionProvider, cacheCollectionRevisionProvider, lastSyncedProvider | CacheChanges separates timestamp updates from collection updates. A scoped LoadCubit reads validated DateTime values per CacheScopeKey. |
| tripsRepositoryProvider, exploreTripsProvider, tripDetailsProvider | TripsRepository, page-owned TripExploreCubit and a trip-ID LoadCubit. The unused Explore family was invalidated but had no active reader. The live search keeps the baseline query options. |
| profileRepositoryProvider, identityProvider, travelerProfileProvider | ProfileRepository, IdentityCubit and TravelerProfileCubit. Identity and profile can resolve independently for registration and editing. |
| residenceWilayasProvider, _profileWilayasProvider | WilayasCubit shares the immutable catalog source and supports retry. |
| localNotificationPreferenceProvider | Unused local flag removed. The live device preference remains in PushController. |
| formsRepositoryProvider, publicRegistrationFormProvider | FormsRepository and a scoped LoadCubit keyed by trip ID. |
| filesRepositoryProvider, attachmentOpenerProvider | FilesRepository and AttachmentOpener remain injectable services for uploads, downloads and native opening. |
| reservationsRepositoryProvider, myReservationsProvider, reservationDetailsProvider | ReservationsRepository, ReservationsCubit and a reservation-ID LoadCubit for details and waiting-list reads. |
| announcementsRepositoryProvider, tripAnnouncementsProvider | AnnouncementsRepository and a trip-specific LoadCubit. |
| notificationsRepositoryProvider, notificationsProvider, pushControllerProvider | NotificationsRepository, NotificationsCubit and one app-owned PushController. The unread badge selects its count. |
| _agencyOwnerProvider, agencyRepositoryProvider | AppServices checks the active agency role and owner ID before returning the repository. Unauthorized access throws 403. |
| agencyProfileProvider, agencyTripsProvider, agencyTripProvider | AgencyProfileCubit and AgencyTripsCubit. Individual trips are selected from the current list by ID. |
| agencyRecentReservationsProvider | RecentReservationsCubit observes agency trips and reservations. The dashboard still combines up to ten trips and displays the newest five requests. |
| agencyReservationsProvider, agencyReservationProvider | Scoped LoadCubit instances keyed by trip and status, or by reservation ID. |
| agencyParticipantsProvider, agencyWaitingListProvider | Trip-scoped roster and waiting-list LoadCubit instances. |
| agencyCoverProvider, agencyFormProvider | Scoped LoadCubit instances for covers and versioned registration forms. |
| agencyAnnouncementsProvider | The baseline only invalidated this unobserved list. AgencyActionsCubit publishes through the repository and retains announcement and inbox invalidation. |
| agencyActionProvider, agencyReservationMutationProvider | AgencyActionsCubit handles writes. AgencyDecisionsCubit tracks busy booking IDs, suppresses duplicate decisions and refreshes dependent data. |
| AsyncValue, .future, watch/read/listen, invalidation and autoDispose | LoadState, ensureLoaded, refresh, synchronous cache signals and account resets. Route keys and BlocProvider ownership dispose detail requests and subscriptions. |
| ProviderContainer, test overrides and uncontrolled scopes | TestServices and testTree inject typed fixtures. Unit tests observe Cubit state, real repositories and request logs. |

## State and dependency ownership

`main.dart` initializes Flutter, Firebase, the background handler and preferences. `lib/app/dependencies.dart` wires lazy repositories and shared Cubits. AppServices retains a single session, router, client, cache and push controller per app and releases created resources in reverse order. Widgets own text fields, form validation, navigation, dialogs, progress presentations and transient UI state. Repositories still own persistence, API calls and cache policy.

There are **16 concrete Cubit classes**, counting the reusable generic LoadCubit once. Each keyed screen creates only the instance it needs.

| Cubit | State and responsibility |
| --- | --- |
| AuthCubit | AuthState carries operation, idle/submitting/succeeded/failed status and an optional error for login and both registrations. |
| SessionCubit | SessionSnapshot pairs user ID with checking, guest, traveler, agency or unavailable. It owns expiry, checks and logout coordination. |
| LocaleCubit | Nullable Locale for device language, English, French or Arabic. |
| StartupCubit | StartupState combines initial content readiness and a destination path. |
| TripExploreCubit | TripExploreState tracks filters, result items, status, pagination, totals, errors and visible data during refresh. |
| LoadCubit<T> | LoadState<T> records value presence, progress, error, stack trace and request generation. Empty lists and successful null results remain distinct from loading. |
| IdentityCubit | LoadState of Identity for the profile and registration form. |
| TravelerProfileCubit | LoadState of TravelerProfile with profile saves and refresh. |
| WilayasCubit | LoadState of the shared list of AgencyCatalogOption values. |
| ReservationsCubit | LoadState of ReservationListItem lists with submit, edit and withdrawal actions. |
| NotificationsCubit | LoadState of AppNotification lists, individual read and mark-all-read actions. |
| AgencyProfileCubit | LoadState of the verified owner's AgencyProfile. |
| AgencyTripsCubit | LoadState of AgencyTrip lists used by dashboard, editor and management views. |
| RecentReservationsCubit | LoadState of recent AgencyReservation lists. |
| AgencyActionsCubit | A record of submission and failure for profile, expedition, draft, publication, announcement and image actions. |
| AgencyDecisionsCubit | An immutable set of pending reservation IDs for independent moderation actions. |

## Behavior preserved and verification boundaries

### Authentication, redirects and startup

AuthCubit uses the existing AuthRepository. The UI does not grant a role after submitting credentials. ApiClient stores tokens, serializes refresh operations, cancels obsolete session generations and signals changes. SessionCubit checks the active account, keeps the expiry timer and restores the bounded secure offline session on eligible failures. A verified owner ID remains necessary for agency repository access. Logout detaches push before local or remote sign-out. The account listener clears the previous user's cache on logout or replacement.

GoRouter reads the current snapshot through one stable listener. No router rebuild is needed when locale or session changes. The existing return-path checks and role restrictions are retained. StartupCubit marks content readiness after a frame, including reservation, trip and announcement destinations. Flutter animation code, the brand asset and platform launch resources were preserved.

### Drift, cache isolation and reconnection

SQLite tables, migrations, cache keys, snapshot validation, sanitization, storage serialization, the observed-key limit and retention policy are unchanged. The existing service distinguishes a disconnected interface from an unreachable backend. When online, repositories read through the cache. When offline, validated saved data remains available and unavailable writes stay blocked. An advisory health-check failure still permits a successful real request.

A normal cache save signals timestamps only. Explicit invalidation and background synchronization signal affected collections. Cubits keep prior data during refresh, reject outdated generations and drop previous values on 401, 403, 404 or 410. Account resets clear private state immediately. Write coordination checks collection revisions so a repository invalidation and its UI action do not each request another refresh. Pull-to-refresh awaits the updated read. On recovery the app rechecks the session without replacing the active screen, synchronizes observed data, retries push setup and updates sync labels. No offline write queue was introduced.

### Traveler and agency operations

The search page retains debouncing, sorting, pagination and filter parameters. The public form, companion fields, files, review, idempotent submission, edits, withdrawals, waiting lists, announcements, profile and inbox use the existing models and layouts. Agency screens retain catalog selection, capacity and date handling, editing, publishing, cancellation, versioned forms, media replacement, roster, waiting list, reservation decisions, attachments and notifications. The UI still handles dialogs, native file selection, scroll positions, validation and localized error messages. Visual identity on physical hardware requires the checks below.

### Localization and notifications

LocaleCubit restores `safra.language`, updates MaterialApp immediately and supports clearing the preference. Supported locales, ARB content, translations, generated resources and RTL behavior are unchanged. Firebase initialization, the top-level background entry point, native configuration, permissions, token refresh, foreground display, pending taps, recipient checks, device revocation, account switching and registration retry remain in the existing services. Push-triggered invalidations route through CacheChanges. The account and lifecycle observers, timers and message subscriptions have explicit cleanup. Live delivery and device settings require an Android device.

## Dependencies and verification

Direct dependencies changed only by replacing `flutter_riverpod ^2.6.1` with `flutter_bloc ^9.1.2` and adding `bloc_test ^10.0.0` for tests. Flutter resolved flutter_bloc 9.1.3, bloc 9.2.3 and bloc_test 10.0.2. The transitive package `provider 6.1.6` is used by flutter_bloc. The lockfile and resolved graph contain no Riverpod or state_notifier packages. No SDK, Android plugin or database version was upgraded.

| Verification from mobile | Before | After |
| --- | --- | --- |
| Flutter analysis | 104 informational deprecations, no errors or warnings | Same counts and categories. Exit 1 because informational issues are fatal by default. |
| Complete Flutter test suite | 156 passed | 162 passed, zero failures |
| Dependency resolution and compact graph | Existing resolution used | Both commands exited 0. No Riverpod entries. |
| Formatting | Existing working tree | 76 changed Dart files checked. Final formatter run changed zero files. |
| Git whitespace check | Clean tree | Passed |
| Default debug APK | Previous reports documented AGP mismatch | Failed at Flutter's version check before compilation |
| Debug APK with documented validation flag | No new baseline APK built | Passed, final build took 47.0 seconds |

The 104 notices cover 85 deprecated Material imports, ten GlobalMaterialLocalizations references and nine GlobalCupertinoLocalizations references. Resolving them would involve an unrelated Flutter UI migration. No analyzer exclusions, suppression flags or disabled tests were added. The baseline required access to the installed SDK cache. Two overlapping baseline attempts caused a temporary native test asset copy collision. The complete baseline run finished with 156 passes. During migration, widget tests caught incorrect Listenable injection, and the isolated signup fixture needed separate auth wiring. Those were fixed before the final full runs. The existing profile lifecycle test now verifies that a save really starts before leaving the screen, addressing a baseline missed-tap warning.

The cached API test now checks targeted Cubit refreshes, unchanged unrelated state, stable repository instances and zero extra offline HTTP calls. Repositories survive invalidation. The six additions in `mobile/test/features/cubit_transitions_test.dart` exercise loading, retained data and denial, stale requests across accounts and close, overlapping searches, duplicate sign-in with server role verification and logout, the agency create/edit/publish/cancel sequence and traveler submit/edit/withdraw. The latter two verify request counts using the repository and in-memory Drift. The existing suite covers concurrent token rotation, secure session recovery, redirects, cold links and splash timing, cache persistence and reconnection, localization, settings, push filtering and account transitions. Automated tests use simulated backends and platform fixtures.

Commands used for verification included the following.

```powershell
flutter pub get
flutter pub deps --style=compact
flutter analyze
flutter test --reporter expanded
flutter analyze --no-pub
flutter test --no-pub -r expanded
flutter build apk --debug --no-pub --dart-define=SAFRA_API_URL=https://safra-woad.vercel.app/api/v1
flutter build apk --debug --no-pub --dart-define=SAFRA_API_URL=https://safra-woad.vercel.app/api/v1 --android-skip-build-dependency-validation
```

The final analysis and test reruns used the already resolved dependencies. Source and test scans checked imports, scopes, consumers, refs, notifier and future providers, async values, generated Dart, lockfile and both Dart package manifests. The compact dependency graph was checked separately. **Riverpod is fully removed from the active mobile implementation and dependency graph.**

### Android build and remaining limitations

The installed Flutter 3.50.2 SDK requires Android Gradle Plugin 9.1.1 or higher. Safra declares 9.1.0 in `mobile/android/settings.gradle.kts`. Gradle 9.3.1 also produced a future support warning. The documented debug command from `POST_REGRESSION_FIX_VERIFICATION_REPORT.md` and the stability reports bypasses the version check. This leaves the ordinary build incompatibility unresolved. An Android toolchain update belongs in a separate review.

- Local debug artifact at `mobile/build/app/outputs/flutter-apk/app-debug.apk`, 202,218,394 bytes.
- SHA-256 `D9124A958247A97ED75404FF60B3CE8F205C82DF0938EDC9882214A9B759A665`.
- APK archive inspection found AndroidManifest.xml, classes.dex, the Flutter kernel and the current 68,363-byte splash mark. The artifact is ignored by Git.
- The production API URL was supplied at build time. No production writes or release publishing were performed. `web/public/downloads/safra.apk` was untouched.

## Physical Android checklist before approval

Use approved test accounts and disposable test data. These are outstanding manual checks. No physical-device run or live external-service verification is claimed.

- [ ] Compare the existing and migrated app on the same device. Check the native launch, logo animation, fonts, spacing, transitions, bottom bar, keyboard and back navigation. Test cold launches signed out and signed in.
- [ ] Register and sign in as each role. Test wrong credentials, session restoration, expired access and refresh tokens, offline expiry, protected deep links and logout. Confirm the other role's routes and private records are inaccessible.
- [ ] Filter and page through real trips. Inspect details, complete dynamic questions, attach a file, add companions and submit once. Verify edits, waiting-list withdrawal, cancellation requests and status history.
- [ ] As an agency, create and edit a test trip, set locations, upload and replace its cover, draft and publish the form, publish the trip, manage requests, check the roster and waiting list, announce an update and exercise approved cancellation paths.
- [ ] Warm the cache, force-stop, enable airplane mode and reopen. Verify saved screens, missing-cache states, timestamps and disabled writes. Test a backend outage separately from no network. Reconnect and confirm refreshed records without duplicated requests or navigation loss.
- [ ] Change accounts after working offline. Confirm previous profile, reservation, file and notification data never appear under the new user. Confirm deleted or denied items cannot return from cache.
- [ ] Switch English, French and Arabic while navigating, restart in each, verify Arabic RTL, then restore the device language.
- [ ] Grant and deny notification permission, disable the Android channel, opt in and out, and test delivery in foreground, background and terminated states. Verify cold and warm tap destinations, read badges, token rotation, reconnect retry, logout revocation and registration under the next account.
- [ ] Check real uploads, attachment opening, location selection, live endpoint compatibility and visual parity before release approval. Keep the debug APK private.

## File inventory and final Git state

All paths are relative to the repository root. Git reports 68 modified files, 15 removed files and 11 untracked mobile files. No files are staged. Both review documents exist locally and are ignored by the repository's existing `/*.md` rule. They will need explicit inclusion if you want them in a future commit. Generated localization sources have no content differences from the baseline.

### New mobile files

- `mobile/lib/app/dependencies.dart`
- `mobile/lib/app/locale_cubit.dart`
- `mobile/lib/app/session_cubit.dart`
- `mobile/lib/core/state/load_cubit.dart`
- `mobile/lib/core/storage/cache_changes.dart`
- `mobile/lib/features/agency/agency_cubits.dart`
- `mobile/lib/features/auth/auth_cubit.dart`
- `mobile/lib/features/explore/trip_explore_cubit.dart`
- `mobile/lib/features/shared_cubits.dart`
- `mobile/test/features/cubit_transitions_test.dart`
- `mobile/test/support/test_services.dart`

### New review documents

- `CUBIT_PRESENTATION_REFERENCE.md`
- `RIVERPOD_TO_CUBIT_MIGRATION_REPORT.md`

### Modified

- `mobile/documents/FLUTTER_GUIDE.md`
- `mobile/lib/app/app.dart`
- `mobile/lib/app/app_router.dart`
- `mobile/lib/app/startup_splash.dart`
- `mobile/lib/core/network/connectivity_service.dart`
- `mobile/lib/core/widgets/language_setting_tile.dart`
- `mobile/lib/core/widgets/last_synced_label.dart`
- `mobile/lib/core/widgets/profile_logout_button.dart`
- `mobile/lib/core/widgets/push_setting_tile.dart`
- `mobile/lib/core/widgets/safra_bottom_bar.dart`
- `mobile/lib/features/agency/presentation/agency_design.dart`
- `mobile/lib/features/agency/presentation/agency_pages.dart`
- `mobile/lib/features/agency/presentation/attachment_opener.dart`
- `mobile/lib/features/announcements/trip_announcements_page.dart`
- `mobile/lib/features/auth/login_page.dart`
- `mobile/lib/features/auth/register_agency_page.dart`
- `mobile/lib/features/auth/register_traveler_page.dart`
- `mobile/lib/features/booking_form/dynamic_answers.dart`
- `mobile/lib/features/booking_form/registration_form_page.dart`
- `mobile/lib/features/explore/explore_page.dart`
- `mobile/lib/features/filters/filter_page.dart`
- `mobile/lib/features/notifications/notifications_page.dart`
- `mobile/lib/features/notifications/push_controller.dart`
- `mobile/lib/features/profile/profile_page.dart`
- `mobile/lib/features/profile/traveler_contact_fields.dart`
- `mobile/lib/features/reservations/edit_reservation_page.dart`
- `mobile/lib/features/reservations/my_reservations_page.dart`
- `mobile/lib/features/reservations/request_submitted_page.dart`
- `mobile/lib/features/reservations/reservation_details_page.dart`
- `mobile/lib/features/reservations/review_reservation_page.dart`
- `mobile/lib/features/reservations/waiting_list_page.dart`
- `mobile/lib/features/shell/traveler_shell.dart`
- `mobile/lib/features/trip_details/trip_details_page.dart`
- `mobile/lib/main.dart`
- `mobile/pubspec.lock`
- `mobile/pubspec.yaml`
- `mobile/test/app/cached_api_flow_test.dart`
- `mobile/test/app/offline_banner_lifecycle_test.dart`
- `mobile/test/app/offline_session_test.dart`
- `mobile/test/app/session_gate_test.dart`
- `mobile/test/app/startup_splash_test.dart`
- `mobile/test/core/last_synced_label_test.dart`
- `mobile/test/core/theme/safra_theme_test.dart`
- `mobile/test/core/widgets/role_navigation_test.dart`
- `mobile/test/features/agency/agency_auth_flow_test.dart`
- `mobile/test/features/agency/agency_navigation_test.dart`
- `mobile/test/features/agency/agency_profile_flow_test.dart`
- `mobile/test/features/agency/agency_widget_test.dart`
- `mobile/test/features/agency/cancellation_media_test.dart`
- `mobile/test/features/announcements_notifications_test.dart`
- `mobile/test/features/auth_flow_test.dart`
- `mobile/test/features/auth_role_navigation_test.dart`
- `mobile/test/features/explore_page_test.dart`
- `mobile/test/features/explore_refresh_test.dart`
- `mobile/test/features/filter_page_test.dart`
- `mobile/test/features/final_refinements_test.dart`
- `mobile/test/features/logout_push_settings_test.dart`
- `mobile/test/features/offline_ui_test.dart`
- `mobile/test/features/profile_lifecycle_test.dart`
- `mobile/test/features/profile_page_test.dart`
- `mobile/test/features/push_account_transition_test.dart`
- `mobile/test/features/push_message_filter_test.dart`
- `mobile/test/features/registration_form_test.dart`
- `mobile/test/features/reservation_attachment_test.dart`
- `mobile/test/features/reservations_list_test.dart`
- `mobile/test/features/search_results_test.dart`
- `mobile/test/features/trip_details_test.dart`
- `mobile/test/l10n/localization_test.dart`

### Removed

- `mobile/lib/app/locale_controller.dart`
- `mobile/lib/app/session_gate.dart`
- `mobile/lib/core/network/api_client_provider.dart`
- `mobile/lib/features/agency/agency_provider.dart`
- `mobile/lib/providers/announcement_providers.dart`
- `mobile/lib/providers/api_providers.dart`
- `mobile/lib/providers/auth_providers.dart`
- `mobile/lib/providers/form_providers.dart`
- `mobile/lib/providers/notification_providers.dart`
- `mobile/lib/providers/offline_cache_providers.dart`
- `mobile/lib/providers/profile_providers.dart`
- `mobile/lib/providers/reservation_detail_providers.dart`
- `mobile/lib/providers/reservation_providers.dart`
- `mobile/lib/providers/trip_providers.dart`
- `mobile/test/support/offline_test_overrides.dart`
