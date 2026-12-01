import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/theme/safra_colors.dart';
import 'package:mobile/core/theme/safra_theme.dart';
import 'package:mobile/core/widgets/safra_status_badge.dart';

void main() {
  test(
    'both portals use the same status semantics and readable text colors',
    () {
      for (final (value, tone) in [
        ('confirmed', SafraStatusTone.positive),
        ('published', SafraStatusTone.positive),
        ('verified', SafraStatusTone.positive),
        ('pending_review', SafraStatusTone.notice),
        ('cancellation_requested', SafraStatusTone.notice),
        ('waitlisted', SafraStatusTone.information),
        ('cancelled_by_traveler', SafraStatusTone.negative),
        ('rejected', SafraStatusTone.negative),
        ('draft', SafraStatusTone.neutral),
        ('unverified', SafraStatusTone.neutral),
        ('featured', SafraStatusTone.featured),
      ]) {
        expect(SafraStatusTone.fromStatus(value), tone);
      }
      for (final tone in SafraStatusTone.values) {
        final ratio =
            (tone.background.computeLuminance() + 0.05) /
            (tone.foreground.computeLuminance() + 0.05);
        expect(ratio, greaterThanOrEqualTo(4.5), reason: tone.name);
      }
    },
  );
  test('navigation icons use the brand for selection and neutral for inactive tabs', () {
    final theme = buildSafraTheme();
    final icons = theme.navigationBarTheme.iconTheme!;
    expect(icons.resolve({WidgetState.selected})!.color, SafraColors.primary);
    expect(icons.resolve({})!.color, SafraColors.muted);
    expect(theme.colorScheme.surfaceTint, Colors.transparent);
    expect(theme.cardTheme.color, SafraColors.surface);
  });
  test('enabled, disabled and destructive outlines are distinguishable', () {
    final theme = buildSafraTheme();
    final normal = theme.outlinedButtonTheme.style!;
    final destructive = safraOutlineButtonStyle(foreground: SafraColors.error);
    for (final (style, color) in [(normal, SafraColors.primary), (destructive, SafraColors.error)]) {
      expect(style.foregroundColor!.resolve({}), color);
      expect(style.side!.resolve({})!.color, color);
      expect(style.foregroundColor!.resolve({WidgetState.disabled}), SafraColors.neutralText);
      expect(style.side!.resolve({WidgetState.disabled})!.color, SafraColors.line);
      expect(style.minimumSize!.resolve({})!.width.isFinite, isTrue);
    }
    expect(theme.navigationBarTheme.indicatorColor, SafraColors.sage);
    expect(theme.chipTheme.selectedColor, SafraColors.sage);
    expect(theme.chipTheme.backgroundColor, SafraColors.surface);
    for (final background in [SafraColors.surface, SafraColors.background, SafraColors.infoSurface]) {
      expect((background.computeLuminance()+.05)/(SafraColors.muted.computeLuminance()+.05), greaterThanOrEqualTo(4.5));
    }
  });

  test('notification accents follow API event types in either portal', () {
    expect(SafraStatusTone.fromNotification('reservation_confirmed'), SafraStatusTone.positive);
    expect(SafraStatusTone.fromNotification('reservation_submitted'), SafraStatusTone.notice);
    expect(SafraStatusTone.fromNotification('reservation_waitlisted'), SafraStatusTone.information);
    expect(SafraStatusTone.fromNotification('trip_cancelled'), SafraStatusTone.negative);
    expect(SafraStatusTone.fromNotification('trip_announcement'), SafraStatusTone.information);
  });

}
