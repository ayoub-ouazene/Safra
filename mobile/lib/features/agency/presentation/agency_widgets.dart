import '../../../l10n/localized_text.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_shapes.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_typography.dart';
import '../../../core/widgets/safra_status_badge.dart';
import '../../../core/widgets/public_trip_cover.dart';
import '../agency_models.dart';
import '../../../l10n/translation_lookup.dart';
import '../../../l10n/formatters.dart';
import '../../../l10n/l10n.dart';

class AgencyStatusBadge extends StatelessWidget {
  const AgencyStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final label = status.replaceAll('_', ' ');
    return SafraStatusBadge(
      translateUi(
        context,
        label.isEmpty ? label : label[0].toUpperCase() + label.substring(1),
      ),
      tone: SafraStatusTone.fromStatus(status),
    );
  }
}

class AgencySectionTitle extends StatelessWidget {
  const AgencySectionTitle({required this.title, this.action, super.key});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        LocalizedText(title, style: SafraTypography.sectionHeading),
        ?action,
      ],
    );
  }
}

class AgencyTripCard extends StatelessWidget {
  const AgencyTripCard({required this.trip, this.onTap, super.key});

  final AgencyTrip trip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dateText = trip.startsAt == null || trip.endsAt == null
        ? context.l10n.tripDatesPending
        : '${localizedShortDate(context, trip.startsAt!)} – ${localizedShortDate(context, trip.endsAt!)}';
    return Container(
      margin: const EdgeInsets.only(bottom: SafraSpacing.md),
      decoration: BoxDecoration(
        color: SafraColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SafraColors.line),
        boxShadow: const [
          BoxShadow(
            color: Color(0x090E453B),
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (trip.status == 'published' && trip.coverImageUrl != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: SafraSpacing.sm),
                    child: ClipRRect(
                      borderRadius: SafraShapes.cardRadius,
                      child: PublicTripCover(
                        tripId: trip.id,
                        url: trip.coverImageUrl,
                        height: 146,
                        width: double.infinity,
                        placeholder: const SizedBox.shrink(),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: LocalizedText(
                        trip.title,
                        translate: false,
                        style: SafraTypography.sectionHeading.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    AgencyStatusBadge(status: trip.status),
                  ],
                ),
                const SizedBox(height: SafraSpacing.sm),
                const SizedBox(height: SafraSpacing.xs),
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 16,
                      color: SafraColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: LocalizedText(
                        '${trip.departureCity} → ${trip.destinationCity}',
                        style: SafraTypography.body,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SafraSpacing.xs),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 15,
                      color: SafraColors.muted,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: LocalizedText(
                        dateText,
                        style: SafraTypography.secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SafraSpacing.sm),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.people_outline,
                          size: 17,
                          color: SafraColors.muted,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            context.l10n.spotCount(trip.capacity),
                            style: SafraTypography.secondary,
                          ),
                        ),
                      ],
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        context.l10n.pricePerTraveler(trip.price),
                        maxLines: 1,
                        style: SafraTypography.body.copyWith(
                          color: SafraColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SafraSpacing.md),
                const Divider(height: 1, color: SafraColors.line),
                const SizedBox(height: SafraSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.uiTripDetails,
                        style: SafraTypography.secondary.copyWith(
                          color: SafraColors.primary,
                          fontWeight: FontWeight.w600,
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
        ),
      ),
    );
  }
}

class AgencyMetricCard extends StatelessWidget {
  const AgencyMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.tone,
    required this.description,
    super.key,
  });

  final String label;
  final int? value;
  final IconData icon;
  final SafraStatusTone tone;
  final String description;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Tooltip(
      message: translateUi(context, description),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: SafraShapes.cardRadius,
          border: Border.all(color: tone.foreground.withAlpha(30)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(SafraSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: tone.foreground, size: 20),
              const SizedBox(height: SafraSpacing.sm),
              LocalizedText(
                value?.toString() ?? '\u2014',
                semanticsLabel: value == null ? 'Unavailable' : null,
                style: SafraTypography.sectionHeading.copyWith(
                  color: tone.foreground,
                ),
              ),
              const SizedBox(height: SafraSpacing.xs),
              LocalizedText(
                label,
                style: SafraTypography.caption.copyWith(color: tone.foreground),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
