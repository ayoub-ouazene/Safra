import '../../l10n/localized_text.dart';
import '../../l10n/notification_copy.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/feedback/async_state_widgets.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/network/connectivity_service.dart';
import '../../data/models/notification_models.dart';
import '../../providers/api_providers.dart';
import '../../providers/notification_providers.dart';
import '../../providers/offline_cache_providers.dart';
import '../../core/widgets/last_synced_label.dart';
import '../announcements/trip_announcements_page.dart';
import '../reservations/reservation_details_page.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({this.bottomNavigationBar, this.onOpen, super.key});
  final Widget? bottomNavigationBar;
  final ValueChanged<AppNotification>? onOpen;

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  bool _busy = false;

  void _showError() {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.error(_Copy.readError));
    }
  }

  Future<void> _markAll() async {
    if (!ref.read(connectivityServiceProvider).canUseBackend) {
      ScaffoldMessenger.of(context).showSnackBar(SafraFeedback.info(
        'Connect to the internet to mark notifications as read.',
      ));
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(notificationsRepositoryProvider).markAllRead();
      if (!mounted) return;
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
      if (!item.isRead && ref.read(connectivityServiceProvider).canUseBackend) {
        await ref.read(notificationsRepositoryProvider).markRead(item.id);
        if (!mounted) return;
        ref.invalidate(notificationsProvider);
      }
    } catch (_) {
      _showError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (!mounted) return;
    if (widget.onOpen != null) {
      widget.onOpen!(item);
      return;
    }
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
      bottomNavigationBar: widget.bottomNavigationBar,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: () async {
                await ref.read(offlineCacheProvider).invalidateCollections(['notifications'], discardSaved: false);
                if (!mounted) return;
                try {
                  final refreshed = ref.refresh(notificationsProvider.future);
                  await refreshed;
                } catch (_) { /* Shown by the provider. */ }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  SafraPageHeader(
                    title: _Copy.title,
                    showBack:
                        widget.bottomNavigationBar != null &&
                        Navigator.canPop(context),
                  ),
                  const SizedBox(height: 16),
                  const LastSyncedLabel(scope: CacheScopeKey('notifications', 'all')),
                  inbox.when(
                    skipLoadingOnRefresh: false,
                    loading: () => SizedBox(
                      height: (MediaQuery.sizeOf(context).height * .55).clamp(
                        240.0,
                        560.0,
                      ),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => error is OfflineCacheMiss
                        ? SafraOfflineEmptyCard(
                            onRetry: () => ref.invalidate(notificationsProvider),
                          )
                        : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const LocalizedText(_Copy.error),
                        TextButton(
                          onPressed: () =>
                              ref.invalidate(notificationsProvider),
                          child: const LocalizedText('Retry'),
                        ),
                      ],
                    ),
                    data: (items) => items.isEmpty
                        ? const SafraEmptyCard(message: _Copy.empty)
                        : Column(
                            children: [
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: ListenableBuilder(
                                  listenable: ref.read(connectivityServiceProvider),
                                  builder: (context, _) => TextButton(
                                    onPressed: _busy ||
                                            !items.any((item) => !item.isRead) ||
                                            !ref.read(connectivityServiceProvider).canUseBackend
                                        ? null
                                        : _markAll,
                                    child: const LocalizedText(_Copy.markAll),
                                  ),
                                ),
                              ),
                              ...items.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: SafraSurfaceCard(
                                    color: item.isRead
                                        ? SafraColors.surface
                                        : SafraColors.infoSurface,
                                    padding: const EdgeInsets.all(14),
                                    onTap: _busy ? null : () => _open(item),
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
                                              color:
                                                  SafraStatusTone.fromNotification(
                                                    item.notificationType,
                                                  ).foreground,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: LocalizedText(
                                                localizedNotificationTitle(
                                                  context,
                                                  item.notificationType,
                                                  item.title,
                                                ),
                                                translate: false,
                                                style:
                                                    SafraTypography.cardTitle,
                                              ),
                                            ),
                                          ],
                                        ),
                                        if (!item.isRead)
                                          const Padding(
                                            padding: EdgeInsets.only(top: 8),
                                            child: LocalizedText(
                                              _Copy.unread,
                                              style: SafraTypography.caption,
                                            ),
                                          ),
                                        const SizedBox(height: 8),
                                        LocalizedText(
                                          localizedNotificationBody(
                                            context,
                                            item.notificationType,
                                            item.body,
                                          ),
                                          translate: false,
                                          style: SafraTypography.body,
                                        ),
                                        const SizedBox(height: 12),
                                        LocalizedText(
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
  static const readError =
      'Could not mark notifications as read. Please try again.';
}
