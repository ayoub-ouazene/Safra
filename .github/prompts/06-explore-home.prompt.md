# Prompt 06 — Traveler Explore/Home Screen

Implement the Explore screen to match the approved Figma design. Inspect `docs/design_traveler.png` and the Safra Design PDF. Preserve the shown layout, content hierarchy and navigation; do not redesign.

Include: selected departure wilaya, trip search entry, category shortcuts, featured/upcoming trip section and trip cards. Cards display cover image, trip title, departure/destination, dates/duration, agency verification status, DZD price and available seats when API provides it. Use realistic but clearly fake development data. Use the static category catalog and do not fetch a wilaya table from Neon.

Implement loading, empty, error and offline-cached states. Use repository state, not direct widget API calls. Add widget tests for navigation and trip card display.
