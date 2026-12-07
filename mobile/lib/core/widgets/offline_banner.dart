import 'package:flutter/material.dart';

import '../network/connectivity_service.dart';
import '../theme/safra_colors.dart';
import '../theme/safra_spacing.dart';
import '../theme/safra_typography.dart';
import '../../l10n/localized_text.dart';

class SafraOfflineBanner extends StatelessWidget {
  const SafraOfflineBanner({required this.status, super.key});

  final SafraConnection status;

  @override
  Widget build(BuildContext context) {
    final (icon, title, detail, background, foreground) = switch (status) {
      SafraConnection.offline => (
        Icons.wifi_off_rounded,
        "You're offline",
        'Showing previously saved information.',
        SafraColors.softGold,
        SafraColors.noticeText,
      ),
      SafraConnection.backendUnavailable => (
        Icons.cloud_off_outlined,
        "Safra can't connect right now",
        'Showing previously saved information.',
        SafraColors.softGold,
        SafraColors.noticeText,
      ),
      SafraConnection.syncing => (
        Icons.sync_rounded,
        'Synchronizing your information...',
        '',
        SafraColors.sage,
        SafraColors.successText,
      ),
      _ => (Icons.wifi_rounded, '', '', Colors.transparent, SafraColors.ink),
    };
    if (status == SafraConnection.online ||
        status == SafraConnection.checking) {
      return const SizedBox.shrink();
    }
    return Material(
      color: background,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SafraSpacing.screen,
            vertical: SafraSpacing.sm,
          ),
          child: Row(
            children: [
              Icon(icon, color: foreground, size: 20),
              const SizedBox(width: SafraSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LocalizedText(
                      title,
                      style: SafraTypography.body.copyWith(
                        color: foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (detail.isNotEmpty)
                      LocalizedText(
                        detail,
                        style: SafraTypography.caption.copyWith(
                          color: foreground,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SafraOfflineEmptyCard extends StatelessWidget {
  const SafraOfflineEmptyCard({this.onRetry, super.key});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Card(
    color: SafraColors.softGold,
    child: Padding(
      padding: const EdgeInsets.all(SafraSpacing.lg),
      child: Column(
        children: [
          const Icon(
            Icons.wifi_off_rounded,
            color: SafraColors.noticeText,
            size: 32,
          ),
          const SizedBox(height: SafraSpacing.sm),
          LocalizedText("You're offline", style: SafraTypography.sectionHeading),
          const SizedBox(height: SafraSpacing.sm),
          const LocalizedText(
            "This information hasn't been saved on your device yet. Connect to the internet to load it.",
            textAlign: TextAlign.center,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: SafraSpacing.md),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const LocalizedText('Try again'),
            ),
          ],
        ],
      ),
    ),
  );
}
