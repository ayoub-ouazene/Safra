# Prompt 13 — Traveler Profile, Preferences and Read-Only Offline Cache

Implement traveler profile and settings using the Figma design. Language, theme, onboarding and last-used search defaults are device-local preferences using SharedPreferences. Do not create a cloud preferences endpoint/table. The account type remains server-side; local copy is not authorization.

Implement the SQLite/Drift cache in `mobile/LOCAL_CACHE_SCHEMA.md` for public trip snapshots, current user's own reservation snapshots, and authorized announcements. Use repositories as the single source of truth. Load local data, show cached/stale state, refresh online, then replace cache on success. Do not cache private form attachments by default. Clear account-scoped data on logout/account switch.

No offline booking/cancel/agency action. If reservation data contains personal information, document the encryption/retention decision before production. Add DB migration tests and offline widget tests.
