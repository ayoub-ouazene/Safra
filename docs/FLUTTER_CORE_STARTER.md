# Flutter Core Starter Files

Starter Dart theme files are included under `mobile/lib/core/theme/`:

- `safra_colors.dart`
- `safra_typography.dart`
- `safra_spacing.dart`
- `safra_shapes.dart`
- `safra_theme.dart`

They implement the design tokens in `mobile/DESIGN_SYSTEM.md`. They are reference starter code, not a complete Flutter project. Add them to your actual `mobile/lib/` tree, register Inter font assets after acquiring a licensed font distribution, and run `dart format` and `flutter analyze` against your installed Flutter SDK. Adjust only for SDK/API compatibility without changing the agreed visual tokens.

## Example usage

```dart
MaterialApp.router(
  theme: SafraTheme.light,
  routerConfig: appRouter,
);
```

Do not create a second competing theme system or hardcode colors in screen widgets.
