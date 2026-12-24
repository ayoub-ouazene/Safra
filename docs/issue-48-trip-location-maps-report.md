# SAFRA-21 · Precise departure and destination locations

## Starting point

**Integration note (25 December 2026):** the agency profile branch also used revision
`20261224_0022`. The merged chain retains main's coordinate migration at that ID and
adds `20261225_0023` for agency social links. Revision 0023 inspects the existing
schema and adds missing social fields or map fields/constraints, so a database
previously stamped 0022 by either branch converges safely. Use `alembic upgrade head`
to apply the complete merged schema. The SQL and test results below describe the
original coordinate implementation before this integration.

GitHub issue #48 calls for independent optional pins alongside the existing route descriptions. The working tree was clean on `feature/s2-trip-location-maps`. GitHub's `main`, local `origin/main`, and the branch all pointed to `d3ae1d0e7b318aa6e072ad2150b18eb638089b60` before implementation. Alembic reported a sole head of `20261224_0021`, which introduced offline QR check-in receipts. [GitHub issue #48](https://github.com/ayoub-ouazene/Safra/issues/48)

The trip model and API already held wilaya, free-text city, and location descriptions. The bundled catalog supplied 58 wilaya codes and localized names without geocoding coordinates. Drafts use the agency trip create and update API. Upcoming published trips use the unified revision-checked editor and its multipart cover endpoint. Traveler, guest, shared-link, and agency preview pages share the same listing sections. Existing offline repositories cache trip API JSON, so coordinate fields travel with the cached records through the same paths. Verification extends the existing trip API, published update, agency lifecycle, and traveler details tests.

## Map provider decision

| Option | Cost and credentials | Algeria, Android, and operational tradeoffs |
| --- | --- | --- |
| Flutter Map with standard OSM raster tiles | The renderer is open source and pure Flutter. The public tile service requires no key and has no published numeric quota. Capacity is limited, access can be blocked, and service is best-effort. | OSM maintains an Algeria mapping project, with detail varying by locality. Android uses a Dart renderer and on-demand XYZ tiles. Requests disclose the IP and viewed tile area to the provider. Caching visible tiles according to HTTP headers reduces repeated traffic. Visible OSM attribution is required. [Flutter Map](https://pub.dev/packages/flutter_map) · [OSM Algeria](https://wiki.openstreetmap.org/wiki/Algeria) · [OSMF tile policy](https://operations.osmfoundation.org/policies/tiles/) · [OSM copyright](https://www.openstreetmap.org/copyright) |
| Google Maps SDK for Flutter | Requires a Google Cloud project, billing setup, and an API key. The native Maps SDK SKU currently lists unlimited free loads. Dynamic Maps lists 10,000 free monthly loads, and Routes and Places have separate pricing. | Google documents Algeria coverage for map tiles, geocoding, and driving directions. The Android integration adds a platform plugin and SDK, associated attribution, and provider terms for data and connectivity. [Flutter setup](https://developers.google.com/maps/flutter-package/config) · [Pricing](https://developers.google.com/maps/billing-and-pricing/pricing) · [Algeria coverage](https://developers.google.com/maps/coverage) |
| MapTiler Cloud XYZ or OpenFreeMap | MapTiler requires a key and has usage-limited Free service for testing, personal or noncommercial use. Commercial use is on paid plans. OpenFreeMap advertises public vector tiles without a key or stated request cap. | Both use OSM-derived data. MapTiler XYZ could use the same renderer with revised attribution and terms. OpenFreeMap requires a vector tile renderer and its style assets, with attribution for OpenFreeMap, OpenMapTiles, and OSM. Both expose tile viewport requests to the selected service. Coverage and perceived latency in Algeria should be checked at representative rural and urban sites. [MapTiler plans](https://www.maptiler.com/cloud/pricing/) · [OpenFreeMap](https://openfreemap.org/) |

The selected implementation uses Flutter Map 8.4.0 with standard OSM raster tiles for development and policy-compliant light use. It requests the visible viewport on demand, uses Safra's Android package in the client user-agent, links the visible attribution, and uses Flutter Map's HTTP tile cache with a seven-day freshness fallback. It uses no bulk downloads, geocoding, location permission, or device position. A saved pin determines the opening camera. Otherwise, the picker opens near the selected wilaya's administrative seat or at an Algeria-wide view. The bundled seats are approximate camera hints, especially when the free-text city is outside the wilaya seat. Map zoom and pan remain available and only a deliberate confirmed tap stores a pin.

The raster source can be changed at build time with `SAFRA_MAP_TILE_URL`, `SAFRA_MAP_ATTRIBUTION`, and `SAFRA_MAP_ATTRIBUTION_URL`. Use an HTTPS XYZ template with `{z}`, `{x}`, and `{y}`, and give the provider's required credit and license URL. The OSM default always supplies its own credit. Before general release, compare expected viewport traffic and reliability with the operator's terms. A replacement can use the same app behavior with an approved XYZ endpoint. Routing uses the saved coordinate pair and the external Google Maps HTTPS directions URL, which an Android browser can open without a Google Maps installation or API key. Tile requests and external route requests go to their respective providers only when those features are opened. [Flutter Map caching](https://docs.fleaflet.dev/layers/raster-tile-layer/caching) · [Maps URLs](https://developers.google.com/maps/documentation/urls/get-started)

## Behavior and contract

- Create and draft edit keep each point separate from its descriptive fields. The picker starts from the confirmed pin when reopened. Back and Cancel discard the tentative pin. Clear removes the chosen pair independently.
- The published editor includes pin changes in the existing review dialog, expected revision, save request, and traveler notifications. The same operational lock after check-in starts governs both pins. Cover upload can still be included in the same revision-checked operation.
- The shared route card presents departure and destination details and offers **View on map** and **Get directions** for each saved point. Previously cached API JSON retains the descriptions and precise points. The map view displays saved coordinates even when tiles time out, and the form can still use its textual fields.
- Existing trip create, draft patch, agency listing, published details, public search, and public detail contracts gain four optional numeric fields. The fields are `departure_latitude`, `departure_longitude`, `destination_latitude`, and `destination_longitude`. For a given endpoint, omit both fields to preserve a saved value, supply two numbers to replace it, or send two nulls to clear it. Partial, mixed-null, out-of-range, non-finite, string, and Boolean input is rejected. Zero and the inclusive latitude and longitude boundaries are accepted. The multipart published cover endpoint accepts the same fields inside its existing `changes` JSON.
- Older APKs can omit the new fields. Existing rows and older cache entries with absent fields have no pin. The change uses the existing cache serialization and check-in storage. Web Mercator displays polar coordinates at its projection limit, while API responses, displayed numeric coordinates, and directions retain the actual value.

## Database and production order

Revision `20261224_0022` adds four nullable `DOUBLE PRECISION` columns and two per-pair check constraints. No data backfill is needed. Apply this migration before rolling out the updated backend, since the SQLAlchemy model will select the new columns. Then roll out the app after the updated API is reachable. A database downgrade drops saved pin values. Schemas at the previous revision retain the rest of the trip and check-in data.

The exact PostgreSQL upgrade below was generated by Alembic with `upgrade 20261224_0021:20261224_0022 --sql`. Check that the target database is at the starting revision before applying it in staging or production.

```sql
BEGIN;

-- Running upgrade 20261224_0021 -> 20261224_0022

ALTER TABLE trips ADD COLUMN departure_latitude DOUBLE PRECISION;

ALTER TABLE trips ADD COLUMN departure_longitude DOUBLE PRECISION;

ALTER TABLE trips ADD CONSTRAINT trips_departure_coordinates_check CHECK ((departure_latitude IS NULL AND departure_longitude IS NULL) OR (departure_latitude IS NOT NULL AND departure_longitude IS NOT NULL AND departure_latitude BETWEEN -90 AND 90 AND departure_longitude BETWEEN -180 AND 180));

ALTER TABLE trips ADD COLUMN destination_latitude DOUBLE PRECISION;

ALTER TABLE trips ADD COLUMN destination_longitude DOUBLE PRECISION;

ALTER TABLE trips ADD CONSTRAINT trips_destination_coordinates_check CHECK ((destination_latitude IS NULL AND destination_longitude IS NULL) OR (destination_latitude IS NOT NULL AND destination_longitude IS NOT NULL AND destination_latitude BETWEEN -90 AND 90 AND destination_longitude BETWEEN -180 AND 180));

UPDATE alembic_version SET version_num='20261224_0022' WHERE alembic_version.version_num = '20261224_0021';

COMMIT;
```

## Physical Android verification

The kit is at `backend/secrets/issue-48-android`. Its PostgreSQL 17 cluster listens on `127.0.0.1:55448`, and FastAPI listens on `127.0.0.1:8048`. The fixture sets its own local connection and uses synthetic accounts. The fixture API uses local cover storage and disables external email, push delivery, and payments. The smoke check verified health, both logins, the published editor, and guest-readable trips with and without pins.

Use `agency48@example.com` and `traveler48@example.com` with the local test password `Safra48-local-demo!`. The kit seeds **Bejaia with precise locations**, **Oran with descriptions only**, and **Bejaia map practice draft**.

### Start the database in terminal 1

```powershell
$kit = 'C:\Ayyoub\Safra\backend\secrets\issue-48-android'
$pg = Join-Path $env:TEMP 'safra-phase1-pgtools\node_modules\@embedded-postgres\windows-x64\native\bin'
if (!(Test-Path -LiteralPath "$kit\data\PG_VERSION")) {
    & "$pg\initdb.exe" -D "$kit\data" -U safra48_local -A trust -E UTF8
    if ($LASTEXITCODE) { throw 'Local PostgreSQL initialization failed.' }
}
& "$pg\pg_isready.exe" -h 127.0.0.1 -p 55448 -d safra48_android
if ($LASTEXITCODE) {
    & "$pg\postgres.exe" -D "$kit\data" -h 127.0.0.1 -p 55448
}
```

Start the server in the foreground as above. If those binaries have been removed from the temporary directory, set `$pg` to the `bin` directory of a local PostgreSQL 17 installation.

### Prepare and start the API in terminal 2

```powershell
$kit = 'C:\Ayyoub\Safra\backend\secrets\issue-48-android'
$cms = 'C:\Users\PC\miniconda3\envs\cms\python.exe'
Set-Location -LiteralPath $kit
& $cms .\fixture.py prepare
if ($LASTEXITCODE) { throw 'Local fixtures could not be prepared.' }
& $cms .\fixture.py serve
```

### Verify and connect a USB device in terminal 3

```powershell
$kit = 'C:\Ayyoub\Safra\backend\secrets\issue-48-android'
$cms = 'C:\Users\PC\miniconda3\envs\cms\python.exe'
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
$flutter = 'C:\Ayyoub\src\flutter\bin\flutter.bat'
& $cms "$kit\fixture.py" verify
Invoke-RestMethod http://127.0.0.1:8048/api/v1/health
& $adb devices -l
$device = '<USB device serial>'
& $adb -s $device reverse tcp:8048 tcp:8048
Set-Location -LiteralPath 'C:\Ayyoub\Safra\mobile'
& $flutter run -d $device --debug --dart-define=SAFRA_API_URL=http://127.0.0.1:8048/api/v1
```

Use a USB-debuggable test device or Android user profile, since the debug app has the same application ID as Safra's release. Approve the device's USB debugging prompt. For the directions checks, confirm a browser works on the device.

### Manual checklist

- [ ] Create a new draft as the agency with valid text fields and no pins. Reopen, select each wilaya and place both pins. Pan and zoom, move one pin, cancel, and check that the previously confirmed value is still shown. Remove one pin and confirm the other pin and both text descriptions are intact. Save and reopen the draft.
- [ ] Preview the draft and verify the right endpoint has **View on map** and **Get directions**. Upload a local cover and complete the registration form if publishing the new draft.
- [ ] Use **Edit trip details** on the published Bejaia trip. Review and save a pin edit alone, a description edit alone, then a change with a local cover replacement. Remove and re-add a pin. Use a second session to verify a stale revision asks for a reload.
- [ ] As the traveler and as a guest, open both published trips. Check both map pins, open directions, and confirm the destination matches the chosen endpoint. Test the browser fallback on a device without Google Maps. Confirm Oran shows its descriptive route with no map actions.
- [ ] As a traveler, load the Bejaia trip online, then go offline. Reopen the cached details and copy the saved coordinates from the map. Use an area with uncached tiles to check the failure message. Reconnect and retry. Verify the cached route descriptions and other trip operations remain usable under their existing offline rules.
- [ ] Make and confirm a traveler reservation for Bejaia if testing QR. Start check-in as the agency, open **Edit trip details**, and confirm the pin controls are locked while title, description, and cover still follow their existing rules. End check-in and verify the location lock persists. Exercise the existing QR flow after downloading its offline roster.
- [ ] Repeat the picker, review, and traveler actions in English, French, and Arabic. Check RTL direction, large Android font scale, a narrow screen, and opening the picker with the keyboard visible.
- [ ] While signed out, open agency registration and select **Scan ID**. On the front capture screen, test the torch on and off and confirm the capture button becomes available when the light transition finishes. Capture both sides of an authorized test card and verify the autofill locally before leaving the form. If the device has no torch, verify the scanner reports that condition and still accepts capture. Repeat on a release-mode device build to exercise the R8 keep rules.

### Reset or stop the fixture

Stop the debug run and press Ctrl+C in terminal 2 to stop FastAPI. Leave PostgreSQL running if resetting. Reset drops and recreates only the local Android fixture database and seeds the original test accounts and trips.

```powershell
& $adb -s $device reverse --remove tcp:8048
& $cms "$kit\fixture.py" reset
# Start fixture.py serve again after reset. To stop PostgreSQL:
$pg = Join-Path $env:TEMP 'safra-phase1-pgtools\node_modules\@embedded-postgres\windows-x64\native\bin'
& "$pg\pg_ctl.exe" -D "$kit\data" -m fast -w stop
```

The fixture reset was verified. The workspace sandbox denied the PostgreSQL stop signal after reset, so the seeded loopback cluster was left running. FastAPI was stopped. The database startup commands above detect the running cluster.

## Modified files

- Backend ORM and contracts in `backend/app/db/models_trips.py`, `backend/app/modules/trips/schemas.py`, and `backend/app/modules/trips/published_updates.py`.
- Migration in `backend/alembic/versions/20261224_0022_trip_coordinates.py`.
- Backend tests in `backend/tests/unit/test_trip_schemas.py`, `backend/tests/unit/test_trip_service.py`, `backend/tests/integration/test_published_trip_updates_postgres.py`, and `backend/tests/integration/test_trip_coordinates_migration_postgres.py`.
- Flutter trip models, agency repository, creation form, published editor, agency preview, and shared listing in `mobile/lib/data/models`, `mobile/lib/features/agency`, and `mobile/lib/features/trip_details`. The new map and wilaya center files are `trip_location_map.dart` and `wilaya_map_centers.dart`.
- English, French, and Arabic catalogs, generated localizations, and notification field formatting in `mobile/lib/l10n`. Map dependencies are recorded in `mobile/pubspec.yaml` and `mobile/pubspec.lock`.
- Flutter tests in `mobile/test/features/trip_location_map_test.dart`, `mobile/test/features/agency/agency_expedition_lifecycle_test.dart`, and `mobile/test/features/trip_details_test.dart`.

## Verification results

| Check | Result |
| --- | --- |
| Focused backend tests | 46 passed. |
| Full backend suite on isolated PostgreSQL | 421 passed, 2 failed, 1 skipped. Both failures reproduced on unchanged `main`. The schema smoke test still asserts the old exact table inventory. The reservation migration test upgrades to `head` while asserting revision `20261220_0011`. The real Cloudinary test skipped because external credentials were absent. |
| PostgreSQL migration | Upgraded from `20261224_0021`, downgraded, and re-upgraded to `20261224_0022`. Full row snapshots matched for trips excluding the new fields, agency accounts, users, reservations, participants, check-in sessions and attendance, and offline check-in receipts. Direct SQL rejected half-pairs, NaN, infinity, and out-of-range coordinates. |
| Isolated API smoke check | Passed for both account logins, public details with and without coordinates, published editor revision retrieval, and a multipart cover replacement submitted with a pin edit. |
| Focused Flutter tests | Eight passed in the host export, including independent pins in draft submission, confirmation and cancellation, published pin removal, traveler and preview actions, external directions, and tile failure in Arabic RTL. |
| Full Flutter suites | Feature branch 360 passed and 44 failed. Unchanged `main` 354 passed and 44 failed. All 44 failing test names matched. |
| Flutter analysis | Passed with `--no-fatal-infos`. The installed SDK reported 169 informational diagnostics, including its Material API deprecation notices. |
| Android debug compilation | `flutter build apk --debug --no-pub --target-platform android-arm64 --dart-define=SAFRA_API_URL=http://127.0.0.1:8048/api/v1` passed on both the feature branch and unchanged `main`. The compiled feature manifest uses `com.safra.app` and declares no location permissions. |
| Backend quality checks | Repository-wide Ruff findings match unchanged `main`. The new migration and migration test pass Ruff, the checked published editor service and integration files pass Ruff formatting, and backend compilation passed. |

The installed Windows Flutter SDK reaches the existing `dartcv4` hook and stops because the system CMake and Visual Studio C++ toolchain are unavailable. This occurred on the feature and unchanged `main`. For equivalent host verification, temporary exports used the same installed Dart package sources with only the `dartcv4` native hook omitted. SQLite native assets remained enabled.

The Android build used the normal native hook. The first attempt stalled fetching OpenCV. The retry used the cached OpenCV 4.13.0 source and the installed Android CMake and NDK. The Flutter Map dependency adds nine pure-Dart packages to the lockfile, including Flutter Map and `latlong2`. Android map rendering adds no native plugin or bundled geographic tiles.

The feature debug APK measured 267,705,436 bytes and the equivalent `main` debug APK measured 266,690,691 bytes. The increase was 1,014,745 bytes (0.97 MiB, 0.38%). These measurements use the same build command. A release APK size was outside this debug verification.

## Remaining limitations

The manual checklist awaits a physical Android device. ADB listed no authorized device during this run. Tile and routing coverage in rural Algeria depend on the map and directions providers, and Safra cannot guarantee tile availability offline. The local reference data positions the picker around wilaya seats. The agency supplies the actual pin.

## PR #106 integration

The checkout was already at merge commit `01ac969` on `feature/s2-trip-location-maps`, with SAFRA-21 commit `122eff7` and `origin/main` commit `4f29a66` as parents. Git had no unresolved entries. The merged camera source, ONNX R8 keep rules, and production signing configuration match `origin/main`. The map implementation and the Flutter app version `0.1.0+5` are present together. [PR #106](https://github.com/ayoub-ouazene/Safra/pull/106)

Flutter 3.50.2 pins `test_api` to `0.7.14`, while the merged lockfile initially held `0.7.12`. Regeneration updated `test_api` and restored its transitive dependency `listen` at `1.0.1`. The locked map, camera, IDLens and ONNX runtime packages are the same as in the merge. `flutter pub get --offline --enforce-lockfile` passed after regeneration.

Alembic still reports `20261224_0022` as its sole head following `20261224_0021`. Freshly generated SQL matched the SQL above exactly. All 46 focused backend tests passed against the local PostgreSQL cluster, including the migration round trip and data preservation checks. The existing fixture prepared successfully on the integrated checkout with its API and database settings intact.

The selected Flutter map, trip details, expedition editing, registration, localization, and offline check-in suites had 44 passes and 15 failures. All 15 failing test names match the pre-merge SAFRA-21 run. The map widget, trip details, localization, and offline check-in suites passed. Two additional mocked camera tests verified front capture after a torch transition and usable capture controls when the torch is unavailable. All 14 map labels and three torch labels retained their English, French, and Arabic translations.

The integrated debug build completed as `com.safra.app` version `0.1.0+5`, with the camera permission and without location permissions in its manifest. The APK contains both IDLens ONNX models, ARM64 ONNX and JNI libraries, and both map and OCR controls. Flutter application analysis passed with `--no-fatal-infos`, reporting 101 informational diagnostics. ADB listed no devices or emulators. Live camera capture, OCR recognition, and tile loading on a physical device remain on the manual checklist.

Android release compilation, R8 shrinking, native library merging, and Flutter asset copying passed. The fresh R8 mapping retained the names of `OnnxTensor`, `OrtEnvironment`, `OrtSession`, and `OrtSession.SessionOptions`. The merged ARM64 release libraries include ONNX Runtime and its JNI bridge, both IDLens ONNX models are in the release Flutter assets, and the compiled Flutter app contains the map action and camera light labels. The release checks stopped at intermediate build outputs, with the signing configuration preserved.
