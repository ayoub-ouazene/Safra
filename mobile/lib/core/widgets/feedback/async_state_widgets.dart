import 'package:flutter/material.dart';

import '../../theme/safra_colors.dart';
import '../../theme/safra_shapes.dart';
import '../../theme/safra_spacing.dart';
import '../../theme/safra_typography.dart';

class SafraErrorCard extends StatelessWidget {
  const SafraErrorCard({required this.message, this.onRetry, super.key});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: SafraColors.paleYellow,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: SafraShapes.cardRadius,
        side: SafraShapes.border,
      ),
      child: Padding(
        padding: const EdgeInsets.all(SafraSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, style: SafraTypography.body),
            if (onRetry != null) ...[
              const SizedBox(height: SafraSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Try again'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class SafraEmptyCard extends StatelessWidget {
  const SafraEmptyCard({required this.message, this.action, super.key});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: SafraShapes.cardRadius,
        side: SafraShapes.border,
      ),
      child: Padding(
        padding: const EdgeInsets.all(SafraSpacing.lg),
        child: Column(
          children: [
            const Icon(
              Icons.inbox_outlined,
              color: SafraColors.muted,
              size: 32,
            ),
            const SizedBox(height: SafraSpacing.sm),
            Text(
              message,
              style: SafraTypography.body,
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[
              const SizedBox(height: SafraSpacing.md),
              action!,
            ],
          ],
        ),
      ),
    );
  }
}
