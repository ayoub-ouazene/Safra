import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/network/api_config.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../providers/trip_providers.dart';
import 'remote_trip_card.dart';

class ExplorePage extends ConsumerWidget {
  const ExplorePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remoteTrips = ref.watch(publicTripsProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        SafraSpacing.screen,
        12,
        SafraSpacing.screen,
        24,
      ),
      children: [
        const SafraPageHeader(),
        const SizedBox(height: 8),
        const Text('Explore Algeria', style: SafraTypography.pageTitle),
        const SizedBox(height: 4),
        const Text(
          'Trips published by travel agencies',
          style: SafraTypography.secondary,
        ),
        const SizedBox(height: 16),
        const _LocationChip(),
        const SizedBox(height: 12),
        const _SearchField(),
        const SizedBox(height: 24),
        const _SectionLabel(title: 'Featured this week', action: 'See all'),
        const SizedBox(height: 12),
        if (remoteTrips.isLoading && remoteTrips.isRefreshing)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (remoteTrips.hasError)
          const Text(
            'Unable to load trips. Try again later.',
            style: SafraTypography.secondary,
          )
        else if (remoteTrips.hasValue && remoteTrips.value!.isNotEmpty)
          ...remoteTrips.value!
              .take(3)
              .map(
                (result) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: RemoteTripCard(result: result),
                ),
              )
        else if (!ApiConfig.useApi) ...[
          _TripCard(
            onTap: () => context.push('/traveler/trip-details'),
            imagePath: 'assets/images/trips/trip1.jpg',
            title: 'Timimoun Red Oasis & Desert Dunes Trek',
            agency: 'Nomad Algeria',
            route: 'Algiers · 3 days',
            price: '18,500',
            places: '6 places left',
          ),
          const SizedBox(height: 16),
          _TripCard(
            onTap: () => context.push('/traveler/trip-details'),
            imagePath: 'assets/images/trips/trip2.jpg',
            title: 'Coastal Escape & Mountain Discovery',
            agency: 'Safra Travel',
            route: 'Oran · 4 days',
            price: '24,000',
            places: '4 places left',
          ),
        ],
      ],
    );
  }
}

class _LocationChip extends StatelessWidget {
  const _LocationChip();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: SafraColors.surface,
          borderRadius: SafraShapes.badgeRadius,
          border: const Border.fromBorderSide(SafraShapes.border),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 16,
              color: SafraColors.primary,
            ),
            SizedBox(width: 6),
            Text('Departure Wilaya', style: SafraTypography.caption),
            SizedBox(width: 8),
            Text('16 - Alger', style: SafraTypography.cardTitle),
            Icon(Icons.expand_more, size: 18, color: SafraColors.muted),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.action});

  final String title;
  final String action;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(title, style: SafraTypography.sectionHeading),
        const Spacer(),
        Text(
          action,
          style: SafraTypography.secondary.copyWith(
            color: SafraColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField();

  @override
  Widget build(BuildContext context) {
    return TextField(
      readOnly: true,
      onTap: () => context.push('/traveler/search-results'),
      decoration: InputDecoration(
        hintText: 'Search Timimoun, Taghit, Chréa...',
        hintStyle: SafraTypography.body.copyWith(color: SafraColors.muted),
        prefixIcon: const Icon(
          Icons.search,
          size: 20,
          color: SafraColors.muted,
        ),
        suffixIcon: IconButton(
          onPressed: () => context.push('/traveler/filters'),
          icon: const Icon(Icons.tune, size: 18, color: SafraColors.primary),
          tooltip: 'Filter trips',
        ),
      ),
    );
  }
}

class _TripCard extends StatelessWidget {
  const _TripCard({
    required this.onTap,
    required this.imagePath,
    required this.title,
    required this.agency,
    required this.route,
    required this.price,
    required this.places,
  });

  final VoidCallback onTap;
  final String imagePath;
  final String title;
  final String agency;
  final String route;
  final String price;
  final String places;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: SafraShapes.cardRadius,
      child: Container(
        decoration: BoxDecoration(
          color: SafraColors.surface,
          borderRadius: SafraShapes.cardRadius,
          border: const Border.fromBorderSide(SafraShapes.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 168,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(imagePath, fit: BoxFit.cover),
                  const Positioned(
                    top: 12,
                    left: 12,
                    child: SafraStatusBadge('Featured'),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: SafraStatusBadge(
                      places,
                      tone: SafraStatusTone.positive,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: SafraTypography.cardTitle),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(
                        Icons.verified_outlined,
                        size: 16,
                        color: SafraColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          '$agency · Verified',
                          style: SafraTypography.secondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(route, style: SafraTypography.secondary),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        price,
                        style: SafraTypography.sectionHeading.copyWith(
                          color: SafraColors.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Padding(
                        padding: EdgeInsets.only(bottom: 2),
                        child: Text(
                          'DZD / person',
                          style: SafraTypography.caption,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
