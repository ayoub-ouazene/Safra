// Riverpod's public provider notifier API exposes state for widget-driven updates.
// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/app_providers.dart';
import '../../explore/presentation/explore_screen.dart';
import 'wilaya_catalog.dart';
import '../../shared/domain/repositories.dart';
import '../../shared/domain/safra_models.dart';
import '../domain/trip_search_filters.dart';

final searchFiltersProvider =
    NotifierProvider<SearchFiltersNotifier, TripSearchFilters>(
      SearchFiltersNotifier.new,
    );

class SearchFiltersNotifier extends Notifier<TripSearchFilters> {
  @override
  TripSearchFilters build() => const TripSearchFilters();

  void update(TripSearchFilters value) => state = value;
}

final searchResultsProvider = FutureProvider.autoDispose<List<TripSummary>>((
  ref,
) {
  final f = ref.watch(searchFiltersProvider);
  return ref
      .watch(tripRepositoryProvider)
      .searchTrips(
        departureWilayaCode: f.departureWilayaCode,
        destinationWilayaCode: f.destinationWilayaCode,
        categoryCode: f.categoryCode,
        startsAfter: f.earliestDate,
        minDurationDays: f.minDurationDays,
        maxDurationDays: f.maxDurationDays,
        minPriceDzd: f.minPriceDzd,
        maxPriceDzd: f.maxPriceDzd,
        availableOnly: f.availableOnly,
        sort: f.sort,
      )
      .then((items) {
        final query = f.query?.trim().toLowerCase();
        if (query == null || query.isEmpty) return items;
        return items
            .where(
              (trip) =>
                  '${trip.title} ${trip.departure.city} ${trip.destination.city} ${trip.agency.name}'
                      .toLowerCase()
                      .contains(query),
            )
            .toList();
      });
});

class FiltersScreen extends ConsumerWidget {
  const FiltersScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Filters')),
    body: Padding(
      padding: const EdgeInsets.all(20),
      child: SearchScreen(filterOnly: true),
    ),
  );
}

class SearchScreen extends ConsumerWidget {
  const SearchScreen({super.key, this.filterOnly = false});
  final bool filterOnly;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(searchFiltersProvider);
    final results = ref.watch(searchResultsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Search results'),
        actions: [
          IconButton(
            onPressed: () => ref.read(searchFiltersProvider.notifier).update(
                const TripSearchFilters(),
                          ),
            icon: const Icon(Icons.refresh),
            tooltip: 'Reset filters',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: filters.departureWilayaCode,
                  decoration: const InputDecoration(
                    labelText: 'Departure wilaya',
                  ),
                  items: [
                    for (final wilaya in wilayaCatalog)
                      DropdownMenuItem(
                        value: wilaya.code,
                        child: Text(wilaya.label),
                      ),
                  ],
                  onChanged: (v) => ref.read(searchFiltersProvider.notifier).update(
                                      filters.copyWith(departureWilayaCode: v),
                                    ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: filters.destinationWilayaCode,
                  decoration: const InputDecoration(labelText: 'Destination'),
                  items: [
                    for (final wilaya in wilayaCatalog)
                      DropdownMenuItem(
                        value: wilaya.code,
                        child: Text(wilaya.label),
                      ),
                  ],
                  onChanged: (v) => ref.read(searchFiltersProvider.notifier).update(
                                      filters.copyWith(destinationWilayaCode: v),
                                    ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final c in const [
                ('sahara', 'Sahara'),
                ('beach', 'Beach'),
                ('nature', 'Nature'),
              ])
                ChoiceChip(
                  label: Text(c.$2),
                  selected: filters.categoryCode == c.$1,
                  onSelected: (_) => ref.read(searchFiltersProvider.notifier).update(
                                      filters.copyWith(
                                        categoryCode: filters.categoryCode == c.$1 ? null : c.$1,
                                      ),
                                    ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SwitchListTile(
            title: const Text('Only trips with availability'),
            value: filters.availableOnly,
            onChanged: (v) => ref.read(searchFiltersProvider.notifier).update(
                filters.copyWith(availableOnly: v),
                          ),
          ),
          DropdownButtonFormField<TripSort>(
            initialValue: filters.sort,
            decoration: const InputDecoration(labelText: 'Sort by'),
            items: const [
              DropdownMenuItem(
                value: TripSort.earliest,
                child: Text('Earliest departure'),
              ),
              DropdownMenuItem(
                value: TripSort.priceLowToHigh,
                child: Text('Lowest price'),
              ),
              DropdownMenuItem(
                value: TripSort.priceHighToLow,
                child: Text('Highest price'),
              ),
              DropdownMenuItem(
                value: TripSort.availability,
                child: Text('Most availability'),
              ),
            ],
            onChanged: (v) => ref.read(searchFiltersProvider.notifier).update(
                filters.copyWith(sort: v),
                          ),
          ),
          const SizedBox(height: 20),
          results.when(
            data: (items) => items.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('No trips found'),
                    ),
                  )
                : Column(
                    children: [
                      Text(
                        '${items.length} trips found',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      for (final trip in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: TripCard(trip: trip),
                        ),
                    ],
                  ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => const Center(
              child: Text(
                'Unable to load trips. Showing cached results when available.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
