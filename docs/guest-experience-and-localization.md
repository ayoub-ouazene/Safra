# Guest experience and localization · Android Build 6

| Change | Behavior |
| --- | --- |
| Arabic numerals (#132) | App dates, times, prices and counts use Latin digits. Arabic translations, RTL layout and support for Arabic-digit input remain available. Website formatters and Arabic preview copy also use Latin digits. Formatting changes operate on display values. |
| Agency discovery (#94) | Guest Explore describes trip publication, registration forms, reservation review and check-in, and opens agency registration. The website links its agency feature card to the Android download for in-app registration. |
| Agency deletion (#131) | The agency list can request deletion eligibility. The server locks the owned trip and rechecks eligibility on DELETE. Unused drafts and upcoming published trips qualify. Any reservation, announcement, notification, memory or check-in history blocks deletion. The operation sets the existing removal timestamp, preserving related records. Mobile confirms by trip name, handles offline attempts, refreshes the list and invalidates affected caches. Cancellation remains available for published trips. |
| Offline pictures | Uploaded pictures previously lived in memory. Decodable image bytes now use the existing SQLite cache, scoped by environment and account, with a guest scope for public logos. Asset IDs or URL hashes distinguish replacements. Removal clears the owner's picture cache and logout clears account snapshots. Images follow the existing 30-day cache retention and eviction policy. |
| Guest language | Guests can switch immediately between English, French and Arabic in Explore. The device supplies the initial default. The existing saved language survives the update. An explicit account choice on this device takes precedence while signed in, and signing out restores the guest choice. |

## Verification

- All 448 backend unit tests passed in Conda `cms`. Coverage includes cross-agency denial, traveler denial, eligible deletion, repeat deletion, reserved trips, cancellation and past trips.
- All 17 website tests passed and the Next.js production build succeeded.
- The expanded Flutter run passed 165 cases and exposed 11 failures in authentication and offline-cover fixtures. After updating those fixtures for the current registration flow, repeating animations and public listing scope, all 23 cases in the final five-suite run passed. Mobile coverage includes Arabic Material dates and times, RTL, guest registration navigation, account language restoration, delete confirmation, offline refusal, and photo reads after closing and reopening SQLite under two accounts. Dart library analysis reported informational diagnostics only.

## Migration and release

Deploy the compatible backend before enabling mobile deletion. Older clients can continue using the existing endpoints. The patched client hides deletion when the server or an older cached response omits eligibility. No database migration or user-data conversion is required.

Compared with the `android-build-6` tag, the Android project, permissions, bundled assets, dependency manifest and lock, and Shorebird configuration and build tooling match. The mobile changes use Dart, existing packages and existing icons. No change requiring a new APK was identified. Device OTA delivery and live PostgreSQL lock contention were not exercised. No APK or Shorebird patch was generated, and nothing was committed, pushed or deployed.
