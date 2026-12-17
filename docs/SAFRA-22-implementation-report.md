# SAFRA-22 Implementation Report

## Executive summary

The agency trip editor now sends `1500,50` as `1500.50` DZD when the app is set to French. Create and edit use the same price parser for English, French, and Arabic. Invalid entries show a localized error below the price field and block the request while preserving the rest of the form. The Flutter suite passed 214 tests and the backend unit suite passed 98 tests. [SAFRA-22](https://ensia-team-x1w3fwoq.atlassian.net/browse/SAFRA-22)

- Feature branch `fix/s2-decimal-price`
- Base commit `38b0b36`
- Implementation and verification date December 17, 2026

## Root cause and reproduction

The shared editor stripped every comma before running `double.tryParse`, then called `toStringAsFixed(2)`. For a French price, the comma was the decimal separator. Removing it turned `1500,50` into `150050`, which the existing request serialized as `"150050.00"`. The floating-point conversion also allowed excess precision to be rounded at submission. The comma-stripping pattern was found only in the shared agency editor. [Editor source](../mobile/lib/features/agency/presentation/agency_forms.dart)

Before changing the implementation, a Flutter widget test typed `1500,50` into the French create form and intercepted the draft request. The test expected `"1500.50"` and observed `"150050.00"`. After the fix, the same expectation passed. The test uses a mocked HTTP adapter. [Create regression](../mobile/test/features/agency/agency_trip_price_test.dart)

## Implementation

1. The price field requests a decimal keyboard. The parser trims outer whitespace, converts Arabic-Indic digits to ASCII for Arabic input, and validates the entire amount using the selected language’s separators.
2. After successful validation, the parser removes grouping separators from the integer portion and pads the fraction to two places. The resulting decimal string is assembled directly from digits. Zero is valid, and the maximum is `9999999999.99` DZD, matching the database precision.
3. Create and edit submit the amount returned by that same validation call. A rejected amount produces a localized required, format, negative-price, or maximum-price error. The form scrolls to the price field and keeps the other entries intact.
4. Existing prices prefill with a comma in French and a point in English and Arabic, consistent with the app’s number conventions. A title-only edit sends the original amount, including its cents.

[Price parser](../mobile/lib/features/agency/agency_trip_price.dart) · [Trip editor](../mobile/lib/features/agency/presentation/agency_forms.dart)

## Before and after

| App language and input | Previous behavior | Current behavior |
| --- | --- | --- |
| French `1500,50` | Sent `150050.00` | Sends `1500.50` |
| French `1 500,50` | Rejected by the old parser | Sends `1500.50` |
| English `1500.50` | Sent `1500.50` | Sends `1500.50` |
| Arabic `١٥٠٠٫٥٠` | Rejected by the old parser | Sends `1500.50` |
| English `1500.501` | Rounded to `1500.50` | Shows a format error |
| French `1,500` | Sent `1500.00` | Shows a format error |

## Accepted and rejected formats

| Language | Accepted decimal separator | Accepted grouping | Examples |
| --- | --- | --- | --- |
| English | Point | Comma | `1500`, `1500.50`, `1,500.50` |
| French | Comma or point | Regular space, nonbreaking space, or narrow nonbreaking space | `1500`, `1500,50`, `1 500,50`, `1 500,50`, `1 500,50`, `1500.50` |
| Arabic | Arabic decimal separator `٫` or ASCII point | Arabic grouping `٬` with Arabic decimal syntax, or ASCII comma with point syntax | `١٥٠٠`, `١٥٠٠٫٥٠`, `١٬٥٠٠٫٥٠`, `۱۵۰۰٫۵۰`, `1,500.50` |

Arabic accepts ASCII, Arabic-Indic, and Extended Arabic-Indic digits. All three languages accept ungrouped whole numbers, one or two fractional digits, and leading or trailing whitespace. A French point with one or two fractional digits supports numeric keyboards that expose a point.

| Rejected input | Reason |
| --- | --- |
| Empty or whitespace only | A price is required. |
| `1,500` or `1.500` in French | Each candidate decimal has three fractional digits. English `1,500` is valid grouping. |
| `15 00,50`, `15,00.50`, `1500,5,0`, or `١٬٥٠٠.٥٠` | The groups are malformed, a decimal separator repeats, or the separators mix conventions. |
| `.50`, `1500.`, `1500.501`, or `1500,500` | The decimal is incomplete or exceeds two fractional digits, including excess trailing zeros. |
| `-0.01`, `+1500.50`, `1e3`, `NaN`, `Infinity`, or `1500.50 DZD` | The field expects an unsigned decimal amount. |
| `10000000000.00` | The whole amount exceeds the ten integer digits supported by `NUMERIC(12,2)`. |

## API and persistence verification

The form serializes the canonical string under `price_per_person_dzd`. `AgencyRepository` forwards it to `POST /api/v1/agency/trips` or `PATCH /api/v1/agency/trips/{id}` through the existing Dio client. FastAPI validates the amount as a nonnegative `Decimal` with up to 12 total digits and two decimal places. The trip service passes that `Decimal` to SQLAlchemy, which maps it to the existing non-null PostgreSQL `NUMERIC(12,2)` column. [Repository](../mobile/lib/features/agency/agency_repository.dart) · [API contract](API_CONTRACT.md) · [Trip schemas](../backend/app/modules/trips/schemas.py) · [Database model](../backend/app/db/models_trips.py)

Verification also found that an explicit `null` price passed PATCH validation and could reach the non-null database column. The update schema now returns HTTP `422` for explicit `null`. Omitting price from a PATCH preserves the stored value. The isolated FastAPI regression verifies exact create and update responses, zero and maximum prices, rejection of invalid values, and price preservation on a title-only PATCH. [API regression](../backend/tests/unit/test_trip_service.py#L97)

## Automated verification

| Check | Result |
| --- | --- |
| `flutter pub get` | Passed. The tracked dependency lockfile has no diff. |
| `flutter test` | Passed all 214 tests, including 50 new parser cases and eight new widget cases. |
| `flutter analyze` | Reported 105 informational diagnostics, with zero warnings or errors. One new informational diagnostic flags the new widget test’s `package:flutter/material.dart` import on the installed SDK. The other diagnostics predate the fix. |
| Backend unit tests | Passed 98 tests with five deprecation warnings. The project virtual environment needed the declared Firebase Admin dependency to load the tests, which also selected HTTPX `0.28.1`. |
| `ruff check backend` | Reported 222 existing findings. The two touched Python files have the same findings as `HEAD`. |
| `git diff --check` | Passed. |

The widget tests cover typing, clipboard paste in all three languages, the exact outgoing draft payloads, the 390-pixel viewport error state, and existing-price preservation. Backend API tests use isolated SQLite fixtures. PostgreSQL persistence was checked against the model and migration. A live PostgreSQL round trip and physical-device keyboard behavior remain unverified. [Parser tests](../mobile/test/features/agency/agency_trip_price_parser_test.dart) · [Widget tests](../mobile/test/features/agency/agency_trip_price_test.dart) · [PostgreSQL migration](../backend/alembic/versions/20261124_0001_initial_mvp.py#L157)

## Acceptance criteria

| Acceptance criterion | Evidence |
| --- | --- |
| Normalize decimal input for the selected language | Parser tests cover English, French, and Arabic, including grouping, whitespace, zero, and the upper limit. |
| French `1500,50` and English `1500.50` represent the same amount | The parser returns `1500.50` for both. The French typing and paste tests assert `"1500.50"` in the intercepted request. |
| Reject malformed or ambiguous input with a clear field error | Parser tests reject malformed forms. The French widget test checks the localized error, verifies that no PATCH was sent, and confirms that correcting the value preserves the edited title. |
| Cover typing and paste and verify the sent amount without publishing a real trip | Widget tests use the real editor and repository with a mocked HTTP adapter for both draft creation and editing. |
| Preserve existing monetary values when editing another field | Each language has a title-only edit test that sends the original `9999999999.99`. The backend API test also verifies omission on PATCH. |
| Keep changes within SAFRA-22 | The implementation diff covers editor validation, localization, a related API schema check, and regression tests. Verification used mocked mobile requests and isolated backend fixtures. |

## Physical-device verification

Use a disposable local API and database with a test agency account. Connect a USB-debugging-enabled Android phone and run these commands from `mobile`.

```powershell
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=SAFRA_API_URL=http://127.0.0.1:8000/api/v1
```

1. Set the app to French. Type `1500,50`, save a draft, and verify the local API reports `1500.50`. Reopen the draft, paste `1 500,50`, and verify the same result.
2. Enter `1,500` and try to save. Confirm that the French field error is visible and the draft and other form entries retain their values. Correct the price and save.
3. Repeat with English `1500.50` and Arabic `١٥٠٠٫٥٠`. Check the decimal key on each available keyboard and repeat using paste.
4. Reopen a draft with cents in each language, edit the title only, and confirm that the saved price retains its exact value.

## Files and Git status

The verified implementation had 11 modified files and three new files, with 584 insertions and 37 deletions when counting the new files. This report adds one untracked documentation file. All changes are local and unstaged on `fix/s2-decimal-price`.

| File | Status and purpose |
| --- | --- |
| [mobile/lib/features/agency/presentation/agency_forms.dart](../mobile/lib/features/agency/presentation/agency_forms.dart) | Modified. Integrates parsing, localized prefill, and field validation. |
| [mobile/lib/features/agency/agency_trip_price.dart](../mobile/lib/features/agency/agency_trip_price.dart) | New. Validates and normalizes price input. |
| [mobile/lib/l10n/app_en.arb](../mobile/lib/l10n/app_en.arb) | Modified. English validation messages. |
| [mobile/lib/l10n/app_fr.arb](../mobile/lib/l10n/app_fr.arb) | Modified. French validation messages. |
| [mobile/lib/l10n/app_ar.arb](../mobile/lib/l10n/app_ar.arb) | Modified. Arabic validation messages. |
| [mobile/lib/l10n/app_localizations.dart](../mobile/lib/l10n/app_localizations.dart) | Modified. Generated localization interface. |
| [mobile/lib/l10n/app_localizations_en.dart](../mobile/lib/l10n/app_localizations_en.dart) | Modified. Generated English localization. |
| [mobile/lib/l10n/app_localizations_fr.dart](../mobile/lib/l10n/app_localizations_fr.dart) | Modified. Generated French localization. |
| [mobile/lib/l10n/app_localizations_ar.dart](../mobile/lib/l10n/app_localizations_ar.dart) | Modified. Generated Arabic localization. |
| [mobile/lib/l10n/translation_lookup.dart](../mobile/lib/l10n/translation_lookup.dart) | Modified. Removes the previous combined capacity and price warning lookup. |
| [mobile/test/features/agency/agency_trip_price_parser_test.dart](../mobile/test/features/agency/agency_trip_price_parser_test.dart) | New. Price parser regressions. |
| [mobile/test/features/agency/agency_trip_price_test.dart](../mobile/test/features/agency/agency_trip_price_test.dart) | New. Editor and outgoing request regressions. |
| [backend/app/modules/trips/schemas.py](../backend/app/modules/trips/schemas.py) | Modified. Rejects explicit null prices in edits. |
| [backend/tests/unit/test_trip_service.py](../backend/tests/unit/test_trip_service.py) | Modified. Verifies API price validation and exact round trips. |
