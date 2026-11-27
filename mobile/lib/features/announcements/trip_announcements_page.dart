import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_config.dart';
import '../../providers/announcement_providers.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';

class TripAnnouncementsPage extends StatelessWidget {
  const TripAnnouncementsPage({super.key, this.tripId});

  final String? tripId;

  @override
  Widget build(BuildContext context) =>
      ProviderScope(child: _TripAnnouncementsContent(tripId: tripId));
}

class _TripAnnouncementsContent extends ConsumerWidget {
  const _TripAnnouncementsContent({required this.tripId});

  final String? tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remote = tripId == null
        ? null
        : ref.watch(tripAnnouncementsProvider(tripId!));
    final useRemote = ApiConfig.useApi && remote?.hasValue == true;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          12,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Trip Announcements', showBack: true),
          const SizedBox(height: 16),
          const Text(
            'Timimoun Oasis Expedition',
            style: SafraTypography.sectionHeading,
          ),
          const Text(
            'Official updates from Nomad Algeria (Broadcast only)',
            style: SafraTypography.secondary,
          ),
          const SizedBox(height: 14),
          if (useRemote)
            ...remote!.value!.map(
              (announcement) => _AnnouncementCard(
                title: announcement.title,
                time: announcement.publishedAt.toLocal().toString(),
                body: announcement.body,
                urgent: announcement.isUrgent,
              ),
            )
          else ...[
            const _AnnouncementCard(
              title: 'Important Notice',
              time: 'Today · 18:30',
              body: 'Meeting point confirmed: Ruisseau Station Gate 2, departure at 06:00 AM sharp. Please arrive by 05:30 for luggage tag verification.',
              urgent: true,
            ),
            const _AnnouncementCard(
              title: 'Weather advisory',
              time: 'Yesterday · 14:00',
              body: 'Night temperatures in the dunes drop to 7°C. Ensure thermal layers and personal sleeping bags are packed.',
            ),
            const _AnnouncementCard(
              title: 'Itinerary update',
              time: '10 Nov · 11:20',
              body: 'Ksar Aghlad traditional lunch menu confirmed. Vegetarian preferences recorded.',
            ),
          ],
        ],
      ),
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({
    required this.title,
    required this.time,
    required this.body,
    this.urgent = false,
  });
  final String title;
  final String time;
  final String body;
  final bool urgent;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 14),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: urgent ? SafraColors.paleYellow : SafraColors.surface,
      borderRadius: SafraShapes.cardRadius,
      border: Border.all(
        color: urgent ? SafraColors.goldenYellow : SafraColors.line,
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: SafraTypography.cardTitle),
            Text(
              time,
              style: SafraTypography.caption.copyWith(color: SafraColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(body, style: SafraTypography.body),
      ],
    ),
  );
}
