import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_config.dart';
import '../../providers/api_providers.dart';
import '../../providers/reservation_detail_providers.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../announcements/trip_announcements_page.dart';
import 'withdraw_reservation_dialog.dart';

class ReservationDetailsPage extends StatelessWidget {
  const ReservationDetailsPage({super.key, this.reservationId});

  final String? reservationId;

  @override
  Widget build(BuildContext context) => ProviderScope(
    child: _ReservationDetailsContent(reservationId: reservationId),
  );
}

class _ReservationDetailsContent extends ConsumerWidget {
  const _ReservationDetailsContent({required this.reservationId});

  final String? reservationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = reservationId == null
        ? null
        : ref.watch(reservationDetailsProvider(reservationId!)).value;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          12,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Reservation Details', showBack: true),
          const SizedBox(height: 16),
          SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SafraStatusBadge(
                  details?.status ?? 'Confirmed',
                  tone: details?.status == 'confirmed'
                      ? SafraStatusTone.positive
                      : SafraStatusTone.notice,
                ),
                const SizedBox(height: 8),
                Text(
                  details?.trip.title ?? 'Timimoun Red Oasis Trek',
                  style: SafraTypography.cardTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  'Reservation #${details?.referenceCode ?? 'SAF-2026-0412'}',
                  style: SafraTypography.secondary,
                ),
                if (details != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    '${details.seatCount} traveler(s) · ${details.nextAction}',
                    style: SafraTypography.secondary,
                  ),
                ],
              ],
            ),
          ),
          if (details?.participants.isNotEmpty == true)
            SafraSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Participants', style: SafraTypography.cardTitle),
                  const SizedBox(height: 8),
                  ...details!.participants.map(
                    (participant) => Text(
                      '${participant.fullName}${participant.isPrimary ? ' · Primary' : ''}',
                      style: SafraTypography.secondary,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TripAnnouncementsPage(tripId: reservationId),
              ),
            ),
            child: const Text('Trip Announcements'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () async {
              final confirmed = await showWithdrawReservationDialog(
                context,
                confirmed: true,
              );
              if (!confirmed || !context.mounted) return;
              if (ApiConfig.useApi && reservationId != null) {
                try {
                  await ref
                      .read(reservationsRepositoryProvider)
                      .withdraw(reservationId!);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Unable to submit the cancellation request.',
                        ),
                      ),
                    );
                  }
                  return;
                }
              }
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Cancellation request submitted'),
                  ),
                );
              }
            },
            child: const Text('Request Cancellation'),
          ),
        ],
      ),
    );
  }
}
