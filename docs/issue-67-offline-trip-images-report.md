# Issue #67 · Offline trip cover images

## Confirmed root cause

Explore used `!offline` to switch from `Image.network` directly to a placeholder whenever Safra showed saved data. The same card and cover URL reproduced that switch in a widget test on revision `a14b972`. Flutter's decoded image cache lives in memory, so removing the condition alone could not restore covers after the process exited. The existing Drift snapshots kept URL metadata and let the listing load offline, while trip details and reservation details fetched cover images independently with `Image.network`. [GitHub issue #67](https://github.com/ayoub-ouazene/Safra/issues/67)

## Implementation and cache lifecycle

- Explore and its search results use the same cover component as traveler trip details, reservation trip summaries, and shared public trip details. The component starts when a card or detail section is built. Listing metadata continues loading through the existing repository, pagination, and Drift snapshots. Agency cover upload and preview use their existing path.
- Native builds store validated image bytes in the application cache directory under `public-trip-covers-v1`. The key is a SHA-256 digest of the full unsigned delivery URL. A cover replacement changes the URL and therefore the key. The component shows the placeholder until the new image is available. Cached bytes for the old key remain eligible for eviction.
- The disk budget is **48 MiB and 200 entries**, with least-recently-used eviction and a **30-day idle limit**. Each encoded image is limited to **10 MiB**, and its dimensions are limited to **24 megapixels**. The store serializes reads and writes, validates files before using them, and installs writes through a temporary file and atomic rename. It discards corrupt entries and cleans up interrupted writes on the next cache open. A storage failure still allows a valid image to display online.
- A separate unauthenticated client accepts unsigned Cloudinary public image delivery URLs. The Android test build also accepts the scripted cover route on its configured loopback API origin. Requests send no Safra credentials, follow no redirects, and reject signed URLs, unsupported responses, and responses marked private or `no-store`. No reservation attachments or profile images enter this store.
- A cached URL is reused across screens. Concurrent reads share a pending online request. When Safra has no connection, the component checks disk and shows the standard placeholder for a miss. An interrupted image download can retry when Safra reconnects. The current metadata URL determines which image the UI may use. Loading a previously unseen card or reopening a surface can also retry a miss.
- This cache contains public bytes only and is shared across signed-in accounts on the same device. The existing session gate, account-scoped Drift cleanup, offline banners, and synchronization labels continue to apply to trip and reservation data. [Offline policy](OFFLINE_SYNC.md)

## Modified files

| Area | Files |
| --- | --- |
| Public cover loading and storage | [Cover widget](../mobile/lib/core/widgets/public_trip_cover.dart), [cache and downloader](../mobile/lib/core/storage/trip_cover_cache.dart), [store interface](../mobile/lib/core/storage/trip_cover_store.dart), [native disk store](../mobile/lib/core/storage/trip_cover_store_io.dart), [platform stub](../mobile/lib/core/storage/trip_cover_store_stub.dart) |
| Screens | [Explore](../mobile/lib/features/explore/explore_page.dart), [trip card](../mobile/lib/features/explore/remote_trip_card.dart), [public listing sections](../mobile/lib/features/trip_details/trip_listing_sections.dart), [reservation details](../mobile/lib/features/reservations/reservation_details_page.dart), [agency draft preview](../mobile/lib/features/agency/presentation/agency_expedition_preview.dart) |
| Tests | [Cache tests](../mobile/test/core/storage/trip_cover_cache_test.dart), [widget tests](../mobile/test/features/offline_trip_covers_test.dart), [ticket details regression](../mobile/test/features/reservation_passes_test.dart), [deterministic network fixtures](../mobile/test/support/trip_cover_fixtures.dart) |
| Documentation and device kit | [Offline policy](OFFLINE_SYNC.md), [isolated fixture script](issue-67/fixture.py), and the two widget captures below |

## Automated verification

| Check | Result |
| --- | --- |
| Baseline on `a14b972` | 329 passed, 1 failed. The expedition-management test expects seven action rows and the screen renders nine. The separate baseline widget reproduced the offline cover suppression. [Existing assertion](../mobile/test/features/agency/agency_expedition_lifecycle_test.dart#L312) |
| Focused Flutter tests | 47 passed, including the new cache tests, cold offline Explore and search, reconnection, and trip, reservation ticket and sharing coverage. |
| Full Flutter suite | 343 passed, with the same expedition action-count failure observed on the baseline. |
| Flutter 3.50.2 analysis | Passed with `--no-fatal-infos`. Zero errors and warnings. The SDK reported 144 informational diagnostics. |
| Flutter web build | The isolated cover component compiled successfully. The full app build stops at the existing Drift native SQLite import of `dart:ffi`. The same error reproduced in an isolated copy of `a14b972`. [Drift database](../mobile/lib/core/storage/local_cache_database.dart) |
| Loopback fixture smoke check | Three local password logins passed. Verified distinct JPEGs, listing/detail URL parity, a trip without a cover, a cover recovering from HTTP 503, and a replacement URL. Reset the cover fixtures after the smoke check. The three seeded reservations remained in place and the database had zero push deliveries. |

The restart widget closes and recreates the database, image cache and provider container. It switches accounts and loads both Explore and a previously saved search with zero API calls and zero extra image downloads. Other checks cover misses, corruption, failure recovery, replacement keys, concurrent requests, bounded storage, translated layouts, and the traveler detail surfaces.

## Widget captures

| Online Explore | Explore after an offline restart |
| --- | --- |
| [![Online Explore with a trip cover](issue-67/explore-online.png)](issue-67/explore-online.png) | [![Offline Explore with the same trip cover](issue-67/explore-offline-restart.png)](issue-67/explore-offline-restart.png) |

The captures use the same deterministic test cover. The offline test recreated the Flutter provider container and both local stores before capturing the page.

## Physical Android verification

The prepared PostgreSQL 17.12 cluster is at `backend/secrets/issue-67-android/data`. It listens on `127.0.0.1:55467` and serves `safra67_android` at the existing migration head `20261221_0013`. A fixture wrapper runs the existing FastAPI app on `127.0.0.1:8067` and adds a local JPEG route with request logging. Email, push delivery, and external uploads are disabled server-side. The kit is separate from previous local test databases. Both services were stopped after the smoke check.

| Account | Email |
| --- | --- |
| Amel, traveler | `safra4.amel@example.com` |
| Yacine, traveler | `safra4.yacine@example.com` |
| Tassili Horizons agency owner | `safra4.agency@example.com` |

Use the local fixture password `Safra4-local-demo!` for all three accounts. Djanet and Tikjda start with distinct covers. Oran has no cover. Bejaia's cover starts unavailable so the test can observe a placeholder and recovery.

### Start PostgreSQL

Keep this PowerShell terminal open. If the embedded binaries have moved, point `$pg` at your PostgreSQL 17 bin directory.

```powershell
$kit = 'C:\Ayyoub\Safra\backend\secrets\issue-67-android'
$pg = Join-Path $env:TEMP 'safra-phase1-pgtools\node_modules\@embedded-postgres\windows-x64\native\bin'
& "$pg\postgres.exe" -D "$kit\data" -h 127.0.0.1 -p 55467
```

### Start the API and image route

In another PowerShell terminal, use the fixture directory and Conda `cms`. The same environment block can be used in a separate terminal for the optional fixture commands below.

```powershell
$kit = 'C:\Ayyoub\Safra\backend\secrets\issue-67-android'
$fixture = 'C:\Ayyoub\Safra\docs\issue-67\fixture.py'
$conda = 'C:\Users\PC\miniconda3\Scripts\conda.exe'
Set-Location -LiteralPath $kit
$env:PYTHONPATH = 'C:\Ayyoub\Safra\backend'
$env:DATABASE_URL = 'postgresql+psycopg://safra67_local@127.0.0.1:55467/safra67_android'
$env:MIGRATION_DATABASE_URL = $env:DATABASE_URL
$env:SECRET_KEY = 'safra67-only-disposable-device-fixture'
$env:ACCESS_TOKEN_EXPIRE_MINUTES = '120'
$env:BREVO_API_KEY = ''
$env:FIREBASE_SERVICE_ACCOUNT_JSON = ''
$env:CLOUDINARY_CLOUD_NAME = ''
$env:CLOUDINARY_API_KEY = ''
$env:CLOUDINARY_API_SECRET = ''
& $conda run -n cms --no-capture-output python $fixture serve | Tee-Object -FilePath "$kit\device-api.log"
```

### Run on the USB device

Use a test device where it is safe to install a debug build with app ID `com.safra.app`.

```powershell
Invoke-RestMethod http://127.0.0.1:8067/api/v1/health
$adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
& $adb devices
$device = '<serial>'
& $adb -s $device reverse tcp:8067 tcp:8067
Set-Location -LiteralPath 'C:\Ayyoub\Safra\mobile'
flutter run -d $device --debug --dart-define=SAFRA_API_URL=http://127.0.0.1:8067/api/v1
```

### Exercise the offline flow

1. Sign in as Amel while Wi-Fi or mobile data is on. Open Explore and scroll until Djanet and Tikjda load. Scroll to Oran and Bejaia to see their placeholders. Leave trip details unopened. Confirm the server log contains the cover GETs and the expected Bejaia HTTP 503.
2. In a separate terminal, record the image request count. Enable airplane mode and switch off Wi-Fi and mobile data if Android keeps either enabled. **Leave USB and the ADB reverse mapping in place** so the local image route remains reachable over USB if a request slips through. Wait for Safra’s offline banner. Explore should retain both covers, and the image request count should stay the same.

   ```powershell
   $log = 'C:\Ayyoub\Safra\backend\secrets\issue-67-android\device-api.log'
   @(Select-String -LiteralPath $log -Pattern '^safra67-cover GET ').Count
   ```

3. Force-stop Safra from Android Settings or from the terminal with `& $adb -s $device shell am force-stop com.safra.app`. Open Safra from the launcher while still offline. Confirm the two covers, placeholders, offline banner, and unchanged image request count. Complete the restart within the local access-token lifetime.
4. Open Djanet Details while offline. If it has never been loaded, Safra shows its existing offline empty state. To verify the detail image, reconnect and open Djanet Details once to save its full metadata. Go offline and reopen Details. The saved detail can now use the same cover bytes as Explore, with no additional cover GET.
5. Return to Explore and use another terminal with the API environment block to make Bejaia available and replace Djanet's cover. Restore mobile connectivity and wait for Safra to reconnect. Pull down to refresh metadata if needed. When they are visible, Bejaia should load and Djanet should request and display the replacement URL.

   ```powershell
   & $conda run -n cms --no-capture-output python $fixture enable-bejaia
   & $conda run -n cms --no-capture-output python $fixture replace
   ```

6. To repeat the fixture scenario, run `python $fixture reset-covers` through the same Conda command. Use a fresh test-device install or clear the app data on the disposable device if you need an empty client cache. Finish by removing the reverse mapping with `& $adb -s $device reverse --remove tcp:8067` and stopping the two services from their terminals.

## Remaining limitations and rollout

- No physical Android device was connected. The disposable environment and USB steps are ready for device verification.
- Disk persistence applies on native Flutter platforms. Web keeps the browser image loader while online, with a placeholder when Safra is offline. A browser reload has no app-managed cover store.
- Offline details require an existing full trip snapshot, and an unseen, expired, evicted or OS-cleared cover falls back to the existing placeholder.
- A normal new APK is sufficient for Android rollout. The fix requires no backend deployment, PostgreSQL migration, API contract change, or provider configuration. Existing URL snapshots can acquire cover bytes after the traveler next loads those cards online.
