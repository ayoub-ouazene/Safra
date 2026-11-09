import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_shapes.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../shared/data/fake_repositories.dart';
import '../../shared/domain/safra_models.dart';

final tripRepositoryProvider = Provider<FakeTripRepository>(
  (ref) => FakeTripRepository(),
);
final exploreTripsProvider = FutureProvider.autoDispose<List<TripSummary>>(
  (ref) => ref.watch(tripRepositoryProvider).searchTrips(availableOnly: true),
);

class ExploreScreen extends StatelessWidget {
  const ExploreScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const ProviderScope(child: _ExploreContent());
}

class _ExploreContent extends ConsumerStatefulWidget {
  const _ExploreContent();
  @override
  ConsumerState<_ExploreContent> createState() => _ExploreContentState();
}

class _ExploreContentState extends ConsumerState<_ExploreContent> {
  String _wilaya = '16 - Algiers';
  String? _category;
  final _searchController = TextEditingController();
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final trips = ref.watch(exploreTripsProvider);
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => ref.refresh(exploreTripsProvider.future),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            SafraSpacing.screenHorizontal,
            SafraSpacing.md,
            SafraSpacing.screenHorizontal,
            100,
          ),
          children: [
            Text('Explore', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: SafraSpacing.xs),
            Text(
              'Find your next Algerian adventure',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: SafraColors.muted),
            ),
            const SizedBox(height: SafraSpacing.section),
            DropdownButtonFormField<String>(
              value: _wilaya,
              decoration: const InputDecoration(
                labelText: 'Departure wilaya',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              items: const [
                DropdownMenuItem(
                  value: '16 - Algiers',
                  child: Text('16 - Algiers'),
                ),
                DropdownMenuItem(value: '31 - Oran', child: Text('31 - Oran')),
              ],
              onChanged: (value) => setState(() => _wilaya = value ?? _wilaya),
            ),
            const SizedBox(height: SafraSpacing.md),
            TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Search trips or destinations',
                prefixIcon: Icon(Icons.search),
                suffixIcon: Icon(Icons.tune),
              ),
            ),
            const SizedBox(height: SafraSpacing.section),
            Text(
              'Browse by category',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: SafraSpacing.sm),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final item in const [
                    ('sahara', 'Sahara', Icons.terrain),
                    ('beach', 'Beach', Icons.waves),
                    ('nature', 'Nature', Icons.park),
                  ])
                    Padding(
                      padding: EdgeInsets.only(right: SafraSpacing.xs),
                      child: ChoiceChip(
                        label: Text(item.$2),
                        avatar: Icon(item.$3, size: 18),
                        selected: _category == item.$1,
                        onSelected: (_) => setState(() => _category = item.$1),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: SafraSpacing.section),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Featured trips',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                TextButton(onPressed: () {}, child: const Text('See all')),
              ],
            ),
            const SizedBox(height: SafraSpacing.sm),
            trips.when(
              data: (items) {
                final filtered = _category == null
                    ? items
                    : items.where((x) => x.categoryCode == _category).toList();
                if (filtered.isEmpty)
                  return const _ExploreMessage(
                    icon: Icons.search_off,
                    title: 'No trips found',
                    message: 'Try another category or departure wilaya.',
                  );
                return Column(
                  children: [
                    for (final trip in filtered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: SafraSpacing.md),
                        child: TripCard(trip: trip),
                      ),
                  ],
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                ),
              ),
              error: (_, _) => const _ExploreMessage(
                icon: Icons.cloud_off,
                title: 'Unable to load trips',
                message: 'Check your connection and try again.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TripCard extends StatelessWidget {
  const TripCard({super.key, required this.trip});
  final TripSummary trip;
  @override
  Widget build(BuildContext context) => Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(SafraShapes.cardRadius),
          ),
          child: SizedBox(
            height: 150,
            width: double.infinity,
            child: trip.coverImage == null
                ? Container(
                    color: SafraColors.sage,
                    child: const Icon(
                      Icons.landscape,
                      size: 48,
                      color: SafraColors.primary,
                    ),
                  )
                : Image.asset(trip.coverImage!.url, fit: BoxFit.cover),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(SafraSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(trip.title, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: SafraSpacing.xs),
              Text(
                '${trip.departure.city} → ${trip.destination.city}',
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: SafraColors.muted),
              ),
              const SizedBox(height: SafraSpacing.xs),
              Text(
                '${_date(trip.startsAt)} · ${trip.durationDays} days',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: SafraColors.muted),
              ),
              const SizedBox(height: SafraSpacing.sm),
              Row(
                children: [
                  Icon(
                    trip.agency.verificationStatus ==
                            VerificationStatus.verified
                        ? Icons.verified
                        : Icons.info_outline,
                    size: 16,
                    color: SafraColors.primary,
                  ),
                  const SizedBox(width: SafraSpacing.xs),
                  Expanded(
                    child: Text(
                      trip.agency.name,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    '${trip.availableSeats} seats left',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: SafraColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: SafraSpacing.md),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${trip.pricePerPersonDzd.toStringAsFixed(0)} DZD',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(color: SafraColors.primary),
                  ),
                  OutlinedButton(
                    onPressed: () {},
                    child: const Text('View details'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ExploreMessage extends StatelessWidget {
  const _ExploreMessage({
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title, message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(SafraSpacing.xxl),
    child: Column(
      children: [
        Icon(icon, color: SafraColors.muted, size: 40),
        const SizedBox(height: SafraSpacing.sm),
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: SafraSpacing.xs),
        Text(
          message,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: SafraColors.muted),
        ),
      ],
    ),
  );
}

String _date(DateTime value) => '${value.day}/${value.month}/${value.year}';
