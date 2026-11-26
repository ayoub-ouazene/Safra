# Safra Local SQLite / Drift Cache Schema

This schema is separate from the 18-table Neon schema. It is a device cache optimized for read-only offline access, not a second authoritative business database.

## Tables

### `cached_trips`

| Column | Type | Notes |
|---|---|---|
| `trip_id` | TEXT PK | Server UUID string |
| `snapshot_json` | TEXT NOT NULL | Sanitized public trip response |
| `server_updated_at` | TEXT | Server timestamp |
| `cached_at` | TEXT NOT NULL | Device timestamp |
| `expires_at` | TEXT | Optional freshness window |
| `is_stale` | INTEGER NOT NULL | 0/1 |

### `cached_reservations`

| Column | Type | Notes |
|---|---|---|
| `reservation_id` | TEXT PK | Server UUID string |
| `account_user_id` | TEXT NOT NULL | Prevents cross-account leakage |
| `trip_id` | TEXT NOT NULL | Related trip |
| `snapshot_json` | TEXT NOT NULL | Current user's sanitized reservation response |
| `server_updated_at` | TEXT | Server timestamp |
| `cached_at` | TEXT NOT NULL | Device timestamp |
| `is_stale` | INTEGER NOT NULL | 0/1 |

Index: `(account_user_id, cached_at)`.

### `cached_announcements`

| Column | Type | Notes |
|---|---|---|
| `announcement_id` | TEXT PK | Server UUID string |
| `account_user_id` | TEXT NOT NULL | Cache ownership |
| `trip_id` | TEXT NOT NULL | Related trip |
| `snapshot_json` | TEXT NOT NULL | Authorized announcement summary |
| `published_at` | TEXT NOT NULL | Server time |
| `cached_at` | TEXT NOT NULL | Device time |

Index: `(account_user_id, trip_id, published_at)`.

### `cache_sync_state`

| Column | Type | Notes |
|---|---|---|
| `scope_key` | TEXT PK | Example `trips`, `reservations:<user>`, `announcements:<user>` |
| `cursor` | TEXT | Server pagination/sync cursor |
| `last_successful_sync_at` | TEXT | Timestamp |
| `last_error_code` | TEXT | Latest sync error, if any |

## Local settings that are not SQLite entities

Use SharedPreferences for small settings:

- selected locale (`en`, `fr`, `ar`)
- theme mode if user-selectable
- onboarding completed
- last-selected departure wilaya/search filters
- non-sensitive UI toggles

Use secure storage (Keychain/Keystore) for refresh token. Do not put tokens in SharedPreferences or normal SQLite tables.

## Catalog assets

- `assets/data/wilayas.json`: the confirmed historical 58-entry catalog.
- `assets/data/trip_categories.json`: static approved category codes and localized display keys.
- `assets/data/catalog_version.json`: version/hash for client/backend compatibility.

Do not store wilayas in Neon just to populate a dropdown. FastAPI must validate against the matching versioned 58-entry catalog in `backend/reference_data/wilayas.json`; all codes are two-character strings.

## Offline rules

- Cache only public trip fields, own reservations, and announcements returned by an authorized API call.
- Do not cache registration attachment binaries or other participants' private data.
- No local create/update queue for reservation actions in MVP.
- Refresh cached data when online; local snapshot is fallback only.
- Show last updated time and stale/offline indicator.
- Clear account-scoped reservations and announcements on logout/account switch.
- If personal booking data is stored offline, decide on encrypted SQLite/SQLCipher and short retention before production.
