---
applyTo: "mobile/**/*.dart"
---
# Flutter-specific instructions

- Follow `mobile/FLUTTER_GUIDE.md`, `mobile/DESIGN_SYSTEM.md`, and `mobile/LOCAL_CACHE_SCHEMA.md`.
- Use feature-first organization and keep presentation, domain/repository contracts, and data sources separate.
- Widgets must not call Dio or Drift directly.
- Use the agreed state-management and routing packages once initialized; do not introduce competing frameworks.
- Keep the exact palette and typography tokens from the design PDF.
- Use localization keys, not hardcoded screen text.
- Handle loading, error, empty, success and cached/offline states.
- No offline write queue for reservations/cancellation in MVP.
- Do not store tokens in SharedPreferences; use secure storage.
- Do not connect directly to Neon.
- Add widget/unit tests for relevant behavior.
