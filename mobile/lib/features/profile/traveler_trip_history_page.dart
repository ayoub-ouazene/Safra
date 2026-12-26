import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/storage/offline_cache_service.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/last_synced_label.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/widgets/public_trip_cover.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../data/models/trip_history_models.dart';
import '../reviews/agency_reviews.dart';
import '../../l10n/formatters.dart';
import '../../l10n/l10n.dart';
import '../../providers/api_providers.dart';
import '../../providers/offline_cache_providers.dart';
import '../../providers/trip_history_provider.dart';

class TravelerTripHistoryPage extends ConsumerStatefulWidget {
  const TravelerTripHistoryPage({super.key});

  @override
  ConsumerState<TravelerTripHistoryPage> createState() => _TripHistoryState();
}

class _TripHistoryState extends ConsumerState<TravelerTripHistoryPage> {
  final List<TripHistoryItem> _extra = [];
  int? _nextOffset;
  bool _hasMore = false;
  bool _loadingMore = false;
  int _generation = 0;

  Future<void> _refresh() async {
    _generation++;
    setState(() {
      _extra.clear();
      _nextOffset = null;
      _loadingMore = false;
    });
    await ref.read(offlineCacheProvider).invalidateCollections([
      'traveler_trip_history',
    ], discardSaved: false);
    if (!mounted) return;
    ref.invalidate(tripHistoryProvider);
    try {
      await ref.read(tripHistoryProvider.future);
    } catch (_) {
      // The page presents retry or the saved history below.
    }
  }

  Future<void> _loadMore(TripHistoryPage first) async {
    if (_loadingMore) return;
    final generation = _generation;
    setState(() => _loadingMore = true);
    try {
      final page = await ref
          .read(reservationsRepositoryProvider)
          .listTripHistory(offset: _nextOffset ?? first.items.length);
      if (!mounted || generation != _generation) return;
      setState(() {
        _extra.addAll(page.items);
        _nextOffset = page.offset + page.items.length;
        _hasMore = page.hasMore;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.tripHistoryLoadError)),
      );
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loadingMore = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(tripHistoryProvider);
    final page = history.valueOrNull;
    final items = <String, TripHistoryItem>{
      for (final item in [...?page?.items, ..._extra]) item.reservationId: item,
    }.values.toList();
    return Scaffold(
      appBar: SafraPageAppBar(
        title: context.l10n.tripHistoryTitle,
        fallbackPath: '/traveler?tab=3',
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text(
              context.l10n.tripHistoryIntro,
              style: SafraTypography.secondary,
            ),
            const LastSyncedLabel(
              scope: CacheScopeKey('traveler_trip_history', '0'),
            ),
            const SizedBox(height: 18),
            if (page == null && history.isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 80),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (page == null && history.hasError)
              history.error is OfflineCacheMiss
                  ? SafraOfflineEmptyCard(onRetry: _refresh)
                  : SafraSurfaceCard(
                      child: Column(
                        children: [
                          Text(
                            context.l10n.tripHistoryLoadError,
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: _refresh,
                            child: Text(context.l10n.uiRetry),
                          ),
                        ],
                      ),
                    )
            else if (items.isEmpty)
              SafraSurfaceCard(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.travel_explore,
                        size: 42,
                        color: SafraColors.primary,
                      ),
                      const SizedBox(height: 14),
                      Text(
                        context.l10n.tripHistoryEmptyTitle,
                        style: SafraTypography.cardTitle,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        context.l10n.tripHistoryEmptyBody,
                        style: SafraTypography.secondary,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              for (final item in items) ...[
                _HistoryCard(item: item, key: ValueKey(item.reservationId)),
                const SizedBox(height: 18),
              ],
              if ((_nextOffset == null ? page?.hasMore : _hasMore) == true)
                TextButton(
                  onPressed: _loadingMore ? null : () => _loadMore(page!),
                  child: Text(
                    _loadingMore
                        ? context.l10n.tripHistoryLoadingMore
                        : context.l10n.tripHistoryLoadMore,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({required this.item, super.key});
  final TripHistoryItem item;

  @override
  Widget build(BuildContext context) {
    final material = MaterialLocalizations.of(context);
    return SafraSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: PublicTripCover(
              tripId: item.tripId,
              url: item.coverUrl,
              height: 180,
              width: double.infinity,
              placeholder: Container(
                height: 180,
                color: SafraColors.sage,
                alignment: Alignment.center,
                child: const Icon(
                  Icons.landscape_outlined,
                  size: 42,
                  color: SafraColors.primary,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: item.agencyId == null
                      ? null
                      : () => context.push(
                          '/agencies/${item.agencyId}?from_trip=${item.tripId}',
                        ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 19,
                          backgroundColor: SafraColors.sage,
                          foregroundImage: item.agencyLogoUrl == null
                              ? null
                              : NetworkImage(item.agencyLogoUrl!),
                          onForegroundImageError: item.agencyLogoUrl == null
                              ? null
                              : (_, _) {},
                          child: const Icon(
                            Icons.business_outlined,
                            size: 19,
                            color: SafraColors.primary,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            item.agencyName,
                            style: SafraTypography.cardTitle,
                          ),
                        ),
                        if (item.agencyId != null)
                          const Icon(
                            Icons.arrow_forward,
                            size: 18,
                            color: SafraColors.primary,
                          ),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 24),
                Text(item.title, style: SafraTypography.sectionHeading),
                const SizedBox(height: 6),
                Text(
                  item.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: SafraTypography.secondary,
                ),
                const SizedBox(height: 16),
                _Detail(
                  icon: Icons.trip_origin,
                  label: context.l10n.publicAgencyDeparture,
                  value: '${item.departureCity} · ${item.departureLocation}',
                ),
                const SizedBox(height: 9),
                _Detail(
                  icon: Icons.place_outlined,
                  label: context.l10n.publicAgencyDestination,
                  value:
                      '${item.destinationCity} · ${item.destinationLocation}',
                ),
                const SizedBox(height: 9),
                _Detail(
                  icon: Icons.calendar_month_outlined,
                  label: context.l10n.uiStarts,
                  value: material.formatFullDate(item.startsAt.toLocal()),
                ),
                const SizedBox(height: 9),
                _Detail(
                  icon: Icons.event_available_outlined,
                  label: context.l10n.uiEnds,
                  value: material.formatFullDate(item.endsAt.toLocal()),
                ),
                const SizedBox(height: 14),
                Text(
                  context.l10n.publicAgencyPricePerTraveler,
                  style: SafraTypography.caption,
                ),
                Text(
                  localizedDzd(context, item.pricePerPersonDzd),
                  style: SafraTypography.cardTitle.copyWith(
                    color: SafraColors.primary,
                  ),
                ),
                if (item.canReview && item.agencyId != null)
                  TextButton.icon(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => AgencyReviewEditor(
                        reservationId: item.reservationId,
                        agencyId: item.agencyId!,
                      ),
                    ),
                    icon: const Icon(Icons.star_outline),
                    label: Text(context.l10n.reviewAction),
                  ),
                if (item.hasMemories) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: () => context.push(
                        '/traveler/trips/${item.tripId}/memories',
                      ),
                      icon: const Icon(Icons.photo_library_outlined, size: 18),
                      label: Text(context.l10n.memoriesTitle),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Detail extends StatelessWidget {
  const _Detail({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: SafraColors.primary, size: 18),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: SafraTypography.caption),
            Text(value, style: SafraTypography.body),
          ],
        ),
      ),
    ],
  );
}
