import 'package:flutter/material.dart';

import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_shapes.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_typography.dart';
import '../agency_models.dart';

class AgencyStatusBadge extends StatelessWidget {
  const AgencyStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final color = switch (normalized) {
      'published' || 'confirmed' => SafraColors.primary,
      'pending_review' || 'draft' || 'waitlisted' => SafraColors.goldenYellow,
      'cancelled' || 'rejected' || 'cancelled_by_agency' => Colors.redAccent,
      _ => SafraColors.muted,
    };
    final label = status.replaceAll('_', ' ');
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SafraSpacing.sm,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: SafraShapes.badgeRadius,
      ),
      child: Text(
        label[0].toUpperCase() + label.substring(1),
        style: SafraTypography.caption.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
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
    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: SafraSpacing.sm),
      shape: const RoundedRectangleBorder(
        borderRadius: SafraShapes.cardRadius,
        side: SafraShapes.border,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: SafraShapes.cardRadius,
        child: Padding(
          padding: const EdgeInsets.all(SafraSpacing.lg),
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
              Text(
                '${trip.departureCity} → ${trip.destinationCity}',
                style: SafraTypography.body,
              ),
              const SizedBox(height: SafraSpacing.xs),
              Text(dateText, style: SafraTypography.secondary),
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
                    style: SafraTypography.secondary,
                  ),
                  const Spacer(),
                  Text(
                    '${trip.price} DZD / traveler',
                    style: SafraTypography.secondary,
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
    super.key,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(SafraSpacing.md),
        decoration: BoxDecoration(
          color: SafraColors.surface,
          borderRadius: SafraShapes.cardRadius,
          border: Border.all(color: SafraColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: SafraColors.primary, size: 20),
            const SizedBox(height: SafraSpacing.sm),
            Text(value, style: SafraTypography.sectionHeading),
            const SizedBox(height: SafraSpacing.xs),
            Text(label, style: SafraTypography.caption),
          ],
        ),
      ),
    );
  }
}
