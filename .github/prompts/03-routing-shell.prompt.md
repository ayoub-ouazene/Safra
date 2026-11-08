# Prompt 03 — Routing, Authentication Guards and Traveler Shell

Read `mobile/FLUTTER_GUIDE.md` and `mobile/TRAVELER_MVP_SCREEN_MAP.md`. Implement centralized routing with the already selected router package and the provider architecture in the repo.

Create route definitions for welcome, role selection, login, traveler registration, password recovery, Explore, Search, Trip details, booking form, companions, reservations, reservation detail, withdrawal confirmation, waitlist, announcements, notifications and profile.

Create the authenticated traveler root shell with the bottom navigation shown in the Figma design: Explore, Bookings, Alerts, Profile. Keep agency routes separate and do not give a traveler access to agency-only screens. Route guards are UX only; backend authorization remains authoritative.

Use temporary placeholder screens only where later prompts will implement the real screen. Add route tests and do not create payment/post-MVP routes.
