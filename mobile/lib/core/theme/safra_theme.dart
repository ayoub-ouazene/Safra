import 'package:flutter/material.dart';

import 'safra_colors.dart';
import 'safra_shapes.dart';
import 'safra_typography.dart';

ThemeData buildSafraTheme() {
  final base = ThemeData(useMaterial3: true, fontFamily: 'Inter');
  return base.copyWith(
    scaffoldBackgroundColor: SafraColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: SafraColors.primary,
      brightness: Brightness.light,
      primary: SafraColors.primary,
      surface: SafraColors.surface,
      onSurface: SafraColors.ink,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: SafraColors.ink,
      displayColor: SafraColors.ink,
      fontFamily: 'Inter',
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: SafraColors.primary,
        foregroundColor: SafraColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: SafraShapes.buttonRadius,
        ),
        textStyle: SafraTypography.button,
        elevation: 0,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        foregroundColor: SafraColors.primary,
        side: const BorderSide(color: SafraColors.primary),
        shape: const RoundedRectangleBorder(
          borderRadius: SafraShapes.buttonRadius,
        ),
        textStyle: SafraTypography.button,
      ),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: SafraColors.surface,
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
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
    ),
  );
}
