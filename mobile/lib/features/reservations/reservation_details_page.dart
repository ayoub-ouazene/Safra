import 'package:flutter/material.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../announcements/trip_announcements_page.dart';
import 'withdraw_reservation_dialog.dart';

class ReservationDetailsPage extends StatelessWidget {
  const ReservationDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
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
          const SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SafraStatusBadge('Confirmed', tone: SafraStatusTone.positive),
                SizedBox(height: 8),
                Text(
                  'Timimoun Red Oasis Trek',
                  style: SafraTypography.cardTitle,
                ),
                SizedBox(height: 4),
                Text(
                  'Reservation #SAF-2026-0412',
                  style: SafraTypography.secondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const TripAnnouncementsPage()),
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
              if (confirmed && context.mounted) {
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
