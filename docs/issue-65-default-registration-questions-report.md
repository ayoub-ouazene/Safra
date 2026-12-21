# Issue #65 · Default registration questions

## Root cause

Traveler registration already collects a required full name and an optional phone number for the primary participant. The Participants step collects a required full name for each companion. These contact fields are separate from the agency’s versioned question schema. The agency builder and preview previously rendered only that schema, so the agency had no way to see which fields Safra already collected. This was confirmed on local `main` and `fix/default-registration-questions` at `fa9c2f1`. [GitHub issue #65](https://github.com/ayoub-ouazene/Safra/issues/65)

## Implementation

- The builder shows a distinct, locked **Default Questions** card above the editable form settings. It identifies the primary participant’s full name as required, the primary participant’s phone number as optional, and the companion’s full name as required for companions. English, French and Arabic copy explains that Safra includes these fields automatically and that agencies do not need to recreate them.
- Preview is available on an empty custom draft. It shows the primary contact fields, then active booking questions once and active participant questions for the primary traveler. When the trip allows companions and its limit is greater than one, preview shows a separate companion step with a required name and the same participant questions. The companion step has no booking questions or phone field.
- Preview and traveler registration share the contact labels and custom answer controls. Preview uses the draft’s question type, choices, required marker, help text and placeholder. Custom answer entry is local to the preview, and the attachment action is disabled there.
- Default rows are presentation only. The form editor still loads and serializes its original custom drafts, including fields with similar labels, file metadata, scopes, active flags and revision checks. Existing custom field keys, form versioning, historical reservations and SAFRA-4 uniqueness use the existing paths. The change requires no backend, API or database migration code.

### Custom-question minimum

Saving still requires **at least one custom question**. Publishing requires at least one active custom question. The builder explains the restriction on an empty draft. The defaults remain visible and can be previewed before the agency adds a custom question.

## Modified files

| Area | Files |
| --- | --- |
| Agency builder, preview and route | [Agency pages](../mobile/lib/features/agency/presentation/agency_pages.dart), [app router](../mobile/lib/app/app_router.dart) |
| Shared registration controls | [Contact questions](../mobile/lib/features/booking_form/registration_contact_question.dart), [custom controls](../mobile/lib/features/booking_form/registration_question_control.dart), [dynamic answers](../mobile/lib/features/booking_form/dynamic_answers.dart), [registration models](../mobile/lib/data/models/registration_models.dart), [traveler registration](../mobile/lib/features/booking_form/registration_form_page.dart), [participants](../mobile/lib/features/companions/participants_page.dart) |
| Localization | [English](../mobile/lib/l10n/app_en.arb), [French](../mobile/lib/l10n/app_fr.arb), [Arabic](../mobile/lib/l10n/app_ar.arb) and the four generated `app_localizations*.dart` files |
| Tests | [Agency default questions](../mobile/test/features/agency/agency_default_registration_questions_test.dart), [existing agency widgets](../mobile/test/features/agency/agency_widget_test.dart), [traveler registration](../mobile/test/features/registration_form_test.dart), [participants](../mobile/test/features/participants_test.dart) |

## Automated verification

| Check | Result |
| --- | --- |
| Focused Flutter tests | 48 passed. Covered the agency builder and preview, traveler registration, companions, validation and SAFRA-4 reservation conflicts. |
| Full Flutter test suite | 329 passed, 1 failed. The expedition-management test expects seven action rows and sees nine after the check-in and trip-sharing actions were added. The same failure reproduced in an isolated copy of the original revision `fa9c2f1`. [Failing assertion](../mobile/test/features/agency/agency_expedition_lifecycle_test.dart#L312) |
| Flutter 3.50.2 analysis | Passed with `--no-fatal-infos`. Zero errors, zero warnings and 135 informational diagnostics. |
| Loopback API smoke test | Health and all three password logins passed. Verified the group and solo trip settings, matching agency and public form versions, the existing similarly named booking question, attachment metadata, and HTTP 422 for a draft with zero custom questions. The rejected request left the form intact, and the fixture database had zero queued push deliveries. |

The automated checks exercise locked defaults and localized statuses, Arabic RTL and enlarged text, an empty-draft preview, companion eligibility, question order and scopes, choice and file controls, and the create, edit, reorder, delete and publish workflow. The payload assertion checks the exact draft body and revision passed to publish, including the unchanged custom phone question and attachment metadata. Traveler tests verify profile prefilling, required primary and companion names, an optional primary phone and existing group submission behavior.

## Widget captures

| English | French | Arabic |
| --- | --- | --- |
| [![English form builder](issue-65/builder-en.png)](issue-65/builder-en.png) | [![French form builder](issue-65/builder-fr.png)](issue-65/builder-fr.png) | [![Arabic form builder in RTL](issue-65/builder-ar.png)](issue-65/builder-ar.png) |

[Primary registration preview](issue-65/preview-primary.png) · [Companion step preview](issue-65/preview-companion.png)

The captures use Flutter’s widget runner with readable fonts loaded locally for each language.

## Physical Android verification

The prepared PostgreSQL 17.12 cluster is at `backend/secrets/issue-65-android/data` and uses `127.0.0.1:55465`. The database is `safra65_android` at the existing migration head `20261221_0013`. FastAPI binds to `127.0.0.1:8065`. Both services were stopped after the smoke check. The fixture cluster is separate from the earlier SAFRA-4 Android cluster and uses an ignored workspace directory. It was seeded from the existing SAFRA-4 fixture code and extended with issue-specific data in the disposable database. [Existing fixture source](../backend/scripts/safra4_android.py)

| Account | Email |
| --- | --- |
| Tassili Horizons agency owner | `safra4.agency@example.com` |
| Amel, traveler | `safra4.amel@example.com` |
| Yacine, traveler | `safra4.yacine@example.com` |

The local fixture password is `Safra4-local-demo!` for all three accounts. **Djanet and the Tassili** permits up to three travelers and includes participant questions for meal preference and an optional travel document, plus a booking question labeled **Phone number** for an alternate contact. **Tikjda Weekend Hike** allows only the primary traveler. Oran, Ghardaia and Bejaia have seeded historical reservations.

### Start the local services

1. Start PostgreSQL in a PowerShell terminal and keep it open. Point `$pg` to your PostgreSQL 17 binaries if the embedded binaries have moved.

   ```powershell
   $kit = 'C:\Ayyoub\Safra\backend\secrets\issue-65-android'
   $pg = Join-Path $env:TEMP 'safra-phase1-pgtools\node_modules\@embedded-postgres\windows-x64\native\bin'
   & "$pg\postgres.exe" -D "$kit\data" -h 127.0.0.1 -p 55465
   ```

2. In another terminal, start FastAPI from the fixture directory. It uses Conda `cms`, and the blank provider settings disable external email, push and file uploads.

   ```powershell
   $backend = 'C:\Ayyoub\Safra\backend'
   $conda = 'C:\Users\PC\miniconda3\Scripts\conda.exe'
   Set-Location -LiteralPath "$backend\secrets\issue-65-android"
   $env:PYTHONPATH = $backend
   $env:DATABASE_URL = 'postgresql+psycopg://safra65_local@127.0.0.1:55465/safra65_android'
   $env:MIGRATION_DATABASE_URL = $env:DATABASE_URL
   $env:SECRET_KEY = 'issue-65-local-fixture-20261221-42f47b55'
   $env:BREVO_API_KEY = ''
   $env:FIREBASE_SERVICE_ACCOUNT_JSON = ''
   $env:CLOUDINARY_API_KEY = ''
   $env:CLOUDINARY_API_SECRET = ''
   $env:CLOUDINARY_CLOUD_NAME = ''
   & $conda run -n cms --no-capture-output python -m uvicorn app.main:app --host 127.0.0.1 --port 8065 --no-proxy-headers
   ```

3. Connect an Android test device with USB debugging enabled. Use a test device where it is safe to install a debug build with app ID `com.safra.app`.

   ```powershell
   Invoke-RestMethod http://127.0.0.1:8065/api/v1/health
   $adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
   & $adb devices
   $device = '<device serial>'
   & $adb -s $device reverse tcp:8065 tcp:8065
   Set-Location -LiteralPath 'C:\Ayyoub\Safra\mobile'
   flutter run -d $device --debug --dart-define=SAFRA_API_URL=http://127.0.0.1:8065/api/v1
   ```

### Check the agency and traveler flows

1. Sign in as the agency and open **Djanet and the Tassili → Registration form**. Verify all three default rows and their required or optional statuses. Tap the rows and confirm they have no editing, reorder or remove controls. Verify the existing custom **Phone number** remains in Custom Questions.
2. Open Preview. Check the primary name and phone, the booking contact once, and the participant questions for the primary traveler and again in the companion step. Try a custom answer, then return to the builder and reopen Preview to confirm the entry was discarded. Open the Tikjda form and verify its preview has no companion step.
3. Add a custom question, edit its type or required status, move it, remove a second test question, then save and publish. Reopen the form and verify the order, alternate contact question and travel-document metadata are intact.
4. Sign in as Amel and book Djanet. Use **Register as me** to check name and phone prefilling. Clear the built-in phone and proceed with a name and the required custom answers. Add a companion and confirm that an empty name blocks Review. Enter a companion name and confirm that the booking question appears once and that each traveler has individual answers. The document is optional in this fixture.
5. Switch the agency app between English, French and Arabic. Use enlarged Android text and check that the builder guidance, default statuses and preview remain readable. The Arabic screen should align and flow right to left.

Stop `flutter run`, remove the USB mapping with `adb -s <device serial> reverse --remove tcp:8065`, then stop FastAPI and PostgreSQL. The fixture database remains on disk for later sessions.

## Remaining limitations

- No physical Android device was attached during implementation. The report’s images are Flutter widget captures, and the device steps are ready for a USB session.
- Preview focuses on question content and layout. Traveler profile, booking confirmation, validation and file upload actions run in the traveler flow. Live uploads are disabled in the isolated fixture environment because it has no external storage credentials.
