import 'package:flutter/material.dart';

import 'safra_colors.dart';
import 'safra_shapes.dart';
import 'safra_typography.dart';

ThemeData buildSafraTheme() {
  const scheme = ColorScheme.light(
    primary: SafraColors.primary,
    onPrimary: SafraColors.surface,
    primaryContainer: SafraColors.sage,
    onPrimaryContainer: SafraColors.successText,
    secondary: SafraColors.goldenYellow,
    secondaryContainer: SafraColors.softGold,
    onSecondaryContainer: SafraColors.noticeText,
    tertiary: SafraColors.noticeText,
    onTertiary: SafraColors.surface,
    tertiaryContainer: SafraColors.softGold,
    onTertiaryContainer: SafraColors.noticeText,
    errorContainer: SafraColors.errorSurface,
    onErrorContainer: SafraColors.error,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: SafraColors.surface,
    surfaceContainerLow: SafraColors.surface,
    surfaceContainer: SafraColors.surface,
    surfaceContainerHigh: SafraColors.neutralSurface,
    surfaceContainerHighest: SafraColors.neutralSurface,
    onSurfaceVariant: SafraColors.muted,
    outline: SafraColors.neutralText,
    outlineVariant: SafraColors.line,
    inverseSurface: SafraColors.ink,
    onInverseSurface: SafraColors.surface,
    inversePrimary: SafraColors.sage,
    onSecondary: SafraColors.ink,
    error: SafraColors.error,
    onError: SafraColors.surface,
    surface: SafraColors.surface,
    onSurface: SafraColors.ink,
  );
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: scheme,
  );
  return base.copyWith(
    scaffoldBackgroundColor: SafraColors.background,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: SafraColors.primary,
      selectionColor: SafraColors.sage,
      selectionHandleColor: SafraColors.primary,
    ),
    datePickerTheme: const DatePickerThemeData(
      backgroundColor: SafraColors.surface,
      surfaceTintColor: Colors.transparent,
      dividerColor: SafraColors.line,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: SafraColors.background,
      foregroundColor: SafraColors.ink,
      surfaceTintColor: Colors.transparent,
      iconTheme: IconThemeData(color: SafraColors.muted),
    ),
    cardTheme: const CardThemeData(
      color: SafraColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: SafraShapes.cardRadius,
        side: SafraShapes.border,
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: SafraColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: SafraColors.surface,
      surfaceTintColor: Colors.transparent,
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: SafraColors.surface,
      selectedColor: SafraColors.sage,
      secondarySelectedColor: SafraColors.sage,
      disabledColor: SafraColors.neutralSurface,
      checkmarkColor: SafraColors.successText,
      side: SafraShapes.border,
      surfaceTintColor: Colors.transparent,
    ),
    navigationBarTheme: NavigationBarThemeData(
      indicatorColor: SafraColors.sage,
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? SafraColors.primary
              : SafraColors.muted,
        ),
      ),
    ),
    textTheme: base.textTheme.apply(
      bodyColor: SafraColors.ink,
      displayColor: SafraColors.ink,
      fontFamily: 'Inter',
    ),
    dividerTheme: const DividerThemeData(
      color: SafraColors.line,
      space: 1,
      thickness: 1,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size(64, 52),
        backgroundColor: SafraColors.primary,
        foregroundColor: SafraColors.surface,
        disabledForegroundColor: SafraColors.neutralText,
        disabledBackgroundColor: SafraColors.neutralSurface,
        shape: const RoundedRectangleBorder(
          borderRadius: SafraShapes.buttonRadius,
        ),
        textStyle: SafraTypography.button,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: safraOutlineButtonStyle(),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        backgroundColor: SafraColors.primary,
        foregroundColor: SafraColors.surface,
        disabledForegroundColor: SafraColors.neutralText,
        disabledBackgroundColor: SafraColors.neutralSurface,
        shape: const RoundedRectangleBorder(
          borderRadius: SafraShapes.buttonRadius,
        ),
        textStyle: SafraTypography.button,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: SafraColors.surface,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: SafraShapes.fieldRadius,
        borderSide: SafraShapes.border,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: SafraShapes.fieldRadius,
        borderSide: SafraShapes.border,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: SafraShapes.fieldRadius,
        borderSide: BorderSide(color: SafraColors.primary, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: SafraShapes.fieldRadius,
        borderSide: BorderSide(color: SafraColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: SafraShapes.fieldRadius,
        borderSide: BorderSide(color: SafraColors.error, width: 1.5),
      ),
      labelStyle: TextStyle(color: SafraColors.muted),
      hintStyle: TextStyle(color: SafraColors.muted),
    ),
  );
}

ButtonStyle safraOutlineButtonStyle({Color foreground = SafraColors.primary}) =>
    OutlinedButton.styleFrom(
      minimumSize: const Size(64, 48),
      foregroundColor: foreground,
      disabledForegroundColor: SafraColors.neutralText,
      shape: const RoundedRectangleBorder(
        borderRadius: SafraShapes.buttonRadius,
      ),
      textStyle: SafraTypography.button,
    ).copyWith(
      side: WidgetStateProperty.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.disabled)
              ? SafraColors.line
              : foreground,
        ),
      ),
    );
