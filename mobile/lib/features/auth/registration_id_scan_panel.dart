import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../l10n/l10n.dart';
import 'id_scan_result.dart';

/// A single, compact scan prompt for both registration paths.
class RegistrationIdScanPanel extends StatelessWidget {
  const RegistrationIdScanPanel({
    super.key,
    required this.scan,
    required this.onScan,
    this.showNames = false,
    this.showRequired = false,
  });

  final IdScanResult? scan;
  final VoidCallback? onScan;
  final bool showNames;
  final bool showRequired;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SafraColors.sage.withValues(alpha: .45),
        border: Border.all(color: SafraColors.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.badge_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.idScanSectionTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (scan != null)
                Icon(Icons.check_circle, color: theme.colorScheme.primary),
            ],
          ),
          if (showNames && scan != null) ...[
            const SizedBox(height: 12),
            Text('${scan!.firstNameLatin} ${scan!.lastNameLatin}'),
            Text('${scan!.firstNameArabic} ${scan!.lastNameArabic}'),
          ],
          if (scan == null) ...[
            const SizedBox(height: 10),
            Text(l10n.idScanPrivacy, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onScan,
            icon: const Icon(Icons.document_scanner_outlined),
            label: Text(
              scan == null ? l10n.idScanAction : l10n.idScanRescan,
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (showRequired) ...[
            const SizedBox(height: 8),
            Text(
              l10n.idScanRequired,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}
