import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../l10n/l10n.dart';
import 'reminder_service.dart';
import 'reminder_sheet.dart';

final _previewCatalogProvider = FutureProvider.autoDispose
    .family<Map<String, dynamic>, String>(
      (ref, locale) => ref.watch(reminderServiceProvider).catalog(locale),
    );

/// Debug route only. Uses the production sheet without storing any impressions.
class ReminderPreviewPage extends ConsumerWidget {
  const ReminderPreviewPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    final catalog = ref.watch(_previewCatalogProvider(locale));
    return Scaffold(
      appBar: SafraPageAppBar(title: context.l10n.reminderPreviewPageTitle),
      body: catalog.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(_previewCatalogProvider(locale)),
            child: Text(context.l10n.reminderRetry),
          ),
        ),
        data: (data) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              context.l10n.reminderPreviewIntro,
              style: SafraTypography.secondary,
            ),
            const SizedBox(height: 20),
            for (final raw in data['items'] as List) ...[
              SafraSurfaceCard(
                onTap: () {
                  final item = Map<String, dynamic>.from(raw as Map)
                    ..['is_test'] = true;
                  showReminderSheet(
                    context,
                    ReminderMessage.fromJson(item),
                    onShown: () async => true,
                  );
                },
                child: Row(
                  children: [
                    Icon(
                      reminderIcon(raw['campaign_id'] as String),
                      color: SafraColors.primary,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        raw['title'] as String,
                        style: SafraTypography.cardTitle,
                      ),
                    ),
                    const Icon(
                      Icons.play_circle_outline,
                      color: SafraColors.primary,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}
