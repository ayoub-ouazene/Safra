# Safra MVP Offline-First Policy

## 1. MVP promise

Offline mode is **read-only**. A traveler can inspect previously cached trip details, their own reservations, and announcements that were accessible to them at the time of sync. Offline mode does not permit new booking, withdrawal/cancellation, agency approval, waiting-list changes, or announcement publishing.

This is deliberate: reservation capacity and status are shared business state. Letting a disconnected device write those changes would create conflicts and possible overbooking.

## 2. Read strategy

For each cacheable feature:

1. With a network interface available, use a complete live response retained in memory for at most 30 seconds, or fetch the current API representation. Reduced disk summaries must not replace editable online data.
2. Without a network interface, read the saved snapshot immediately. An uncached screen shows the offline empty state, not fabricated data.
   If an interface exists but the backend is known to be unavailable, show saved data immediately and retry in the background, at most once per scope every 30 seconds. An uncached screen can still make a real request; a failed health probe is advisory.
3. Replace the local snapshot atomically after a successful, validated response. If SQLite fails, the live response remains usable.
4. On a failed refresh, retain the last valid snapshot and show the connection/stale state. Authentication, authorization, and removed-resource errors (401/403/404/410) do not fall back to that resource's cache.
5. Show last-sync timestamps on the main cached trip, reservation, announcement and notification views only when the saved snapshot passes the same DTO validation used to read it. An invalid or incompatible snapshot has no visible sync label. SQLite stores cover URL metadata. On native Flutter platforms, a separate app-private cache stores public trip cover bytes for Explore, search and trip detail surfaces. [Trip cover cache policy and verification](issue-67-offline-trip-images-report.md)

Flutter's official offline-first guidance describes repositories as the single source of truth combining local and remote sources; follow that pattern.

## 3. Data eligible for local cache

- Published trip summaries/details needed by recently viewed or saved/current trips.
- Current user's own reservation overview and details.
- Announcements for trips where the user was authorized to read them.
- Reference catalogs such as wilayas/categories are bundled assets, not dynamic sync records.

Do not cache:
- Other travelers' identities or rosters.
- Private uploaded ID/medical/parental documents or other form attachments by default.
- Agency-only reservation review data on traveler devices.
- FCM secrets or backend credentials.

## 4. Local schema proposal

The original proposal below is retained for reference. The implemented Drift version-two snapshot schema and collection list are documented in [`mobile/LOCAL_CACHE_SCHEMA.md`](../mobile/LOCAL_CACHE_SCHEMA.md).

The local Drift schema is separate from Neon and may use fewer normalized tables because it stores API snapshots for offline display.

### `cached_trips`

- `trip_id TEXT PRIMARY KEY`
- `snapshot_json TEXT NOT NULL`
- `server_updated_at TEXT`
- `cached_at TEXT NOT NULL`
- `expires_at TEXT`
- `is_stale INTEGER NOT NULL DEFAULT 0`

### `cached_reservations`

- `reservation_id TEXT PRIMARY KEY`
- `account_user_id TEXT NOT NULL`
- `trip_id TEXT NOT NULL`
- `snapshot_json TEXT NOT NULL`
- `server_updated_at TEXT`
- `cached_at TEXT NOT NULL`
- `is_stale INTEGER NOT NULL DEFAULT 0`

Index by `(account_user_id, cached_at)`. Every query must filter by current account.

### `cached_announcements`

- `announcement_id TEXT PRIMARY KEY`
- `account_user_id TEXT NOT NULL`
- `trip_id TEXT NOT NULL`
- `snapshot_json TEXT NOT NULL`
- `published_at TEXT NOT NULL`
- `cached_at TEXT NOT NULL`

Index by `(account_user_id, trip_id, published_at)`.

### `cache_sync_state`

- `scope_key TEXT PRIMARY KEY`
- `cursor TEXT`
- `last_successful_sync_at TEXT`
- `last_error_code TEXT`
 
Use `scope_key` values such as `trips`, `reservations:<user_id>`, and `announcements:<user_id>`.

## 5. Security and lifecycle

- If cached reservation snapshots contain personal information, evaluate encrypted SQLite/SQLCipher and a key protected by iOS Keychain/Android Keystore. Do not store private form documents in the cache.
- Clear account-scoped cache on logout/account switch, especially reservations and announcements.
- Provide a reasonable retention policy; stale trips may be pruned after expiry, while current upcoming reservations remain available for the required offline window.
- Do not store access tokens in SharedPreferences. Keep refresh credentials in secure storage.
- Local device role information is for rendering only; server authorizes every online action.

## 6. Sync behavior

- Trip detail: pull-to-refresh or screen-open refresh; cache successful API result.
- Reservations: refresh when online; no optimistic local state changes.
- Announcements: refresh on screen open and after relevant push notification.
- FCM payload is a hint to refresh, not the authoritative record. Fetch the full authorized record from API.
- PostgreSQL notification rows are authoritative. A failed asynchronous FCM delivery never removes or rolls back the in-app notification.
- Use server `updated_at` or explicit cursors to avoid unnecessary downloads.

Implemented refresh triggers are screen reads (with the short memory freshness window), explicit pull-to-refresh, relevant push events, and reconnect. App resume checks reachability and push registration without refreshing every cached screen when the connection is already healthy. Manual and push refreshes bypass the memory window while retaining the disk fallback. Successful mutations await invalidation of affected disk collections before returning, so an obsolete snapshot cannot reappear after restarting offline. A screen not yet refreshed after that invalidation may have no offline copy.

Collection-specific cache revisions update related providers after explicit invalidation or a successful background sync. Ordinary foreground snapshot writes update sync labels without restarting unrelated screens. A push hint invalidates the notification collection and the collections related to its trip, reservation or announcement for the signed-in role; opening a pushed notification marks it read and invalidates its related data without a second notification invalidation. Pull-to-refresh invalidates the affected collection, forces its watched provider to recompute once, then awaits the fresh result. Previously loaded content remains visible during routine reloads.

The published-trip editor requires a live revision and rejects offline saves. A successful save invalidates agency trips, reservation lists and details, the agency waiting list, and public trip listings and details. A traveler receives a refresh hint when a `trip_updated` push arrives or opens the in-app notification while connected. The hint refreshes the relevant trip and, for the booker, reservation collections. Existing offline snapshots can remain visible with the normal saved-data indicators until a live refresh. QR passes use the existing reservation provider revisions and live pass endpoint. Check-in reads the live trip before applying mutations, and its IDs and history are unaffected. Trip image files are cached separately and remain available across restarts.

Connection status is observed at startup, on interface changes, on resume, through actual API failures/successes, and with a 30-second health check while the service runs. Failed probes retry after 15/30/60 seconds. A failed health probe does not prohibit a real API retry while an interface exists. Reconnection synchronizes up to 64 recently observed scopes, without replaying writes. Logout/account switch clears private memory and disk data; outstanding old-session responses cannot repopulate it.

Offline session access retains the existing security rule: a previously verified active identity must match an unexpired stored access token. First sign-in and expired-session revalidation require connectivity.

## 7. Error and UI states

Each cacheable screen should distinguish:
- Online and fresh.
- Cached and recently synced.
- Cached but stale.
- No cached content and offline.
- Refresh failed but cache is available.

Never present an offline cached reservation as a new confirmation or successful cancellation.
