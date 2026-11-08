# Flutter pubspec and asset setup

## Add dependencies

From the `mobile/` directory, add current compatible packages rather than copying stale version pins:

```bash
flutter pub add flutter_riverpod go_router dio drift sqlite3_flutter_libs shared_preferences flutter_secure_storage firebase_messaging intl
flutter pub add --dev drift_dev build_runner json_serializable freezed flutter_lints
```

Review dependency overlap and current package compatibility before accepting every suggested dependency. `freezed`/`json_serializable` are optional; use them only if they improve the model workflow.

## Asset registration snippet

Merge this into the existing `pubspec.yaml` `flutter:` section; do not create duplicate `flutter:` blocks.

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/branding/
    - assets/images/trips/
    - assets/icons/
    - assets/data/
```

If Inter is bundled locally, declare only the font files the team has legally obtained and reviewed. No font binaries are included in this kit.

## Asset locations

- `assets/branding/`: final SVG/PNG exports from the approved Safra brand page. Keep original vector source in Figma.
- `assets/images/trips/`: licensed sample/production trip cover images.
- `assets/icons/`: custom app icons only; prefer a consistent icon package for standard icons.
- `assets/fonts/`: licensed font assets if locally bundled.
- `assets/data/`: versioned wilaya and trip-category JSON catalogs after the catalog decision is finalized.

Do not commit private API keys, payment credentials, FCM service-account JSON, user documents or production media with personal data.
