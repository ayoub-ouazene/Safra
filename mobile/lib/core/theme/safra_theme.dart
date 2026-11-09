import 'package:flutter/material.dart';

import 'safra_colors.dart';
import 'safra_shapes.dart';
import 'safra_spacing.dart';
import 'safra_typography.dart';

abstract final class SafraTheme {
  static ThemeData get light {
    final scheme = ColorScheme.light(
      primary: SafraColors.primary,
      onPrimary: SafraColors.surface,
      secondary: SafraColors.mint,
      onSecondary: SafraColors.ink,
      tertiary: SafraColors.goldenYellow,
      onTertiary: SafraColors.ink,
      surface: SafraColors.surface,
      onSurface: SafraColors.ink,
      error: SafraColors.error,
      onError: SafraColors.surface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: SafraColors.background,
      textTheme: SafraTypography.textTheme,
      appBarTheme: const AppBarTheme(
        backgroundColor: SafraColors.background,
        foregroundColor: SafraColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: SafraTypography.fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: SafraColors.ink,
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: SafraColors.line,
        thickness: 1,
        space: SafraSpacing.xl,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: SafraColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: SafraTypography.textTheme.bodyMedium?.copyWith(
          color: SafraColors.muted,
        ),
        labelStyle: SafraTypography.textTheme.bodyMedium,
        border: OutlineInputBorder(
          borderRadius: SafraShapes.button,
          borderSide: const BorderSide(color: SafraColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: SafraShapes.button,
          borderSide: const BorderSide(color: SafraColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: SafraShapes.button,
          borderSide: const BorderSide(color: SafraColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: SafraShapes.button,
          borderSide: const BorderSide(color: SafraColors.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: SafraShapes.button,
          borderSide: const BorderSide(color: SafraColors.error, width: 1.5),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(0, SafraSpacing.controlHeight),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          foregroundColor: const WidgetStatePropertyAll(SafraColors.surface),
          backgroundColor: const WidgetStatePropertyAll(SafraColors.primary),
          textStyle: WidgetStatePropertyAll(
            SafraTypography.textTheme.labelLarge,
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: SafraShapes.button),
          ),
          elevation: const WidgetStatePropertyAll(0),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(0, SafraSpacing.controlHeight),
          ),
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          foregroundColor: const WidgetStatePropertyAll(SafraColors.primary),
          side: const WidgetStatePropertyAll(
            BorderSide(color: SafraColors.line),
          ),
          textStyle: WidgetStatePropertyAll(
            SafraTypography.textTheme.labelLarge,
          ),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: SafraShapes.button),
          ),
          elevation: const WidgetStatePropertyAll(0),
        ),
      ),
      cardTheme: CardThemeData(
        color: SafraColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: SafraShapes.card,
          side: const BorderSide(color: SafraColors.line, width: 1),
        ),
      ),
    );
  }
}
