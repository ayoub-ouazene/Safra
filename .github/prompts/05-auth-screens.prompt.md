# Prompt 05 — Welcome, Traveler Signup, Login and Recovery UI

Implement the traveler-facing authentication screens from the approved Figma design: welcome/landing, role selection, login, traveler signup and password recovery. Refer to `docs/design_auth.png` and `mobile/TRAVELER_MVP_SCREEN_MAP.md`.

Use Safra design tokens and reusable controls. Include field validation, password show/hide, loading, success/error states and navigation between screens. Signup fields: full name, email and/or phone as approved, password, and required terms/charter consent if the design indicates it. Do not include ID scanning, document upload, Google OAuth, or agency-license scanning.

Use the fake auth repository for now. Make the API integration replaceable without changing the UI. Write widget tests for validation and navigation. Do not invent verification/OTP UI until delivery flow is confirmed.
