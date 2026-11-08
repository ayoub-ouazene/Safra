# Prompt 15 — Traveler MVP Quality Gate

Perform a focused QA review of traveler MVP screens and flows against `mobile/TRAVELER_MVP_SCREEN_MAP.md`, `docs/REQUIREMENTS_TRACEABILITY.md`, and the Figma design reference.

Check: auth navigation; explore/search/filter; trip detail; dynamic form fields; companions; reservation submit; history/detail/withdrawal; waitlist; announcements; notifications; profile; cached/offline read-only states.

Verify loading/empty/error/success states, permissions, accessibility semantics, 48px touch targets, keyboard behavior, safe areas, Arabic RTL readiness and long French text layout. Check the exact design tokens. Remove any accidental payment, marketplace, premium purchase, QR ticket, reviews, itinerary, pricing calculator or agency verification-upload features from MVP.

Run `dart format`, `flutter analyze`, unit/widget/integration tests and builds where configured. Do not claim a command passed if it was not run. Provide a list of issues ranked by severity and fix only clear issues in this task.
