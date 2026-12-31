# Agency profiles, map selection and nearby trips

## Implementation

Traveler and agency profiles share the traveler’s green identity card. The agency card displays the logo, agency name and contact email and retains the existing photo editor, offline picture cache and profile edit route.

The shared picker serves draft and permitted published trip edits, new expeditions, and traveler and guest Explore searches. A saved pin takes priority. New departures can start from the registered agency address, while destinations use their own city or wilaya. Search runs on submission. Moving the map adjusts the candidate point and **Review location** resolves its address. **Confirm location** applies the exact pin, canonical wilaya, city and address together. Back discards the candidate. Manual text edits clear the corresponding stale pin. Published changes retain the revision, operations lock and notification flow.

Explore’s **Nearest departure** applies the existing filters, sorts the full result set by Haversine distance, then paginates. Start time and trip ID break ties. Missing departure points sort last. The selected reference lives in page memory. Cached pages have distinct reference fingerprints, filter and pagination scopes. Offline Explore identifies partial saved results. English, French and Arabic are supported. Device GPS acquisition remains a separate future improvement.

## Backend configuration

| Provider | Backend environment | Behavior |
| --- | --- | --- |
| Geoapify | Set `GEOCODING_PROVIDER=geoapify` and inject `GEOAPIFY_API_KEY` through backend secrets. | Hosted forward and reverse geocoding. No Nominatim server is needed. |
| Nominatim-compatible | Set `GEOCODING_PROVIDER=nominatim` and `GEOCODING_BASE_URL` to the operator-managed instance. | Existing installations that only set the base URL keep working. HTTPS is required except on loopback. |
| Manual selection | Leave the default Nominatim base URL empty. | Bundled wilaya search and manual address review remain available. Map imagery depends on tile availability. |

Both providers use the existing FastAPI POST endpoints, `/locations/search` and `/locations/reverse`. Geoapify receives the submitted text or reviewed pin and the requested language. Searches filter to Algeria. Foreign and malformed results are discarded. Numeric state codes and normalized state names are checked against Safra’s catalog. Conflicting matches require manual wilaya selection. The picker retains the actual confirmed point independently of the provider’s feature coordinates.

The backend uses a fixed HTTPS Geoapify endpoint, a four-second timeout and a 128 KB response limit. The 256-entry process-local forward-search cache distinguishes providers and languages. Reverse coordinates are uncached. The secret is excluded from settings dumps and representations. Only the server constructs the authenticated upstream request. The adapter logs neither that URL nor upstream error bodies. Infrastructure that inspects outbound HTTPS must likewise omit query strings. Quota responses (402 or 429) become a sanitized 429, allowing manual selection without automatic retries or switching services.

Geoapify results trigger a linked **Powered by Geoapify** credit in the picker. OpenStreetMap contributor and configured tile credits remain visible. [Geoapify forward API](https://apidocs.geoapify.com/docs/geocoding/forward-geocoding/) · [Geoapify reverse API](https://apidocs.geoapify.com/docs/geocoding/reverse-geocoding/) · [OpenStreetMap tile policy](https://operations.osmfoundation.org/policies/tiles/).

## Verification and delivery

- The Geoapify extension passed **40 backend tests** in Conda `cms` across the trip geocoding, service and schema suites. The provider was mocked to exercise search, reverse lookup, Algeria filtering, localized parameters, normalization, cache reuse, key handling and quota exhaustion.
- The Build 6 SDK passed **50 Flutter regressions** after the final profile-card width adjustment and the picker attribution changes. These cover both profile roles, expedition editing, map search and review, Explore and saved nearby pages. Both picker cases also passed with a custom tile configuration, checking Geoapify, OpenStreetMap and tile-provider credits together.
- The preceding implementation passed 453 backend tests with 79 environment-dependent integration skips, and 67 Flutter regressions across nine suites. Flutter library analysis reported informational diagnostics and no errors or warnings.
- Comparison against `android-build-6` (`d786b6a`) found no tracked mobile content differences outside `mobile/lib` and `mobile/test`. The extension adds Dart attribution and backend configuration. No database migration is required. The changes remain Shorebird-patch eligible by source comparison. Physical-device delivery and exhaustion of the live account quota were not exercised.

## Final pre-PR verification

Final regression run after the coordinate-preservation fix: **455 backend tests passed**, 79 environment-dependent integration tests skipped, and four existing push-notification deprecation warnings. **All 67 Flutter tests passed** across the nine affected suites using the Build 6 SDK. The working-tree whitespace check passed.

Safra’s FastAPI application handled the requests in-process through its real middleware, routes, configured backend credential and outbound HTTPS connection to Geoapify. Public city-center coordinates were used. All five forward searches below returned a city name, address label, plausible coordinates and the expected catalog code. All five reverse lookups returned HTTP 200, a nonempty address and city, the expected code, and the exact input coordinate pair.

| Forward query | Language | Wilaya | Reverse pin | Reverse address landmark or street |
| --- | --- | --- | --- | --- |
| Tiaret | English | 14 | 35.370, 1.321 | طريق حميري محمد |
| Algiers | English | 16 | 36.776, 3.060 | Boulevard Zighoud Youcef (French reverse) |
| قسنطينة | Arabic | 25 | 36.365, 6.614 | درب السياح |
| El Khroub | French | 25 | 36.263, 6.695 | Caserne de maintenance de transmission |
| Azeffoun | English | 15 | 36.898, 4.420 | Direction du Port, RN 24 |

The additional French searches `Alger` and `Alger Centre` returned labeled features with code 16 and an empty city field. The application leaves the municipality open for reverse lookup or manual review. A provider's address label can contain a neighborhood and can mix scripts according to available map data.

The live checks exposed small coordinate changes when reverse geocoding snapped to an upstream feature. FastAPI now takes only the address information from that feature and returns the original pin coordinates for both providers. Mock regressions enforce this contract. Geocoding unit tests now explicitly select Nominatim when exercising private-endpoint restrictions and override the key with an empty value for the missing-key case, isolating tests from developer dotenv settings.

The configured key had zero exact matches across 1,005 files checked, covering Git-tracked working files, nonignored additions and 80 local backend/mobile logs. It was absent from live responses, response headers and captured request logs. The local dotenv file is Git-ignored. Reverse lookup coordinates and the provider URL with credentials are excluded from application logging. External infrastructure logs were outside this verification.

The working tree contains the feature on top of local `origin/main` at `e59cafd`. Review covered the backend API and provider, response compatibility, profile and picker screens, form updates, localization, offline cache scoping and regression tests. Desktop registrants reported by Git have no content diff. There is no database migration. The Build 6 comparison has no mobile content changes outside Dart library and test files. Public guest lookups share the configured provider quota; the application handles provider exhaustion, and deployment-wide rate limits depend on operator configuration.

## Files

- **Backend** — `backend/.env.example`, `app/core/config.py`, `app/api/v1/router.py`, `app/modules/trips/{geocoding,router,schemas,service}.py` and `tests/unit/{test_trip_geocoding,test_trip_service}.py`, relative to `backend/`.
- **Mobile data and screens** — `data/models/trip_models.dart`, `data/repositories/{geocoding_repository,trips_repository}.dart`, `features/profile/{profile_identity_card,profile_page}.dart`, `features/agency/presentation/{agency_forms,agency_pages,agency_published_trip_page}.dart`, `features/explore/{explore_page,remote_trip_card}.dart` and `features/trip_details/{location_picker,trip_location_map}.dart`, relative to `mobile/lib/`.
- **Localization and tests** — English, French and Arabic ARBs and generated Dart localizations under `mobile/lib/l10n/`. Changed Flutter tests cover trip repositories, agency navigation, agency and traveler profiles, expedition lifecycle, Explore and the map picker.
