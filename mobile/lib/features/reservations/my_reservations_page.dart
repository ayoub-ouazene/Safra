import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import 'reservation_details_page.dart';
import 'waiting_list_page.dart';

class MyReservationsPage extends StatefulWidget {
  const MyReservationsPage({super.key});

  @override
  State<MyReservationsPage> createState() => _MyReservationsPageState();
}

class _MyReservationsPageState extends State<MyReservationsPage> {
  int selectedTab = 0;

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
          const SafraPageHeader(title: 'My Reservations'),
          const SizedBox(height: 8),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Your requests', style: SafraTypography.pageTitle),
              SafraStatusBadge('2 Active', tone: SafraStatusTone.positive),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _Tab(
                label: 'Confirmed (1)',
                selected: selectedTab == 0,
                onTap: () => setState(() => selectedTab = 0),
              ),
              _Tab(
                label: 'Pending (1)',
                selected: selectedTab == 1,
                onTap: () => setState(() => selectedTab = 1),
              ),
              _Tab(
                label: 'Waiting List (1)',
                selected: selectedTab == 2,
                onTap: () => setState(() => selectedTab = 2),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (selectedTab == 0)
            _ReservationCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const ReservationDetailsPage(),
                ),
              ),
              title: 'Timimoun Red Oasis Trek',
              meta: '14–16 Nov 2026 · Nomad Algeria · 2 Travelers',
              price: 'Total: 37,000 DZD',
              status: 'Confirmed',
            ),
          if (selectedTab == 1)
            const _ReservationCard(
              title: 'Chréa National Park Snow Trail',
              meta: '21 Nov 2026 · Atlas Trekking · 1 Traveler',
              price: 'Submitted today · Awaiting organizer review',
              status: 'Pending Review',
            ),
          if (selectedTab == 2)
            _ReservationCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const WaitingListPage()),
              ),
              title: 'Taghit Dunes & Sunset Camp',
              meta: '28 Nov 2026 · Sahara Horizon · 1 Traveler',
              price: '',
              status: 'Waiting List #3',
            ),
        ],
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: SafraShapes.badgeRadius,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: selected ? SafraColors.primary : SafraColors.surface,
        borderRadius: SafraShapes.badgeRadius,
      ),
      child: Text(
        label,
        style: SafraTypography.caption.copyWith(
          color: selected ? SafraColors.surface : SafraColors.ink,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class _ReservationCard extends StatelessWidget {
  const _ReservationCard({
    required this.title,
    required this.meta,
    required this.price,
    required this.status,
    this.onTap,
  });
  final String title;
  final String meta;
  final String price;
  final String status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: SafraShapes.cardRadius,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: SafraColors.surface,
          borderRadius: SafraShapes.cardRadius,
          border: const Border.fromBorderSide(SafraShapes.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(title, style: SafraTypography.cardTitle),
                SafraStatusBadge(
                  status,
                  tone: status == 'Confirmed'
                      ? SafraStatusTone.positive
                      : status.startsWith('Waiting')
                      ? SafraStatusTone.notice
                      : SafraStatusTone.neutral,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(meta, style: SafraTypography.secondary),
            if (price.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    price,
                    style: SafraTypography.cardTitle.copyWith(
                      color: SafraColors.primary,
                    ),
                  ),
                  if (onTap != null)
                    const Text(
                      'View Details →',
                      style: SafraTypography.secondary,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
