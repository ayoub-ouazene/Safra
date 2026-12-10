import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';

import '../theme/safra_colors.dart';
import '../theme/safra_shapes.dart';
import '../theme/safra_typography.dart';

enum SafraStatusTone {
  neutral(SafraColors.neutralSurface, SafraColors.neutralText),
  positive(SafraColors.sage, SafraColors.successText),
  notice(SafraColors.softGold, SafraColors.noticeText),
  information(SafraColors.infoSurface, SafraColors.infoText),
  negative(SafraColors.errorSurface, SafraColors.error),
  featured(SafraColors.softGold, SafraColors.noticeText);

  const SafraStatusTone(this.background, this.foreground);
  final Color background;
  final Color foreground;

  static SafraStatusTone fromNotification(String type) {
    if (type == 'reservation_submitted') return notice;
    if (type == 'trip_cancelled') return negative;
    if (type.startsWith('reservation_')) {
      final tone = fromStatus(type.substring('reservation_'.length));
      if (tone != neutral) return tone;
    }
    return information;
  }

  static SafraStatusTone fromStatus(String value) =>
      switch (value.toLowerCase()) {
        'confirmed' || 'approved' || 'published' || 'verified' => positive,
        'pending_review' || 'pending' || 'cancellation_requested' => notice,
        'waitlisted' || 'waiting_list' || 'info' => information,
        'rejected' ||
        'cancelled' ||
        'cancelled_by_traveler' ||
        'cancelled_by_agency' ||
        'error' => negative,
        'featured' || 'premium' => featured,
        _ => neutral,
      };
}

class SafraStatusBadge extends StatelessWidget {
  const SafraStatusBadge(
    this.label, {
    super.key,
    this.tone = SafraStatusTone.neutral,
    this.icon,
  });

  final String label;
  final SafraStatusTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: SafraShapes.badgeRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: tone.foreground),
            const SizedBox(width: 4),
          ],
          LocalizedText(
            label,
            style: SafraTypography.caption.copyWith(
              color: tone.foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
