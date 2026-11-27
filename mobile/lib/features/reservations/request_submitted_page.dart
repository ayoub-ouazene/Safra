import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';

class RequestSubmittedPage extends StatelessWidget {
  const RequestSubmittedPage({
    super.key,
    this.referenceCode = '#SAF-2026-0412',
    this.status = 'pending',
    this.seatCount = 2,
  });

  final String referenceCode;
  final String status;
  final int seatCount;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          28,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(),
          const SizedBox(height: 40),
          const CircleAvatar(
            radius: 34,
            backgroundColor: SafraColors.surface,
            child: Icon(Icons.check, color: SafraColors.primary, size: 34),
          ),
          const SizedBox(height: 28),
          const Text(
            'Reservation Request Sent',
            style: SafraTypography.pageTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            'Nomad Algeria has received your request for $seatCount participant${seatCount == 1 ? '' : 's'}.',
            style: SafraTypography.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 30),
          SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Booking Ref: $referenceCode',
                  style: SafraTypography.secondary,
                ),
                SizedBox(height: 8),
                SafraStatusBadge(
                  status == 'confirmed' ? 'Confirmed' : 'Pending Review',
                  tone: status == 'confirmed'
                      ? SafraStatusTone.positive
                      : SafraStatusTone.notice,
                ),
                SizedBox(height: 14),
                Text(
                  'Timimoun Red Oasis Trek',
                  style: SafraTypography.cardTitle,
                ),
                SizedBox(height: 5),
                Text(
                  'Departure: 14 Nov 2026 · 2 Travelers',
                  style: SafraTypography.secondary,
                ),
                SizedBox(height: 5),
                Text(
                  'Expected review: within 24 hours',
                  style: SafraTypography.secondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: () => context.go('/traveler?tab=1'),
            child: const Text('View in My Reservations'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Return to Explore'),
          ),
        ],
      ),
    );
  }
}
