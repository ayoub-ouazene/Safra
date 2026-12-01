import 'package:flutter/material.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_shapes.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_typography.dart';
import '../../../core/widgets/safra_status_badge.dart';
import '../agency_models.dart';

class AgencyStatusBadge extends StatelessWidget {
  const AgencyStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final label = status.replaceAll('_', ' ');
    return SafraStatusBadge(
      label.isEmpty ? label : label[0].toUpperCase() + label.substring(1),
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
        Text(title, style: SafraTypography.sectionHeading),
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
    final dateText =
        '${_shortDate(trip.startsAt)} – ${_shortDate(trip.endsAt)}';
    return Container(
      margin: const EdgeInsets.only(bottom: SafraSpacing.md),
      decoration: BoxDecoration(
        color: SafraColors.surface,
        borderRadius: SafraShapes.cardRadius,
        border: Border.all(color: SafraColors.line),
        boxShadow: const [],
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: SafraShapes.cardRadius,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(trip.title, style: SafraTypography.cardTitle),
                  ),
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
                    child: Text(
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
                  Text(dateText, style: SafraTypography.secondary),
                ],
              ),
              const SizedBox(height: SafraSpacing.md),
              Row(
                children: [
                  const Icon(
                    Icons.people_outline,
                    size: 18,
                    color: SafraColors.muted,
                  ),
                  const SizedBox(width: SafraSpacing.xs),
                  Text(
                    '${trip.capacity} spots',
                    style: SafraTypography.secondary.copyWith(
                      color: SafraColors.ink,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${trip.price} DZD / traveler',
                    style: SafraTypography.secondary.copyWith(
                      color: SafraColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: SafraSpacing.xs),
                  const Icon(Icons.chevron_right, color: SafraColors.muted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _shortDate(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')} ${_month(value.month)}';

  String _month(int value) => const [
    '',
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][value];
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
      message: description,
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
              Text(
                value?.toString() ?? '\u2014',
                semanticsLabel: value == null ? 'Unavailable' : null,
                style: SafraTypography.sectionHeading.copyWith(
                  color: tone.foreground,
                ),
              ),
              const SizedBox(height: SafraSpacing.xs),
              Text(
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
