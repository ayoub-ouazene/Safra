# Safra Design PDF — MVP Implementation Audit

Source: the user-supplied `Safra Design.pdf` (one very large design canvas, not a multi-page PDF). The extracted contact sheets are included as `docs/design_foundation.png`, `design_auth.png`, `design_traveler.png`, `design_agency.png`, `design_postmvp_01_payments_qr_itinerary.png`, and `design_postmvp_02_memories_business_modules.png` for reference; always compare against the original Figma file for exact values and interactions.

## Design board groups

1. `SAFRA · VISUAL DESIGN SYSTEM`: exact palette, typography scale, spacing and component rules. See `mobile/DESIGN_SYSTEM.md`.
2. `LOGIN`: animation/welcome, role selection, sign in, traveler signup, password recovery, agency signup.
3. `USER`: Explore/home, participants/companions, search results, filters, trip details, trip registration, request sent, My Reservations, reservation details, waiting list, trip announcements, notifications, traveler profile.
4. `AGENCY`: dashboard, trip list, new trip steps, manage trip, form builder, form preview, requests, request details, participants roster, waiting-list queue, broadcast announcement, agency settings.
5. `Offline`: the design board includes offline/empty/informational states. MVP offline behavior must follow `docs/OFFLINE_SYNC.md` (cached read-only); do not infer that every online action should work offline.
6. `POST MVP PAGES`: payments, QR tickets/check-in, trip memories, premium subscription, itinerary generator, pricing calculator, analytics, promotions, marketplace, agency verification.

## Specific product interpretation

- The user side and agency side share the same mobile app but have role-specific navigation and permissions.
- Traveler bottom navigation in the design: Explore, Bookings, Alerts, Profile.
- Agency bottom navigation in the design: Home, Trips, Alerts, Profile.
- Registration form is dynamic and trip-specific; do not hardcode the sample Timimoun questions.
- Trip cards include departure, trip title, duration, organizer, DZD price and availability information.
- Announcements are broadcast-only; no chat composer.
- Form attachment upload is part of trip registration when required by agency; this does not mean MVP identity scanning/OCR.
- A traveler can add companions only if the trip permits it.
- The design board includes a waiting-list 6-hour time window. Product owner has not confirmed this as MVP behavior, so it remains out until approved.
- The board includes payment and other post-MVP screens; they must not be built as functional MVP features.

## Traveler implementation order

1. Auth/welcome/role selection.
2. Explore/home.
3. Search and filters.
4. Trip detail.
5. Dynamic form and companions.
6. Submit reservation request.
7. My reservations/detail/withdrawal.
8. Waiting list.
9. Announcements and notifications.
10. Profile and local preferences.
11. Offline cache states.

## Design-to-code rule

Use screenshots/crops for visual inspection, but recreate screens with native Flutter widgets and reusable components. Do not insert whole-screen images as the app UI. Do not change approved color/type tokens. Keep long strings, keyboard states, file picker states, and loading/error states usable on real devices.
