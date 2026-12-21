import '../../l10n/localized_text.dart';
import '../../l10n/ui_translation.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../data/models/trip_models.dart';
import '../trip_details/trip_sharing.dart';
import '../../l10n/l10n.dart';

class _CoverPlaceholder extends StatelessWidget {
  const _CoverPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    color: SafraColors.background,
    alignment: Alignment.center,
    child: const Icon(
      Icons.landscape_outlined,
      size: 44,
      color: SafraColors.terracotta,
    ),
  );
}

class RemoteTripCard extends StatelessWidget {
  const RemoteTripCard({super.key, required this.result, this.offline = false});
  final TripSearchResult result;
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final trip = result.trip;
    return Container(
      decoration: BoxDecoration(
        color: SafraColors.surface,
        borderRadius: SafraShapes.cardRadius,
        border: const Border.fromBorderSide(SafraShapes.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  !offline && result.coverImageUrl != null
                      ? Image.network(
                          result.coverImageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const _CoverPlaceholder(),
                        )
                      : const _CoverPlaceholder(),
                  if (trip.status == 'published' &&
                      trip.endsAt.isAfter(DateTime.now()))
                    PositionedDirectional(
                      top: 10,
                      end: 10,
                      child: Material(
                        color: SafraColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        elevation: 2,
                        child: IconButton(
                          tooltip: context.l10n.tripShareTitle,
                          onPressed: () =>
                              shareTrip(context, trip.id, trip.title),
                          icon: const Icon(Icons.ios_share_outlined),
                          color: SafraColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: LocalizedText(
                        trip.title,
                        translate: false,
                        style: SafraTypography.cardTitle,
                      ),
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
                LocalizedText(
                  '${trip.departureCity} to ${trip.destinationCity} · ${trip.durationDays} days',
                  style: SafraTypography.secondary,
                ),
                const SizedBox(height: 4),
                LocalizedText(
                  '${result.agencyName} · ${localizedStatus(context, result.agencyVerificationStatus)}',
                  translate: false,
                  style: SafraTypography.secondary,
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: LocalizedText(
                        '${trip.pricePerPersonDzd} DZD / person',
                        style: SafraTypography.sectionHeading.copyWith(
                          color: SafraColors.primary,
                        ),
                      ),
                    ),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(64, 44),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: () => context.push(
                        '/traveler/trip-details?trip_id=${trip.id}',
                      ),
                      child: const LocalizedText('Details'),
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
}
