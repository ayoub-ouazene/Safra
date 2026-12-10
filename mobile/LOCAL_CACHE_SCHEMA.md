# Local cache implementation

The app uses Drift/SQLite schema version 2 in the application support directory (`safra_cache.sqlite`). It is separate from the backend database. Upgrading from version 1 adds `last_error_code` without dropping saved data.

`cache_scopes` identifies a response by API environment, account ID, role, collection and scope key, and records its successful save time and item count. `cached_snapshots` stores JSON rows under that scope. Replacements are transactional; deleting a scope cascades to its snapshots. A valid empty list is distinct from a cache miss.

| Data | Collection | Scope/privacy |
| --- | --- | --- |
| Trip search pages, trip details, published forms | `public_trips`, `public_trip_detail`, `public_form` | Public, separated by API environment and search parameters/trip ID |
| Identity and traveler profile | `identity`, `traveler_profile` | Current account only |
| Traveler bookings and details | `traveler_reservations`, `traveler_reservation_detail` | Current account only; participants and answers omitted from persisted details |
| Notifications and authorized trip announcements | `notifications`, `traveler_announcements` | Current account only; announcements cached only after the API grants access |
| Agency profile, trips, reservation summaries/details, waiting list | `agency_profile`, `agency_trips`, `agency_reservations`, `agency_reservation_detail`, `agency_waiting_list` | Agency account only; booker identifiers, participant details and answers omitted where applicable |
| Agency forms, announcements and cover metadata | `agency_form`, `agency_announcements`, `agency_cover` | Agency account only |

Participant rosters and private uploaded files remain online-only. Tokens and the last verified identity use secure storage, not SQLite. Reference catalogs and language resources are bundled assets.

Online responses are retained in memory for at most 30 seconds before another read refreshes them. Complete participant/answer data is never substituted with a reduced persisted summary during a successful online read. Memory is bounded to 256 responses. Disk scopes older than 30 days are not served; successful refreshes prune old scopes and limit storage to 256 scopes.

Successful writes invalidate affected persisted collections; manual refresh and push events force a new read without deleting the last valid fallback. API denial/removal invalidates the corresponding scope. Account changes clear private caches and invalidate in-flight requests, including logout and login to the same account. Public trip data remains reusable.

See [`docs/OFFLINE_SYNC.md`](../docs/OFFLINE_SYNC.md) for connection indicators, reconnection/resume behavior and session rules. Automated coverage lives in `test/core/storage/`, `test/core/network/`, `test/app/offline_banner_lifecycle_test.dart`, and `test/features/offline_ui_test.dart`.
