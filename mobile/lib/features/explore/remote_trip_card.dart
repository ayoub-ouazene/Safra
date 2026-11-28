import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../data/models/trip_models.dart';

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    color: SafraColors.sage,
    alignment: Alignment.center,
    child: const Icon(
      Icons.landscape_outlined,
      size: 44,
      color: SafraColors.primary,
    ),
  );
}

class RemoteTripCard extends StatelessWidget {
  const RemoteTripCard({super.key, required this.result});
  final TripSearchResult result;

  @override
  Widget build(BuildContext context) {
    final trip = result.trip;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SafraColors.surface,
        borderRadius: SafraShapes.cardRadius,
        border: const Border.fromBorderSide(SafraShapes.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: SafraShapes.cardRadius,
            child: SizedBox(
              height: 150,
              width: double.infinity,
              child: result.coverImageUrl != null
                  ? Image.network(
                      result.coverImageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _CoverPlaceholder(),
                    )
                  : const _CoverPlaceholder(),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(trip.title, style: SafraTypography.cardTitle),
              ),
              const SizedBox(width: 8),
              SafraStatusBadge(
                result.availableSeats == 0
                    ? 'Full'
                    : '${result.availableSeats} places',
                tone: result.availableSeats == 0
                    ? SafraStatusTone.notice
                    : SafraStatusTone.positive,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${trip.departureCity} to ${trip.destinationCity} · ${trip.durationDays} days',
            style: SafraTypography.secondary,
          ),
          const SizedBox(height: 4),
          Text(
            '${result.agencyName} · ${result.agencyVerificationStatus}',
            style: SafraTypography.secondary,
          ),
          const SizedBox(height: 12),
          Text(
            '${trip.pricePerPersonDzd} DZD / person',
            style: SafraTypography.sectionHeading.copyWith(
              color: SafraColors.primary,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () =>
                context.push('/traveler/trip-details?trip_id=${trip.id}'),
            child: const Text('See trip details'),
          ),
        ],
      ),
    );
  }
}
