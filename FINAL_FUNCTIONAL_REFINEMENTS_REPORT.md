# Safra final functional refinements

**Review status, 1 December 2026.** All seven changes are implemented on `feature/final-functional-refinements`. Flutter and isolated FastAPI checks passed. Deployment to Neon, a live Cloudinary upload and a physical-phone walkthrough are pending.

## Recovery and Git state

The implementation began from a clean checkout of the feature branch. At recovery, its working tree contained the seven implementations, tests, migration and contract changes. The index was empty. The earlier `FINAL_UI_UX_REFINEMENT_REPORT.md` describes the stable design baseline. The functional report did not yet exist.

Before the interruption, work included the fixes, regression tests, PostgreSQL upgrade SQL review and Android build. After resuming, I checked the dirty tree against the stable baseline, recovered the final command results, verified Alembic history and offline downgrade SQL, and completed this report. The recovered test results cover the last source edits, including the traveler signup submission and reservation refresh actions.

| Local branch | Commit |
|---|---|
| Working branch `feature/final-functional-refinements` | `d177b5ef740b3efa5fcd86d753378a4b2acfa27c` |
| Stable branch `integration/teammate-pr` | `d177b5ef740b3efa5fcd86d753378a4b2acfa27c` |
| Backup `backup/before-final-functional-refinements` | `d177b5ef740b3efa5fcd86d753378a4b2acfa27c` |

The review consists of 46 modified tracked files and seven untracked files, including this report. All three pre-existing stashes are present. The index is empty. No commit, merge, push or shared database write was performed. The dependency manifests, lockfile, platform registrants, branding assets and Android build configuration have no changes in the patch.

## Implementation and evidence

| Task | Cause and change | Verification |
|---|---|---|
| 1. Form Builder | The editor accounted for the keyboard but left its save action exposed to the Android navigation inset. The modal now respects route safe areas, offsets the keyboard once and lets the editor scroll to **Save question**. The Explore and filter wilaya sheets also respect route insets. | Flutter rendered and tapped the save action at 360 × 640 with a 32-pixel navigation inset and again with a 280-pixel keyboard. Physical navigation modes remain on the checklist. |
| 2. Explore header | Explore placed its branded header in the page body without a top safe area. Its outer safe area now protects the title and logo, leaving bottom positioning to the existing navigation layout. Shared header geometry and the Agency top bar retain their existing layout. | Flutter tested the Explore header with a simulated top inset. Actual phone cutout and landscape appearance await inspection. |
| 3. Traveler signup | The previous form and registration API collected a display name, email and password. The expanded Flutter form and FastAPI schema now agree on name parts, phone, birth date and wilaya. The service writes account, traveler profile and session in one transaction. | Flutter exercised the picker, wilaya selection, exact request payload and session event with a test transport. FastAPI tests registered and authenticated travelers against an isolated database, including duplicates and invalid fields. |
| 4. Traveler profile | The previous profile exposed only a subset of the stored identity and location. The overview now reads the identity and traveler profile, shows missing fields explicitly and opens the prefilled form through **Change information**. Save sends a PATCH, refreshes the overview and reports success or failure. Cancel discards edits. | Flutter covered retrieval, retry, validation, save failure and navigation during a save. API tests re-read the changed phone, date and wilaya after a fresh login. A legacy traveler logged in and completed missing fields. Physical restart remains a manual check. |
| 5. Agency logout | Agency exposed logout in the AppBar while Traveler placed it in the profile. Both profiles now use one outlined **Log Out** button and confirmation dialog. It delegates to the existing logout repository, token cleanup and session gate. Account-dependent data refreshes when the owner changes. | Widget, session and API tests covered profile actions, protected navigation, account switching and session revocation. OS-backed secure storage remains part of phone verification. |
| 6. Confirmed cancellation | The agency decision endpoint existed, but the Agency UI omitted approval. Capacity queries also stopped counting a group as soon as cancellation was requested. Requests now has a cancellation filter, refresh control, approval from the list or details, and a confirmation dialog showing the affected seat count. Discovery, booking, confirmation and roster queries include groups awaiting cancellation approval. | The isolated API exercised a two-person group, ownership, status history, notifications, repeat decisions, roster membership and capacity. Widget tests cancelled the dialog and then approved exactly once. |
| 7. Trip image preview | After upload, both the in-memory selection and network image could render. The editor now shows one pending or saved preview. Choosing, replacing or removing a pending selection performs no upload. Explicit upload is guarded during the request. Reopening the editor fetches the saved cover. | Widget tests checked preview and upload counts. FastAPI tests checked ownership, stale replacement and the public listing/detail after publication with Cloudinary transport substituted. Live delivery and phone file selection remain unverified. |

### Registration, profile and API details

- `POST /api/v1/auth/register/traveler` takes `first_name`, `last_name`, `email`, `phone_e164`, `date_of_birth`, `home_wilaya_code` and `password`. Confirmation is required in Flutter and never sent or persisted. The existing token response establishes the session. Older app versions sending only `full_name` cannot register new travelers against this backend. Coordinate backend and app rollout.
- Both name parts must contain a letter. Their trimmed, joined display name fits the existing 160-character column. The app uses the existing full name for older accounts without guessing the original name parts. Email is normalized and checked for structure. Password length is 12–128 characters. Duplicate account contact details return 409.
- The phone validator accepts Algerian domestic or international forms and stores E.164. The date picker uses a calendar date through today in Algeria with no minimum age. Residence uses a two-character code from the existing 58-wilaya catalog. Gender has no supported traveler-profile field and is omitted. [Algerian numbering plan](https://www.arpce.dz/en/service/num)
- `GET /api/v1/me` supplies account email. `GET/PATCH /api/v1/me/traveler-profile` handle full name, account phone, date of birth, wilaya and optional home city. A PATCH can complete individual missing fields. Changing a phone clears its former verification timestamp. Email remains read-only in the profile and is rejected by this PATCH. Agency signup and shared token rotation retain their existing contracts.
- `GET /api/v1/agency/trips/{trip_id}/cover` returns the current public cover's file ID and URL, or JSON null, after an ownership check. Multipart `POST /api/v1/files/upload-image` accepts `replace_cover_id` for replacement. A trip-row lock and expected file ID protect concurrent replacements. A stale replacement returns 409 before an upload. **Remove selection** discards the local choice. An already uploaded cover can be replaced, and its former Cloudinary asset is retained.

### Cancellation and capacity

A traveler withdraws a confirmed reservation through the existing withdrawal endpoint. The agency receives an in-app cancellation request. The full group occupies capacity through `confirmed → cancellation_requested`. The owning agency submits `{"decision":"approve_cancellation"}` to `POST /api/v1/agency/reservations/{id}/decision`. Approval records the reviewer and status history, changes the status to `cancelled_by_traveler`, and creates the traveler's in-app notification in the transaction. The available seat count is derived from reservation rows, so the entire group becomes available on commit.

In the two-seat test, availability remained zero during review and became two after approval. The waitlisted reservation retained its position and status until manual confirmation consumed one seat. An unrelated agency received 404, a traveler received 403, and duplicate approval or an attempted cancellation rejection received 409. The documented state machine permits approval only. The Agency refreshes its lists, capacity and roster after a decision. A traveler on another device can pull to refresh the reservation or open the inbox. The workflow uses in-app updates and manual waiting-list selection.

## Migration and rollout

The only new column is nullable `traveler_profiles.date_of_birth DATE`, without a default or backfill. Phone and its verification timestamp already belong to `users`. Name and residence already belong to the traveler profile. Revision `20261201_0005` in `backend/alembic/versions/20261201_0005_traveler_birth_date.py` follows `20261129_0004`. Alembic reported a single head. The ORM, schema snapshot and API agree on nullability for legacy records. New registration requires the value at the API boundary.

| Evidence | Result |
|---|---|
| Static PostgreSQL review | `alembic heads`, `history`, `upgrade 20261129_0004:20261201_0005 --sql` and `downgrade 20261201_0005:20261129_0004 --sql` resolved. Upgrade emits one column addition and a version update. Downgrade drops that column and rewinds the version. |
| Isolated migration test | The actual upgrade ran against a disposable SQLite table containing a legacy traveler. The row survived and its birth date was null. |
| Shared Neon | Migration and live reads/writes were not performed. PostgreSQL locking was reviewed in code. Concurrent production transactions were not exercised by the SQLite suite. |

**After explicit approval**, select the intended database with the existing migration-compatible connection configuration. Alembic prioritizes the environment variable `MIGRATION_DATABASE_URL`, then `DATABASE_URL`, then the configured application URL. Verify the target privately and take a recoverable database backup. If the reported starting revision differs from `20261129_0004`, review the intervening revisions before applying the upgrade.

```powershell
conda activate cms
cd C:\Ayyoub\Safra\backend
python -m alembic current
python -m alembic upgrade 20261201_0005
python -m alembic current
```

Migrate before starting the new backend against that database. For application rollback, the older application can use the database with the extra nullable column in place. If a schema rollback is explicitly required, switch away from the new backend, preserve collected birth dates in a recoverable backup, then run `python -m alembic downgrade 20261129_0004` from `backend`. That command **deletes every collected traveler birth date**. Re-upgrading recreates an empty column. Git branches do not protect database contents.

## Automated checks

| Command | Final result |
|---|---|
| `dart format` on the 22 changed Dart files | Final pass reported zero additional changes. |
| `flutter analyze --no-pub` | No issues. |
| `flutter test --no-pub --reporter expanded` | 74 passed, 0 failed, 0 skipped. |
| `flutter build apk --debug --no-pub` | Built `mobile/build/app/outputs/flutter-apk/app-debug.apk`, 191,296,338 bytes. Mobile commands ran sequentially. Existing dependencies were used. |
| `python -m pytest tests/unit -q -p no:cacheprovider` from `backend` using Conda `cms` | 89 passed, 0 failed, 0 skipped. Includes HTTP routes, SQLAlchemy persistence, permission checks and migration coverage. |
| Ruff comparison on changed Python paths | 65 existing diagnostics remain, compared with 75 on the baseline. No new diagnostic in the per-file comparison. |
| `git diff --check` | Passed. |

The Neon/PostgreSQL and Cloudinary integration suites create remote data. Their traveler fixtures were updated for the registration contract, but those suites were excluded from the test count. The automated media tests substituted the storage transport. No live upload, device installation or on-phone visual inspection is included in these results. Build/test logs are available locally in `build/final-refinements-review/`.

## Run on Android

Use an isolated migrated database and test storage for the walkthrough, or use the shared environment only after migration and test-data approval. Start one backend and one Flutter session. In the first PowerShell window:

```powershell
conda activate cms
cd C:\Ayyoub\Safra\backend
python -m uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

In the second window, connect and authorize USB debugging. When the device is listed as `device`, run:

```powershell
conda activate cms
cd C:\Ayyoub\Safra\mobile
$adb = "$env:LOCALAPPDATA\Android\sdk\platform-tools\adb.exe"
& $adb devices
& $adb -s QSL7NRDAK78HQOZX reverse tcp:8000 tcp:8000
flutter run -d QSL7NRDAK78HQOZX --dart-define=SAFRA_API_BASE_URL=http://127.0.0.1:8000/api/v1 --dart-define=SAFRA_API_URL=http://127.0.0.1:8000/api/v1
```

### Physical-phone acceptance checklist

ADB stopped listing the handset during verification. The owner selected this manual checklist. Use separate test accounts for the agency, booker and waitlisted traveler.

1. **Form Builder.** Open an agency trip, **Registration Form Builder**, then add a question. With the keyboard closed, verify the whole **Save question** button clears the system navigation bar. Focus the text field, enter a label, scroll and tap Save with the keyboard open. Reopen and edit. Repeat with gesture and three-button navigation and in landscape.
2. **Header.** Open Traveler Explore in portrait and landscape. Check the title, logo and actions against the status bar and cutout. Open the wilaya picker, use search, dismiss the keyboard, then return. Compare the top spacing with Agency and check that each tab's bottom bar clears the system controls.
3. **Signup.** Try blank fields, an invalid phone and mismatched passwords. Select a real wilaya and a nonfuture birth date. Submit a unique test email and phone. Confirm the authenticated traveler portal opens. Repeat with a duplicate contact and verify that a useful error appears.
4. **Profile.** Open Profile and compare name, email, normalized phone, date and wilaya with signup. Select **Change information**, change a field and cancel. Reopen, save a different value, completely close the app, relaunch and verify persistence. For an existing incomplete test account, sign in and complete the missing fields. Verify email remains read-only.
5. **Logout.** For each role, open Profile and tap **Log Out**. Cancel once and confirm the session is usable. Confirm on the second attempt. Check that Back cannot reopen protected data. Sign into a different account and check its own profile, reservations or trips. On Agency, verify there is no logout action in the AppBar.
6. **Cancellation.** With a published two-seat trip allowing companions, submit a two-person request and a second request before filling the trip. Confirm the pair and waitlist the other request. From the booker's reservation, request cancellation. In Agency, open **Review participant requests**, refresh and select **Cancellation requested**. Check both people still occupy seats and available capacity is zero. Dismiss the approval dialog once, then approve. Verify two seats available, both participants removed from the roster and the waiting traveler still waitlisted. Refresh the booker's reservation and inbox to see cancellation and its notification. Manually confirm the waiting traveler and verify one seat remains.
7. **Image.** Save an agency draft. From trip management open **Preview public listing** to reach **Trip media**. Choose an image, replace the selection, then remove it before uploading. Verify at most one preview throughout. Choose again, upload once and reopen. Replace the saved cover, publish the trip after completing its requirements, then open Explore and the public trip detail with a traveler account. Verify that both show the chosen image after restart. If the network fails, check that the local selection remains available for retry.

## Files in this review

### Flutter implementation

- `mobile/lib/core/widgets/profile_logout_button.dart` (new)
- `mobile/lib/data/models/profile_models.dart`
- `mobile/lib/data/repositories/auth_repository.dart`
- `mobile/lib/data/repositories/profile_repository.dart`
- `mobile/lib/features/agency/agency_models.dart`
- `mobile/lib/features/agency/agency_provider.dart`
- `mobile/lib/features/agency/agency_repository.dart`
- `mobile/lib/features/agency/presentation/agency_pages.dart`
- `mobile/lib/features/auth/register_traveler_page.dart`
- `mobile/lib/features/explore/explore_page.dart`
- `mobile/lib/features/filters/filter_page.dart`
- `mobile/lib/features/profile/profile_page.dart`
- `mobile/lib/features/profile/traveler_contact_fields.dart` (new)
- `mobile/lib/features/reservations/reservation_details_page.dart`

### Flutter tests

- `mobile/test/features/agency/agency_auth_flow_test.dart`
- `mobile/test/features/agency/agency_navigation_test.dart`
- `mobile/test/features/agency/agency_profile_flow_test.dart`
- `mobile/test/features/agency/cancellation_media_test.dart` (new)
- `mobile/test/features/final_refinements_test.dart` (new)
- `mobile/test/features/profile_lifecycle_test.dart`
- `mobile/test/features/profile_page_test.dart`
- `mobile/test/features/search_results_test.dart`

### Backend implementation and migration

- `backend/alembic/versions/20261201_0005_traveler_birth_date.py` (new)
- `backend/app/db/models.py`
- `backend/app/db/models_reservations.py`
- `backend/app/modules/auth/schemas.py`
- `backend/app/modules/auth/service.py`
- `backend/app/modules/files/router.py`
- `backend/app/modules/files/service.py`
- `backend/app/modules/profiles/schemas.py`
- `backend/app/modules/profiles/service.py`
- `backend/app/modules/profiles/validation.py` (new)
- `backend/app/modules/reservations/service.py`
- `backend/app/modules/trips/router.py`
- `backend/app/modules/trips/schemas.py`
- `backend/app/modules/trips/service.py`
- `backend/tests/integration/test_cloudinary_neon.py`
- `backend/tests/integration/test_mvp_workflow_postgres.py`
- `backend/tests/unit/test_auth_api.py`
- `backend/tests/unit/test_auth_security.py`
- `backend/tests/unit/test_auth_service.py`
- `backend/tests/unit/test_direct_image_upload.py`
- `backend/tests/unit/test_files_api.py`
- `backend/tests/unit/test_profiles_api.py`
- `backend/tests/unit/test_reservations_api.py`
- `backend/tests/unit/test_traveler_reservations_api.py`
- `backend/tests/unit/test_trip_service.py`

### Schema and contracts

- `database/schema_mvp.sql`

### Design and domain documentation

- `docs/API_CONTRACT.md`
- `docs/DATABASE_ARCHITECTURE_MVP.md`
- `docs/DECISION_REGISTER.md`
- `docs/SAFRA_MASTER_CONTEXT.md`

This report is the seventh new file.
