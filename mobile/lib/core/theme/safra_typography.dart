import 'package:flutter/material.dart';

import 'safra_colors.dart';

/// Uses the Inter font family. Add the properly licensed Inter font assets to
/// pubspec.yaml before release; do not source font files from untrusted sites.
abstract final class SafraTypography {
  static const String fontFamily = 'Inter';

  static const TextTheme textTheme = TextTheme(
    displayLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 24,
      height: 1.25,
      fontWeight: FontWeight.w600,
      color: SafraColors.ink,
    ),
    displayMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 18,
      height: 1.3,
      fontWeight: FontWeight.w600,
      color: SafraColors.ink,
    ),
    displaySmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      height: 1.35,
      fontWeight: FontWeight.w600,
      color: SafraColors.ink,
    ),
    headlineLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 24,
      height: 1.25,
      fontWeight: FontWeight.w600,
      color: SafraColors.ink,
    ),
    headlineMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 18,
      height: 1.3,
      fontWeight: FontWeight.w600,
      color: SafraColors.ink,
    ),
    headlineSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      height: 1.35,
      fontWeight: FontWeight.w600,
      color: SafraColors.ink,
    ),
    titleLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      height: 1.35,
      fontWeight: FontWeight.w600,
      color: SafraColors.ink,
    ),
    titleMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      height: 1.35,
      fontWeight: FontWeight.w600,
      color: SafraColors.ink,
    ),
    titleSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 13,
      height: 1.45,
      fontWeight: FontWeight.w400,
      color: SafraColors.muted,
    ),
    bodyLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      height: 1.5,
      fontWeight: FontWeight.w400,
      color: SafraColors.ink,
    ),
    bodyMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14,
      height: 1.5,
      fontWeight: FontWeight.w400,
      color: SafraColors.ink,
    ),
    bodySmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 13,
      height: 1.45,
      fontWeight: FontWeight.w400,
      color: SafraColors.muted,
    ),
    labelLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 15,
      height: 1.2,
      fontWeight: FontWeight.w600,
      color: SafraColors.ink,
    ),
    labelMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14,
      height: 1.2,
      fontWeight: FontWeight.w500,
      color: SafraColors.ink,
    ),
    labelSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 12,
      height: 1.25,
      fontWeight: FontWeight.w400,
      color: SafraColors.muted,
    ),
  );
}
