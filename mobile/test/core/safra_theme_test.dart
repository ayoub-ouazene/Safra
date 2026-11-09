import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/safra_colors.dart';
import 'package:mobile/core/theme/safra_shapes.dart';
import 'package:mobile/core/theme/safra_spacing.dart';
import 'package:mobile/core/theme/safra_theme.dart';
import 'package:mobile/core/theme/safra_typography.dart';

void main() {
  test('Safra color tokens match the approved palette', () {
    expect(SafraColors.ink, const Color(0xFF24342F));
    expect(SafraColors.muted, const Color(0xFF66817A));
    expect(SafraColors.background, const Color(0xFFF4F8F5));
    expect(SafraColors.surface, Colors.white);
    expect(SafraColors.primary, const Color(0xFF16806C));
    expect(SafraColors.mint, const Color(0xFF7ECFBC));
    expect(SafraColors.sage, const Color(0xFFDCEFE6));
    expect(SafraColors.goldenYellow, const Color(0xFFE9B949));
    expect(SafraColors.paleYellow, const Color(0xFFFFF4CD));
    expect(SafraColors.line, const Color(0xFFD7E7E0));
  });

  test('Safra spacing and shape tokens match the design system', () {
    expect(SafraSpacing.screenHorizontal, 20);
    expect(SafraSpacing.section, 24);
    expect(SafraSpacing.controlHeight, 50);
    expect(SafraShapes.smallRadius, 8);
    expect(SafraShapes.buttonRadius, 10);
    expect(SafraShapes.cardRadius, 12);
  });

  test('Safra theme applies the required component tokens', () {
    final theme = SafraTheme.light;

    expect(theme.scaffoldBackgroundColor, SafraColors.background);
    expect(
      theme.textTheme.headlineLarge?.fontFamily,
      SafraTypography.fontFamily,
    );
    expect(theme.textTheme.headlineLarge?.fontSize, 24);
    expect(theme.textTheme.headlineLarge?.fontWeight, FontWeight.w600);
    expect(theme.inputDecorationTheme.fillColor, SafraColors.surface);
    expect(theme.cardTheme.elevation, 0);
    expect(
      theme.bottomNavigationBarTheme.selectedItemColor,
      SafraColors.primary,
    );
    expect(theme.chipTheme.selectedColor, SafraColors.sage);
  });
}
