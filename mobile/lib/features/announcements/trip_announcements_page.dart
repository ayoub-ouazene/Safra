import '../../l10n/localized_text.dart';
import '../../app/startup_splash.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../providers/announcement_providers.dart';
import '../../providers/offline_cache_providers.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/widgets/last_synced_label.dart';
import '../../core/storage/offline_cache_service.dart';

class TripAnnouncementsPage extends ConsumerWidget {
  const TripAnnouncementsPage({super.key, this.tripId, this.announcementId});

  final String? tripId;
  final String? announcementId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = tripId?.trim();
    final updates = id == null || id.isEmpty
        ? null
        : ref.watch(tripAnnouncementsProvider(id));
    if (id != null &&
        announcementId != null &&
        (updates == null ||
            updates.valueOrNull != null ||
            !updates.isLoading)) {
      markStartupContentReady(
        ref,
        context,
        routePath: '/traveler/trips/$id/announcements/$announcementId',
      );
    }
    return Scaffold(
      appBar: const SafraPageAppBar(title: _Copy.title),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: () async {
                if (updates != null) {
                  await ref.read(offlineCacheProvider).invalidateCollections([
                    'traveler_announcements',
                  ], discardSaved: false);
                  if (!context.mounted) return;
                  ref.invalidate(tripAnnouncementsProvider(id!));
                  try {
                    await ref.read(tripAnnouncementsProvider(id).future);
                  } catch (_) {
                    /* Shown by the provider. */
                  }
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  if (id != null)
                    LastSyncedLabel(
                      scope: CacheScopeKey('traveler_announcements', id),
                    ),
                  const SizedBox(height: 16),
                  const LocalizedText(
                    _Copy.broadcast,
                    style: SafraTypography.secondary,
                  ),
                  const SizedBox(height: 24),
                  if (updates == null)
                    const LocalizedText(_Copy.selectTrip)
                  else
                    updates.when(
                      skipLoadingOnRefresh: true,
                      skipLoadingOnReload: true,
                      data: (items) => items.isEmpty
                          ? const LocalizedText(_Copy.empty)
                          : Column(
                              children: items
                                  .map(
                                    (item) => Container(
                                      width: double.infinity,
                                      margin: const EdgeInsets.only(bottom: 16),
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: item.isUrgent
                                            ? SafraColors.softGold
                                            : SafraColors.surface,
                                        borderRadius: SafraShapes.cardRadius,
                                        border: Border.all(
                                          color: item.id == announcementId
                                              ? SafraColors.primary
                                              : SafraColors.line,
                                        ),
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (item.isUrgent)
                                            LocalizedText(
                                              _Copy.urgent,
                                              style: SafraTypography.caption
                                                  .copyWith(
                                                    color:
                                                        SafraColors.noticeText,
                                                  ),
                                            ),
                                          LocalizedText(
                                            item.title,
                                            style: SafraTypography.cardTitle,
                                          ),
                                          const SizedBox(height: 8),
                                          LocalizedText(
                                            MaterialLocalizations.of(context)
                                                .formatFullDate(
                                                  item.publishedAt.toUtc().add(
                                                    const Duration(hours: 1),
                                                  ),
                                                ),
                                            style: SafraTypography.caption,
                                          ),
                                          const SizedBox(height: 12),
                                          SelectableText(
                                            item.body,
                                            style: SafraTypography.body,
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                      loading: () => SizedBox(
                        height: (MediaQuery.sizeOf(context).height * .55).clamp(
                          240.0,
                          560.0,
                        ),
                        child: const Center(child: CircularProgressIndicator()),
                      ),
                      error: (error, _) => error is OfflineCacheMiss
                          ? SafraOfflineEmptyCard(
                              onRetry: () => ref.invalidate(
                                tripAnnouncementsProvider(id!),
                              ),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const LocalizedText(_Copy.error),
                                TextButton(
                                  onPressed: () => ref.invalidate(
                                    tripAnnouncementsProvider(id!),
                                  ),
                                  child: const LocalizedText(_Copy.retry),
                                ),
                              ],
                            ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

abstract final class _Copy {
  static const title = 'Trip Announcements';
  static const broadcast =
      'Official one-way updates from your trip organizer. No participant identities are shared.';
  static const selectTrip =
      'Open announcements from a confirmed reservation or a trip notification.';
  static const empty = 'No announcements have been published for this trip.';
  static const urgent = 'Important update';
  static const error =
      'Announcements could not be loaded. Check your connection and confirmed reservation access.';
  static const retry = 'Retry';
}
