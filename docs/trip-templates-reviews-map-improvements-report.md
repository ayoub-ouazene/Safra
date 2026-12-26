# Previous trip templates, agency reviews and map selection

Implemented on `feature/trip-templates-agency-reviews` against `375143a`, the commit tagged `android-build-5`. [Issue #61](https://github.com/ayoub-ouazene/Safra/issues/61) · [Issue #111](https://github.com/ayoub-ouazene/Safra/issues/111)

## Agency workflow

Open an ended expedition in agency trip management and choose **Use as template**. The new trip opens in preparation, where the agency can edit logistics, replace the cover and revise or publish the copied registration form. An unscheduled draft can be saved and reopened. Dates must be set before the public listing preview or publication.

The server accepts an owned, visible trip whose end time has passed and whose status is published, completed or archived. `POST /api/v1/agency/trips/{id}/template` locks the source and commits the draft, media links, form version and fields together. The mobile action sends an `Idempotency-Key` and reuses it after a failed attempt. Repeating the request with the same key for that source returns the same trip.

The copy includes the title, description, category, departure and destination descriptions and pins, price, capacity, companion rules, inclusions, exclusions, itinerary, requirements and active public trip photos. Each photo gets a new trip-media row with its cover flag, display order and alternative text. The underlying image is an immutable uploaded file with a restrictive foreign key. Replacing a cover changes only the selected trip’s link. The form editor’s current definition (latest draft if present, otherwise the published version) supplies the questions, options, validations, file constraints, order and scopes. Each copied field and form version receives a fresh ID.

Both schedule timestamps and the publication timestamp start empty. The copied duration is recalculated when both new dates are supplied. The existing published-form and active-cover requirements still apply. Reservations, submitted answers, participant records, passes, waitlists, payments, announcements, memories and check-in records have no copy path.

Older clients call the existing agency list and receive dated trips. The updated client sends `include_undated=true` and stores its response in a separate cache scope. It can read the previous scope when first opened offline. This keeps the original cache format readable across a patch rollback. The dashboard renders an unset departure as “Dates pending”. Check-in on an unscheduled draft returns a conflict.

## Traveler workflow and public reviews

**Rate this agency** appears on an eligible entry in the traveler’s trip history. The editor loads any existing review and lets the traveler change the stars, edit the comment or clear it. Eligibility means the authenticated traveler booked a confirmed reservation on a visible, ended, published/completed/archived trip for an active agency. Pending, rejected, waitlisted and cancellation-requested bookings are ineligible. This definition uses the reservation and trip records. Attendance scanning is optional in Safra.

| API under `/api/v1` | Behavior |
| --- | --- |
| `GET /me/reservations/{id}/agency-review` | Returns the eligible owner’s existing review or null. |
| `PUT /me/reservations/{id}/agency-review` | Takes an integer from 1 to 5 and an optional public comment of up to 1,500 characters. Replacing a review keeps one row per reservation. |
| `GET /agencies/{id}/reviews?limit=10&offset=0` | Returns the agency-wide average, count and a newest-first page. The empty result has a null average, zero count and an empty list. |

The write path checks role and ownership, derives the agency through the reservation and trip, locks the reservation and trip, and uses the reservation ID as the review’s primary key. Public items contain only the rating and traveler-supplied comment. Private agency reporting continues through its own routes and tables. Later changes to a reservation’s status do not remove an existing rating from the agency average.

The mobile agency profile and shared trip listing show the average, count and paginated reviews. The public website’s trip page shows the aggregate and the three latest reviews. Each interface distinguishes an empty list from a failed request. Mobile and web labels support English, French and Arabic.

## Map behavior

| Starting context | Initial camera |
| --- | --- |
| Saved pin, including zero-valued coordinates | Center on the saved point at zoom 13. |
| City matches the selected wilaya’s administrative seat | Use its bundled seat coordinates at zoom 11. Matching uses the localized catalog names and the English alias Algiers. |
| Known wilaya and unrecognized or empty city | Center on the wilaya seat at regional zoom 8, or zoom 6 for the configured larger regions. |
| Missing or unrecognized wilaya | Fit Algeria’s bounds to the available map area. |

The initial camera never creates a pin. Tap to place or move a pin, or pan and use **Place pin at map center**. Confirm returns the selected point to the editor. Back or Cancel discards picker changes. Remove clears the coordinate pair on save. The field, picker and published-change confirmation show localized states. Descriptive address fields retain the agency’s text. Directions still use the full coordinate pair. Tile retry, the saved point and attribution remain available when the basemap fails. The implementation uses bundled reference data and the existing map packages and requests no device location permission.

## Database migration

Apply Alembic revision `20261226_0028` after `20261225_0027` before enabling the new API. From `backend` in the configured deployment environment, the migration command is `python -m alembic upgrade 20261226_0028`. Existing schedules and reservation records require no backfill. The following is the PostgreSQL application DDL. Alembic also updates its revision marker inside the transaction.

```sql
ALTER TABLE trips ALTER COLUMN starts_at DROP NOT NULL;
ALTER TABLE trips ALTER COLUMN ends_at DROP NOT NULL;
ALTER TABLE trips ADD CONSTRAINT trips_schedule_required CHECK (
    (starts_at IS NOT NULL AND ends_at IS NOT NULL)
    OR (status IN ('draft', 'cancelled') AND starts_at IS NULL AND ends_at IS NULL)
);

CREATE TABLE agency_reviews (
    reservation_id UUID PRIMARY KEY REFERENCES reservations(id) ON DELETE CASCADE,
    rating SMALLINT NOT NULL,
    comment VARCHAR(1500),
    created_at TIMESTAMPTZ DEFAULT now() NOT NULL,
    CONSTRAINT agency_reviews_rating_range CHECK (rating BETWEEN 1 AND 5)
);
```

An application rollback can leave this additive migration installed with the compatible backend. The schema downgrade refuses to discard reviews or reintroduce required dates while unscheduled trips exist. The legacy backend itself assumes non-null trip dates.

## Changed files

Paths in each row are relative to the directory in the first column.

| Directory | Files |
| --- | --- |
| `backend/alembic/versions` | `20261226_0028_templates_reviews.py` |
| `backend/app` | `api/v1/router.py`, `db/models_trips.py`, `db/models_reservations.py` |
| `backend/app/modules` | `trips/router.py`, `trips/schemas.py`, `trips/service.py`, `reviews/router.py`, `reservations/history.py`, `reservations/checkin.py`, `admin/router.py` |
| `backend/tests/unit` | `test_reservations_api.py`, `test_trip_templates_and_reviews.py` |
| `mobile/lib` | `core/storage/offline_cache_service.dart`, `data/models/trip_history_models.dart` |
| `mobile/lib/features/agency` | `agency_models.dart`, `agency_repository.dart`, `public_agency_profile_page.dart` |
| `mobile/lib/features/agency/presentation` | `agency_expedition_page.dart`, `agency_expedition_preview.dart`, `agency_forms.dart`, `agency_pages.dart`, `agency_published_trip_page.dart`, `agency_widgets.dart` |
| `mobile/lib/features` | `profile/traveler_trip_history_page.dart`, `reviews/agency_reviews.dart`, `trip_details/trip_listing_sections.dart`, `trip_details/trip_location_map.dart`, `trip_details/wilaya_map_centers.dart` |
| `mobile/lib/l10n` | English, French and Arabic `app_*.arb` files and the four generated `app_localizations*.dart` bindings |
| `mobile/test/features` | `agency/agency_expedition_lifecycle_test.dart`, `agency_reviews_test.dart`, `trip_location_map_test.dart` |
| `web` | `app/trips/[tripId]/page.js`, `lib/public-trip.js`, `lib/site-i18n.js`, `tests/public-trip.test.mjs` |
| `dashboard` | `app/(private)/trips/page.jsx` |
| `docs` | This report |

## Verification

| Check | Result |
| --- | --- |
| Backend unit suite in Conda `cms` | **443 passed**. Four Firebase message-token deprecation warnings. The suite includes the new ownership, idempotent retry, form and cover isolation, date validation, review eligibility, privacy, editing, aggregation and pagination regressions. |
| Flutter regressions | **55 passed** across the agency expedition lifecycle, review editor and empty state, map picker, shared trip details and offline cache. Tests exercised French and Arabic layouts, cancellation, coordinate precision and publication readiness. |
| Flutter localization and analysis | `flutter gen-l10n` succeeded. `flutter analyze --no-pub` exited 1 with 194 information messages and two warnings, and zero analyzer errors. The warnings are redundant null assertions in `pricing_navigation_test.dart`. The new review widget and test follow the app’s existing Material import, which this SDK flags as deprecated. |
| Website | `npm.cmd test` passed all **14** tests, including the new review preview cases for invalid IDs, empty results, ratings and service errors. |
| Migration | `python -m alembic upgrade 20261225_0027:head --sql` generated the PostgreSQL DDL above and the expected Alembic version update. |

The backend run used `python -m pytest -q -p no:cacheprovider backend/tests/unit` from the repository root with `backend` on `PYTHONPATH` and the suite’s existing test fixtures. Full-suite order exposed SQLite fixtures that clear ORM ID defaults. The copy operation now allocates IDs for its media and question rows explicitly, as the existing upload and form editors do.

Flutter checks used the installed Flutter 3.50.2 and Dart 3.14.2. The normal Windows `flutter test --no-pub` command stopped before test execution because the existing `dartcv4` native hook could not find system CMake. The successful widget run used a temporary `--packages` map pointing at the same installed Dart sources, with only the OCR package rooted at its `lib` directory to omit its host build hook. SQLite’s native hook stayed enabled. This run verifies the Dart and widget paths in the existing checkout. It does not exercise native OCR.

## Android Build 5 and remaining verification

The mobile changes use Dart, generated localization code and existing bundled data. They add no native dependency, Android permission, resource, platform code or local database migration. They are candidates for a Dart patch on the three existing releases, `0.1.0+4005`, `0.1.0+4006` and `0.1.0+4007`. The working tree already contained generated platform-file and dependency-lock changes before this work. A release comparison must use Build 5’s original dependency lock and native inputs. [Build 5 runbook](issue-57-shorebird-integration-report.md)

Deployment order is PostgreSQL migration, compatible backend, then the mobile patch and website. Local checks covered the code and generated migration SQL. PostgreSQL execution and concurrent requests under PostgreSQL locks, production image delivery, real-device map tiles and Shorebird delivery on each ABI remain unverified. No database was migrated, release built or patch published during this work.
