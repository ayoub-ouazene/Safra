import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../data/models/notification_models.dart';
import '../../providers/api_providers.dart';
import '../../providers/notification_providers.dart';
import '../announcements/trip_announcements_page.dart';
import '../reservations/reservation_details_page.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({super.key});

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  bool _busy = false;

  void _showError() {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text(_Copy.readError)));
    }
  }

  Future<void> _markAll() async {
    setState(() => _busy = true);
    try {
      await ref.read(notificationsRepositoryProvider).markAllRead();
      ref.invalidate(notificationsProvider);
    } catch (_) {
      _showError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(AppNotification item) async {
    setState(() => _busy = true);
    try {
      if (!item.isRead) {
        await ref.read(notificationsRepositoryProvider).markRead(item.id);
        ref.invalidate(notificationsProvider);
      }
    } catch (_) {
      _showError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (item.relatedAnnouncementId != null && item.relatedTripId != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TripAnnouncementsPage(
            tripId: item.relatedTripId,
            announcementId: item.relatedAnnouncementId,
          ),
        ),
      );
    } else if (item.relatedReservationId != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ReservationDetailsPage(reservationId: item.relatedReservationId!),
        ),
      );
    } else if (item.relatedTripId != null) {
      context.push(
        Uri(
          path: '/traveler/trip-details',
          queryParameters: {'trip_id': item.relatedTripId!},
        ).toString(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final inbox = ref.watch(notificationsProvider);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: () async {
                final refreshed = ref.refresh(notificationsProvider.future);
                await refreshed;
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  const SafraPageHeader(title: _Copy.title),
                  const SizedBox(height: 16),
                  inbox.when(
                    skipLoadingOnRefresh: false,
                    loading: () => SizedBox(
                      height: (MediaQuery.sizeOf(context).height * .55).clamp(
                        240.0,
                        560.0,
                      ),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    error: (_, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(_Copy.error),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(notificationsProvider),
                          child: const Text(_Copy.retry),
                        ),
                      ],
                    ),
                    data: (items) => items.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Text(_Copy.empty),
                          )
                        : Column(
                            children: [
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton(
                                  onPressed:
                                      _busy ||
                                          !items.any((item) => !item.isRead)
                                      ? null
                                      : _markAll,
                                  child: const Text(_Copy.markAll),
                                ),
                              ),
                              ...items.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Material(
                                    color: item.isRead
                                        ? SafraColors.surface
                                        : SafraColors.sage,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: SafraShapes.cardRadius,
                                      side: const BorderSide(
                                        color: SafraColors.line,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: _busy ? null : () => _open(item),
                                      child: Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Icon(
                                                  item.isRead
                                                      ? Icons.notifications_none
                                                      : Icons
                                                            .mark_email_unread_outlined,
                                                  color: SafraColors.primary,
                                                  size: 20,
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Text(
                                                    item.title,
                                                    style: SafraTypography
                                                        .cardTitle,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (!item.isRead)
                                              const Padding(
                                                padding: EdgeInsets.only(
                                                  top: 8,
                                                ),
                                                child: Text(
                                                  _Copy.unread,
                                                  style:
                                                      SafraTypography.caption,
                                                ),
                                              ),
                                            const SizedBox(height: 8),
                                            Text(
                                              item.body,
                                              style: SafraTypography.body,
                                            ),
                                            const SizedBox(height: 12),
                                            Text(
                                              MaterialLocalizations.of(context)
                                                  .formatFullDate(
                                                    item.createdAt.toUtc().add(
                                                      const Duration(hours: 1),
                                                    ),
                                                  ),
                                              style: SafraTypography.caption,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

abstract final class _Copy {
  static const title = 'Notifications';
  static const empty = 'You have no notifications yet.';
  static const unread = 'Unread';
  static const markAll = 'Mark all as read';
  static const error =
      'Notifications could not be loaded. Check your connection and sign-in status.';
  static const retry = 'Retry';
  static const readError =
      'Could not mark notifications as read. Please try again.';
}
