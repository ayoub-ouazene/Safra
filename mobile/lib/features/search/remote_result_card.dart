import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../data/models/trip_models.dart';

class RemoteResultCard extends StatelessWidget {
  const RemoteResultCard({
    super.key,
    required this.result,
    required this.onTap,
  });

  final TripSearchResult result;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final trip = result.trip;
    return InkWell(
      onTap: onTap,
      borderRadius: SafraShapes.cardRadius,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SafraColors.surface,
          borderRadius: SafraShapes.cardRadius,
          border: const Border.fromBorderSide(SafraShapes.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(trip.title, style: SafraTypography.cardTitle),
                ),
                const SizedBox(width: 8),
                SafraStatusBadge(
                  '${result.availableSeats} places',
                  tone: SafraStatusTone.positive,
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
              '${result.agencyName} · ${trip.categoryCode}',
              style: SafraTypography.secondary,
            ),
            const SizedBox(height: 12),
            Text(
              '${trip.pricePerPersonDzd} DZD / person',
              style: SafraTypography.sectionHeading.copyWith(
                color: SafraColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
