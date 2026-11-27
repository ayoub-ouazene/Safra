import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import 'request_submitted_page.dart';

class ReviewReservationPage extends StatelessWidget {
  const ReviewReservationPage({super.key});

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
          const SafraPageHeader(title: 'Review Reservation', showBack: true),
          const SizedBox(height: 16),
          const _ReviewCard(
            title: 'Trip',
            child: Text(
              'Timimoun Red Oasis Trek\n14–16 November 2026 · Nomad Algeria',
              style: SafraTypography.body,
            ),
          ),
          const SizedBox(height: 12),
          const _ReviewCard(
            title: 'Participants',
            child: Text(
              'Amina Benali · Primary\nYasmine Benali · Companion',
              style: SafraTypography.body,
            ),
          ),
          const SizedBox(height: 12),
          const _ReviewCard(
            title: 'Price',
            child: Text(
              '2 travelers × 18,500 DZD\nTotal 37,000 DZD',
              style: SafraTypography.body,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const RequestSubmittedPage()),
            ),
            child: const Text('Submit Reservation Request'),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.title, required this.child});
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: SafraTypography.cardTitle.copyWith(color: SafraColors.primary),
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}
