# Safra Traveler MVP — Copilot Prompt Sequence

Use these prompts one at a time in GitHub Copilot Agent mode from the Safra repository root. Do not paste all 15 into one chat and ask Copilot to implement everything. Start with prompt 00, review its plan, then execute prompts in order. If a task touches backend code, ensure Team Member 1 reviews it.

## Before prompting

1. Place this development kit into the repository and merge files carefully.
2. Add the actual Figma exports/screenshots in `docs/design/` if Copilot needs visual inspection; current reference crops are in this kit's `docs/` folder.
3. Use the confirmed historical 58-wilaya catalog and ensure the matching versioned Flutter/FastAPI JSON catalogs contain exactly 58 two-character-coded entries; finalize category JSON before enabling filter/agency trip publication in production.
4. Create local `.env` from `.env.example`; never put real secrets in prompts.
5. Confirm package versions with `flutter pub add` / current pub.dev docs.

## Execution order

| Prompt | Deliverable |
|---|---|
| 00 | Audit repository and produce scoped implementation plan |
| 01 | Flutter project foundation and feature-first directories |
| 02 | Exact Safra design tokens and reusable core UI components |
| 03 | App routing, auth guards and traveler navigation shell |
| 04 | Typed models, DTOs, repository interfaces and fake data |
| 05 | Welcome, role selection, traveler signup/login/password recovery UI |
| 06 | Explore/home screen and trip cards |
| 07 | Search results and filtering |
| 08 | Trip details and agency summary |
| 09 | Dynamic registration-form renderer |
| 10 | Companions and reservation submission with fake repository |
| 11 | My Reservations, reservation detail and withdrawal flow |
| 12 | Waiting list, announcements and notifications |
| 13 | Traveler profile, local preferences and read-only offline cache |
| 14 | Connect traveler UI to FastAPI endpoints incrementally |
| 15 | QA, accessibility, localization readiness and regression |

## General instructions for every prompt

- Read `SAFRA_MASTER_CONTEXT.md`, `mobile/FLUTTER_GUIDE.md`, `mobile/DESIGN_SYSTEM.md`, and this feature's API contract before coding.
- Respect the MVP exclusions.
- Use existing approved Figma screens as the source of truth; do not redesign them.
- Build with loading/empty/error/success/offline states.
- Add tests with the feature.
- State the files changed and commands/tests actually run.
- Stop after the requested task; do not continue to later prompts without review.

The detailed prompt files are under `.github/prompts/`.
