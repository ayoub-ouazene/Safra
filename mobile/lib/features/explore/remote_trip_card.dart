import '../../l10n/localized_text.dart';
import '../../l10n/ui_translation.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/public_trip_cover.dart';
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
  const RemoteTripCard({
    super.key,
    required this.result,
    this.guestMode = false,
  });
  final TripSearchResult result;
  final bool guestMode;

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
                  PublicTripCover(
                    tripId: trip.id,
                    url: result.coverImageUrl,
                    placeholder: const _CoverPlaceholder(),
                  ),
                  if (trip.status == 'published' &&
                      trip.startsAt.isAfter(DateTime.now()))
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Material(
                        color: SafraColors.surface,
                        shape: const CircleBorder(),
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
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: LocalizedText(
                          '${trip.pricePerPersonDzd} DZD / person',
                          maxLines: 1,
                          softWrap: false,
                          style: SafraTypography.sectionHeading.copyWith(
                            fontSize: 14,
                            color: SafraColors.primary,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => context.push(
                        guestMode
                            ? '/guest/trips/${trip.id}'
                            : '/traveler/trip-details?trip_id=${trip.id}',
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: SafraColors.primary,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          LocalizedText('Details'),
                          SizedBox(width: 4),
                          Icon(Icons.arrow_forward, size: 18),
                        ],
                      ),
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
