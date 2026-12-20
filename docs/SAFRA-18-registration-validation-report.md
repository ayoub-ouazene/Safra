# SAFRA-18 registration validation

The implementation is on `feature/s2-registration-validation`. Both registration forms validate their role-specific input and display localized client and backend errors beside the relevant fields. Email registration still requires successful OTP verification before it creates an account or saves a session. Google registration still uses the verified Google identity and the same role-specific profile rules. [GitHub issue #45](https://github.com/ayoub-ouazene/Safra/issues/45)

## Audit checklist

| Requirement | Before SAFRA-18 | Implementation |
| --- | --- | --- |
| Traveler first and last name | Mostly satisfied. Both names required a letter. The combined-length error could appear on both Flutter fields or at the backend request root. | Flutter and FastAPI enforce the same trimmed full-name limit. A combined-length rejection points to the last-name field. |
| Email format and normalization | Partially satisfied. Flutter checked a loose pattern. Traveler's API schema checked length before trimming, while Agency trimmed first. Both flows already checked the canonical email before OTP delivery. | Both screens reject common syntax errors and both schemas share the existing trimmed email type. Flutter places stricter API email rejections under Email address. |
| Algerian phones and existing uniqueness | Satisfied. Flutter and FastAPI already normalized mobile and landline formats. Email and Traveler phone uniqueness were enforced at account creation and before email OTP starts. | The same normalizer and uniqueness rules are used. Tests cover direct API bypass, normalization and the duplicate-contact response. |
| Traveler date of birth and residence | The picker and API rejected future dates but allowed registration with today's date of birth. The API required a catalog wilaya. | Email and Google Traveler signup require the user to be at least 12. The picker, manual date entry and API enforce the age boundary. The form displays localized errors for date and wilaya. |
| Agency name and optional profile | Partially satisfied. Agency name and city used input caps that could count whitespace and truncate entries before validation. Wilaya labels were not consistently localized on this form. | Validate trimmed lengths without truncating entries. Localize wilaya options and allow the optional selection to be cleared. |
| Password and confirmation | Partially satisfied. Agency counted UTF-16 units, and empty confirmation feedback was inconsistent. | Both screens count Unicode code points and compare confirmation with the original password, including spaces. |
| Field errors, entries and submissions | Partially satisfied. Client validators provided inline feedback, and both pages already guarded in-flight submissions. Email registration collapsed API validation to a generic issue, and Google listed rejected field names in a banner. | Both flows map structured API errors to the corresponding fields and display localized fallback copy for other failures. The form scrolls to the first client error, preserves existing entries and disables repeat submission while the request is pending. |
| Email OTP, Google registration and existing sessions | Satisfied. Existing tests covered role routing, OTP verification, sign-in, refresh, logout and Google identity linking. | Extended coverage exercises invalid and corrected registrations through these same entry points. |

## Validation rules

| Field | Flutter | FastAPI |
| --- | --- | --- |
| Traveler first and last name | Required. Trim the submitted name parts. Each contains a Unicode letter. Full name can use up to 160 code points, including the separating space. | The role schema enforces the same component and combined rules. The combined error carries the `last_name` location. |
| Email for both roles | Required for email registration. Trim surrounding whitespace and check email syntax and the 254-character limit. The Google-prefilled email is read-only. | Both email registration schemas trim and lowercase. The existing email service applies canonical syntax and domain normalization before OTP. Google derives the email from the verified identity. |
| Traveler phone and Agency contact phone | Required. Accept Algerian national numbers starting with `0`, international `+213` and `00213`. Allow spaces, hyphens and parentheses. Support the existing mobile and landline ranges. | The existing normalizer validates the ranges and stores `+213` form. Traveler phone is unique. Agency contact phone may be shared. |
| Traveler date of birth | Required. The calendar and manual entry mode accept dates that make the user 12 or older. The picker opens on an eligible date, and the form submits `YYYY-MM-DD`. | Require a real calendar date in that format. Apply the same 12-year minimum for email/password and Google registration before OTP delivery or account creation. |
| Traveler home wilaya | Required. Select a code from the local wilaya catalog. | Require a valid residence wilaya code. |
| Agency name | Required. Trim surrounding whitespace and require 1–180 code points. | Apply the same trimmed length to email and Google registration. |
| Agency wilaya and city | Optional. Select a valid wilaya or leave it unset. City has a 120-code-point limit after trimming. | Wilaya is nullable and must be in the catalog when supplied. City is trimmed and blank values become null. |
| Agency address, description and website | Optional text. Trim before submission and omit blank values. | Trim optional text and store blank values as null. The existing schema treats the website as optional text. |
| Password and confirmation | Email registration requires a password of 6–128 code points and an exact confirmation. Spaces are significant. Google forms omit both inputs. | Email registration requires a 6–128-code-point password. Confirmation stays in the client form. Google schemas require the ID token and role profile details. |

The minimum age is a Safra policy for new Traveler accounts. It is now 12 years. Eligibility uses the full birth date and the current Algeria calendar date (UTC+01:00). Someone born on February 29 becomes eligible on March 1 when the eligibility year is non-leap. The form shows “You must be at least 12 years old to create an account.” below the date input in English, French and Arabic.

## Authentication and API compatibility

- Both email/password routes still start a pending registration with HTTP 202. The existing OTP service checks canonical email and contact conflicts before delivery, and the verification transaction creates the account, profile and first session after a correct code.
- Both Google registration routes still validate the role profile and use the verified Firebase Google identity before account creation. Traveler names remain prefilled and editable. Both roles keep the Google email prefilled and read-only. Existing mailbox verification, account linking, duplicate-contact and role checks retain their behavior.
- The shared Traveler registration schema checks age in both flows. Pre-policy pending registrations that fail the age check cannot resend a code or create an account. Agency signup, existing accounts, profile editing and reservation participants use their existing rules. The minimum-age policy adds no maximum age or database migration.
- The existing error envelope remains compatible with Dio. The registration UI uses the structured `REQUEST_VALIDATION_FAILED` body locations and maps `REGISTRATION_EMAIL_INVALID` to the email field. Duplicate contact details keep the existing general sign-in guidance. Unknown errors receive localized fallback copy.
- The current migration chain provides the schema. The Android setup pins both database URLs to the loopback cluster and reads the existing provider configuration from the ignored environment file.

## Schema smoke test

The initial MVP migration `20261124_0001` creates 18 tables, including `password_reset_tokens`. Four later revisions account for the other five tables.

| Revision | Tables added |
| --- | --- |
| `20261207_0006` | `push_deliveries` |
| `20261215_0007` | `auth_identities` |
| `20261217_0007` | `email_otp_challenges`, `email_otp_rate_buckets` |
| `20261218_0008` | `pending_registrations` |

The two authentication branches converge at `20261219_0009`. The merge adds no tables. The smoke test checks the exact set of 23 public base tables and checks `alembic_version` separately against the repository head. It also verifies the configured database name and confirms the validated `reservations_status_check` on `public.reservations` includes `cancellation_requested`.

## Files

| File | Purpose |
| --- | --- |
| `backend/app/modules/auth/schemas.py`, `registration.py`, `backend/app/modules/profiles/validation.py` | Enforce Traveler age using the existing Algeria calendar, and apply it when a pending OTP attempt is resumed. The auth schemas also share the email type and provide the full-name error location. |
| `mobile/lib/features/auth/register_traveler_page.dart`, `register_agency_page.dart` | Wire form validation, inline API errors, input preservation and in-flight controls into both roles. |
| `mobile/lib/features/auth/registration_validation.dart`, `registration_copy.dart` | Share client validation, structured API field mapping and localized registration copy. |
| `mobile/lib/features/auth/pending_registration_controller.dart` | Pass field errors from an email registration start back to the form. |
| `mobile/lib/features/profile/traveler_contact_fields.dart` | Render inline contact, date and wilaya errors. Traveler signup supplies the age policy to the shared date picker and manual entry mode. |
| `mobile/lib/l10n/app_{en,fr,ar}.arb`, `app_localizations*.dart` | Add and generate validation copy for English, French and Arabic. |
| `backend/tests/unit/test_pending_registration.py`, `test_auth_api.py` | Exercise bypassed client validation, fixed-date age boundaries in both signup flows, pending OTP handling and existing-profile edits. |
| `backend/tests/integration/test_database_connection.py` | Verify the active database, Alembic head, exact public table names and reservation status constraint. |
| `mobile/test/features/registration_validation_test.dart`, `final_refinements_test.dart`, `google_sign_in_test.dart` | Assert inline errors, retained entries, duplicate submission prevention, localization and both registration paths. |

## Automated verification

The backend ran in Conda `cms` against `safra_18_backend_test` and `safra_otp_test_18_final` in a disposable PostgreSQL 17 cluster bound to `127.0.0.1`. Both databases were migrated through the current Alembic head. Brevo delivery used the test mailbox, Firebase calls used test doubles, and provider credentials were disabled for the run. The physical Android backend uses a separate database.

The age regressions use fixed dates to check Algeria's calendar rollover, birthdays immediately around the cutoff, a non-leap year with a February 29 birthday, and a cutoff calculated on February 29. The request tests verify that an invalid birth date neither opens an OTP attempt nor creates an account.

| Check | Result |
| --- | --- |
| Focused backend auth, OTP and PostgreSQL registration tests | **98 passed**. |
| Full backend suite | **289 passed, 1 skipped**. The schema smoke test passed. The live Cloudinary integration test skipped because provider credentials were disabled. |
| Focused backend static checks | Ruff lint passed for all touched backend files. Formatting passed for the policy, OTP and schema smoke tests. |
| Repository-wide backend static checks | Python compilation passed. Ruff reports 200 existing findings outside the changed Python files. |
| Focused Flutter registration, Google, OTP and localization tests | **49 passed**. |
| Full Flutter suite | **266 passed**. |
| Flutter static analysis | Zero warnings or errors. The installed SDK reports 117 informational deprecations for existing Material and Cupertino APIs. `flutter analyze --no-pub --no-fatal-infos` exits successfully. |

## Screenshots

Flutter widget renders at a 360 × 760 logical-pixel viewport using test entries. The Arabic view shows the right-to-left form with left-to-right email and phone values.

| Traveler in English | Traveler in French | Agency in Arabic |
| --- | --- | --- |
| ![English Traveler registration with inline errors](safra-18/traveler-en.png) | ![French Traveler registration with inline errors](safra-18/traveler-fr.png) | ![Arabic Agency registration with inline errors](safra-18/agency-ar.png) |

## Remaining verification

The earlier SAFRA-18 implementation passed physical Android verification at the former 18-year cutoff. The new 12-year cutoff has automated coverage and awaits a device recheck of the date picker and manual date entry.

## Physical Android verification

The Android backend uses `safra_18_android` on `127.0.0.1:55483`, migrated to `20261219_0009`. Starting the local services binds FastAPI to `127.0.0.1:8003`. The ignored directory `backend/secrets/safra-18-android` holds the service manager, local database files and logs. Startup loads Brevo and Firebase configuration from the existing ignored `backend/.env`, checks it offline and compares the Firebase project to `mobile/android/app/google-services.json`. Submitting a valid email registration on the phone triggers a live Brevo email. Google signup uses the configured Firebase project.

Enable USB debugging on a test phone with Google Play services, connect it by USB and accept the debugging prompt. Run these commands in PowerShell. Replace the serial placeholder with the value in the first column of `adb devices -l` for your phone.

```powershell
$repo = 'C:\Ayyoub\Safra'
$conda = Join-Path $env:USERPROFILE 'miniconda3\Scripts\conda.exe'
$manager = Join-Path $repo 'backend\secrets\safra-18-android\manage_safra18.py'
& $conda run -n cms --no-capture-output python $manager start
& $conda run -n cms --no-capture-output python $manager status
Invoke-RestMethod 'http://127.0.0.1:8003/api/v1/health'

$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
& $adb devices -l
$serial = '<serial from adb devices -l>'
& $adb -s $serial reverse tcp:8003 tcp:8003
Set-Location (Join-Path $repo 'mobile')
flutter run --debug -d $serial --dart-define=SAFRA_API_URL=http://127.0.0.1:8003/api/v1
```

Use a phone that can accept Safra's debug installation. Google sign-in requires the Firebase Android app to recognize the certificate of that debug build for `com.safra.app`.

1. Choose **Create an account → Continue with email → Traveler**. Submit the blank form. Verify the required messages are under the fields and the form scrolls to the first error.
2. Enter valid names padded with spaces, an invalid email such as `name..tag@example.com`, a foreign phone and mismatched passwords. Correct each error and confirm the other entries stay intact. Open the date picker and verify the cutoff is the latest birthday eligible under the 12-year policy in Algeria. Switch to manual entry and try a younger or future birth date. Verify the localized age message, then choose an eligible date and an actual wilaya.
3. Enter an inbox you control and a valid Algerian phone such as `0555 12 34 56` or `00213 555 12 34 56`. Tap submit twice quickly. Verify one pending attempt opens the verification screen. Enter a wrong code, then the code from your inbox. Check that the Traveler area opens after verification, then sign out and sign back in.
4. Repeat for **Travel agency** with a different test inbox. Try a name longer than 180 characters and a city longer than 120 characters. Select and clear the optional wilaya. Complete OTP verification and confirm the Agency portal opens in its existing unverified state.
5. Choose **Create an account → Continue with Google** and use a fresh Gmail test account for each role. Verify the read-only email, the editable Traveler name prefill and the absence of password fields. Try submitting incomplete role details before completing each form. Confirm that Google signup opens the correct role area directly. Sign out, sign back in with the registered account and relaunch the app to check session restoration.
6. Repeat the error states in French and Arabic. In Arabic, verify right-to-left layout and left-to-right entry for email and phone. Increase the Android font size and reopen the keyboard to verify errors, dropdowns and submit remain reachable.

Press `q` in the `flutter run` terminal to stop the debug session. In the same PowerShell terminal, remove the USB port mapping and stop the two local services. The local database files remain available for another run.

```powershell
& $adb -s $serial reverse --remove tcp:8003
& $conda run -n cms --no-capture-output python $manager stop
& $conda run -n cms --no-capture-output python $manager status
```
