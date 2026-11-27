import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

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
          const SafraPageHeader(title: 'Notifications'),
          const SizedBox(height: 16),
          const _NotificationCard(
            title: 'Reservation Confirmed',
            time: '2h ago',
            body: 'Nomad Algeria approved your request for Timimoun Red Oasis (2 spots).',
            unread: true,
          ),
          const _NotificationCard(
            title: 'New Trip Announcement',
            time: 'Yesterday',
            body: 'Meeting point confirmed for Timimoun Expedition.',
          ),
          const _NotificationCard(
            title: 'Waiting List Update',
            time: '3d ago',
            body: 'You are now #2 in line for Chréa Snow Trail.',
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.title,
    required this.time,
    required this.body,
    this.unread = false,
  });
  final String title;
  final String time;
  final String body;
  final bool unread;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                title,
                style: SafraTypography.cardTitle.copyWith(
                  color: unread ? SafraColors.primary : SafraColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              time,
              style: SafraTypography.caption.copyWith(color: SafraColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(body, style: SafraTypography.secondary),
      ],
    ),
  );
}
