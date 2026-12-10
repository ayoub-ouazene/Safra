import '../../../l10n/localized_text.dart';

import 'package:flutter/material.dart';

import '../../theme/safra_colors.dart';
import '../../theme/safra_shapes.dart';
import '../../theme/safra_spacing.dart';
import '../../theme/safra_typography.dart';
import '../safra_status_badge.dart';
import '../../storage/offline_cache_service.dart';
import '../offline_banner.dart';

abstract final class SafraFeedback {
  static SnackBar success(String message) =>
      _message(message, SafraStatusTone.positive);
  static SnackBar error(String message) =>
      _message(message, SafraStatusTone.negative);
  static SnackBar warning(String message) =>
      _message(message, SafraStatusTone.notice);
  static SnackBar info(String message) =>
      _message(message, SafraStatusTone.information);
  static SnackBar status(String message, String status) =>
      _message(message, SafraStatusTone.fromStatus(status));

  static SnackBar _message(String message, SafraStatusTone tone) => SnackBar(
    backgroundColor: tone.background,
    content: LocalizedText(
      message,
      style: SafraTypography.body.copyWith(color: tone.foreground),
    ),
  );
}

class SafraErrorCard extends StatelessWidget {
  const SafraErrorCard({required this.message, this.onRetry, super.key});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (message == OfflineCacheMiss.message) {
      return SafraOfflineEmptyCard(onRetry: onRetry);
    }
    return Card(
      color: SafraColors.errorSurface,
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
            LocalizedText(
              message,
              style: SafraTypography.body.copyWith(color: SafraColors.error),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: SafraSpacing.sm),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: SafraColors.error,
                  ),
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh),
                  label: const LocalizedText('Try again'),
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
            LocalizedText(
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
