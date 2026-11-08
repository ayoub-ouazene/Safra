# Safra Asset Manifest

## Branding

Place final approved brand exports in `mobile/assets/branding/`:

- Primary Latin logo SVG
- Arabic logo SVG (if approved)
- Bilingual logo SVG (if approved)
- App icon source/export

Do not use a screenshot crop from the design PDF as a production logo. The current PDF shows logo concepts but clean vector exports must come from the final Figma brand page.

## Images

- `mobile/assets/images/trips/`: licensed production imagery or explicit development placeholders.
- Never embed scraped copyrighted photography for production without usage rights.
- Keep image filenames descriptive and use alt text in data models where applicable.

## Data catalogs

- `mobile/assets/data/trip_categories.json`: approved stable category codes and localization keys.
- `mobile/assets/data/wilayas.json`: confirmed historical 58-wilaya catalog with two-character codes; keep synchronized with `backend/reference_data/wilayas.json`.
- `mobile/assets/data/catalog_version.json`: catalogue version/hash.

## Fonts

The design uses Inter. Use an approved licensed font distribution or package/provider approach; do not copy fonts from random websites. Arabic font choice must be reviewed separately before Arabic UI release.
