import '../../l10n/localized_text.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/reservation_providers.dart';

import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import 'reservation_details_page.dart';

class RequestSubmittedPage extends ConsumerWidget {
  const RequestSubmittedPage({
    super.key,
    required this.reservationId,
    required this.tripTitle,
    required this.referenceCode,
    required this.status,
    required this.seatCount,
  });

  final String reservationId;
  final String tripTitle;
  final String referenceCode;
  final String status;
  final int seatCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          16,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Request sent', showBack: true),
          const SizedBox(height: 28),
          const CircleAvatar(
            radius: 36,
            backgroundColor: SafraColors.sage,
            child: Icon(Icons.check, color: SafraColors.primary, size: 36),
          ),
          const SizedBox(height: 24),
          const LocalizedText(
            'Reservation Request Sent',
            style: SafraTypography.pageTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          LocalizedText(
            'Your request for $seatCount participant${seatCount == 1 ? '' : 's'} has been sent to the agency for manual review.',
            style: SafraTypography.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 26),
          SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(tripTitle, style: SafraTypography.cardTitle),
                const SizedBox(height: 8),
                LocalizedText(
                  'Booking reference: $referenceCode',
                  style: SafraTypography.secondary,
                ),
                const SizedBox(height: 8),
                SafraStatusBadge(
                  status == 'confirmed' ? 'Confirmed' : 'Pending review',
                  tone: status == 'confirmed'
                      ? SafraStatusTone.positive
                      : SafraStatusTone.notice,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () {
              ref.invalidate(myReservationsProvider);
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) =>
                      ReservationDetailsPage(reservationId: reservationId),
                ),
              );
            },
            child: const LocalizedText('View trip & reservation details'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () {
              ref.invalidate(myReservationsProvider);
              context.go('/traveler?tab=1');
            },
            child: const LocalizedText('All my reservations'),
          ),
        ],
      ),
    ),
  );
}
