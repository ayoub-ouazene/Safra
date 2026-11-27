import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_config.dart';
import '../../providers/api_providers.dart';
import '../../providers/notification_providers.dart';
import '../reservations/reservation_details_page.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) =>
      const ProviderScope(child: _NotificationsContent());
}

class _NotificationsContent extends ConsumerStatefulWidget {
  const _NotificationsContent();

  @override
  ConsumerState<_NotificationsContent> createState() =>
      _NotificationsContentState();
}

class _NotificationsContentState extends ConsumerState<_NotificationsContent> {
  @override
  Widget build(BuildContext context) {
    final remote = ref.watch(notificationsProvider);
    final useRemote = ApiConfig.useApi && remote.hasValue;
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
          if (useRemote)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () async {
                  await ref.read(notificationsRepositoryProvider).markAllRead();
                  ref.invalidate(notificationsProvider);
                },
                child: const Text('Mark all as read'),
              ),
            ),
          const SizedBox(height: 8),
          if (useRemote)
            ...remote.value!.map(
              (notification) => _NotificationCard(
                title: notification.title,
                time: notification.createdAt.toLocal().toString(),
                body: notification.body,
                unread: !notification.isRead,
                onTap: () async {
                  if (!notification.isRead) {
                    await ref
                        .read(notificationsRepositoryProvider)
                        .markRead(notification.id);
                    ref.invalidate(notificationsProvider);
                  }
                  if (!context.mounted) return;
                  if (notification.relatedReservationId != null) {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ReservationDetailsPage(
                          reservationId: notification.relatedReservationId,
                        ),
                      ),
                    );
                  } else if (notification.relatedTripId != null) {
                    context.go(
                      '/traveler/trip-details?trip_id=${notification.relatedTripId}',
                    );
                  }
                },
              ),
            )
          else ...[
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
    this.onTap,
  });
  final String title;
  final String time;
  final String body;
  final bool unread;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: SafraShapes.cardRadius,
    child: Container(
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
                style: SafraTypography.caption.copyWith(
                  color: SafraColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(body, style: SafraTypography.secondary),
        ],
      ),
    ),
  );
}
