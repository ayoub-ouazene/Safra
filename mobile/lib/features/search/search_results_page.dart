import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_config.dart';
import '../../providers/trip_providers.dart';
import 'remote_result_card.dart';

import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../core/widgets/traveler_bottom_bar.dart';

class SearchResultsPage extends StatelessWidget {
  const SearchResultsPage({super.key, this.filters = const {}});

  final Map<String, String> filters;

  @override
  Widget build(BuildContext context) =>
      ProviderScope(child: _SearchResultsContent(filters: filters));
}

class _SearchResultsContent extends ConsumerWidget {
  const _SearchResultsContent({required this.filters});

  final Map<String, String> filters;

  static const trips = [
    (
      'Timimoun Red Oasis Trek',
      'Oran to Timimoun · 3 Days / 2 Nights · Nomad Algeria',
      '18,500 DZD / person',
      '6 places',
    ),
    (
      'Taghit Dunes & Sunset Camp',
      'Algiers to Béchar · 2 Days / 1 Night · Sahara Horizon',
      '12,900 DZD / person',
      '4 places',
    ),
    (
      "Tassili n'Ajjer Canyons Trek",
      'Djanet departure · 5 Days · Tassili Guides',
      '38,000 DZD / person',
      '2 places',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remoteTrips = ref.watch(searchTripsProvider(filters));
    return Scaffold(
      bottomNavigationBar: const TravelerBottomBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          12,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Search Results', showBack: true),
          const SizedBox(height: 16),
          _SearchSummary(
            summary: filters['category'] == null
                ? 'Sahara trips'
                : '${filters['category']} trips',
            filterCount: filters.isEmpty ? 2 : filters.length,
            onFilter: () => context.push('/traveler/filters'),
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(
                child: Text('24 trips found', style: SafraTypography.secondary),
              ),
              Text(
                'Recommended',
                style: TextStyle(
                  color: SafraColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (ApiConfig.useApi && remoteTrips.isLoading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (ApiConfig.useApi && remoteTrips.hasError)
            const Text(
              'Unable to load results. Try again later.',
              style: SafraTypography.secondary,
            )
          else if (ApiConfig.useApi &&
              remoteTrips.hasValue &&
              remoteTrips.value!.isEmpty)
            const Text(
              'No trips match these filters.',
              style: SafraTypography.secondary,
            )
          else if (ApiConfig.useApi && remoteTrips.hasValue)
            ...remoteTrips.value!.map(
              (result) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: RemoteResultCard(
                  result: result,
                  onTap: () => context.push(
                    '/traveler/trip-details?trip_id=${result.trip.id}',
                  ),
                ),
              ),
            )
          else if (!ApiConfig.useApi)
            ...trips.map(
              (trip) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _ResultCard(
                  trip: trip,
                  onTap: () => context.push('/traveler/trip-details'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SearchSummary extends StatelessWidget {
  const _SearchSummary({
    required this.onFilter,
    required this.filterCount,
    required this.summary,
  });
  final VoidCallback onFilter;
  final int filterCount;
  final String summary;

  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
    child: Row(
      children: [
        const Icon(Icons.landscape_outlined, color: SafraColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(summary, style: SafraTypography.cardTitle),
              const Text(
                'From your departure wilaya',
                style: SafraTypography.caption,
              ),
            ],
          ),
        ),
        TextButton(onPressed: onFilter, child: Text('Filters ($filterCount)')),
      ],
    ),
  );
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.trip, required this.onTap});
  final (String, String, String, String) trip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: SafraShapes.cardRadius,
    child: SafraSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(trip.$1, style: SafraTypography.cardTitle)),
              const SizedBox(width: 8),
              SafraStatusBadge(trip.$4, tone: SafraStatusTone.positive),
            ],
          ),
          const SizedBox(height: 8),
          Text(trip.$2, style: SafraTypography.secondary),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  trip.$3,
                  style: SafraTypography.cardTitle.copyWith(
                    color: SafraColors.primary,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward,
                size: 18,
                color: SafraColors.primary,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
