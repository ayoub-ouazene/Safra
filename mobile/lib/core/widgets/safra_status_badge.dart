import 'package:flutter/material.dart';

import '../theme/safra_colors.dart';
import '../theme/safra_shapes.dart';
import '../theme/safra_typography.dart';

enum SafraStatusTone { neutral, positive, notice }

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
    final colors = switch (tone) {
      SafraStatusTone.positive => (SafraColors.sage, SafraColors.primary),
      SafraStatusTone.notice => (
        SafraColors.paleYellow,
        const Color(0xFF8A6A12),
      ),
      SafraStatusTone.neutral => (SafraColors.background, SafraColors.ink),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: SafraShapes.badgeRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: colors.$2),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: SafraTypography.caption.copyWith(
              color: colors.$2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
