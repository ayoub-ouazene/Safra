import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../data/models/reservation_models.dart';

class RemoteReservationCard extends StatelessWidget {
  const RemoteReservationCard({super.key, required this.reservation});

  final ReservationListItem reservation;

  @override
  Widget build(BuildContext context) {
    final tone = reservation.status == 'confirmed'
        ? SafraStatusTone.positive
        : reservation.status.contains('wait')
        ? SafraStatusTone.notice
        : SafraStatusTone.neutral;
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
            children: [
              Expanded(
                child: Text(
                  reservation.referenceCode,
                  style: SafraTypography.cardTitle,
                ),
              ),
              SafraStatusBadge(reservation.status, tone: tone),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${reservation.seatCount} traveler(s)',
            style: SafraTypography.secondary,
          ),
          const SizedBox(height: 4),
          Text(
            'Submitted ${reservation.submittedAt.toLocal()}',
            style: SafraTypography.caption,
          ),
        ],
      ),
    );
  }
}
