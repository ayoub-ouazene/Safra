import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../data/models/trip_models.dart';

class RemoteTripCard extends StatelessWidget {
  const RemoteTripCard({super.key, required this.result});

  final TripSearchResult result;

  @override
  Widget build(BuildContext context) {
    final trip = result.trip;
    return Material(
      color: SafraColors.surface,
      borderRadius: SafraShapes.cardRadius,
      child: InkWell(
        onTap: () => context.push('/traveler/trip-details'),
        borderRadius: SafraShapes.cardRadius,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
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
      ),
    );
  }
}
