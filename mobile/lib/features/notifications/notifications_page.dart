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
import '../../app/startup_splash.dart';
import '../../app/session_gate.dart';
import '../announcements/trip_announcements_page.dart';
import '../memories/trip_memories_page.dart';
import '../reservations/reservation_details_page.dart';
import 'push_controller.dart';
import '../reminders/reminder_notifications.dart';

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
      ScaffoldMessenger.of(context).showSnackBar(
        SafraFeedback.info(
          'Connect to the internet to mark notifications as read.',
        ),
      );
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
    if (_busy) return;
    final gate =
        const {
          'trip_updated',
          'contextual_reminder',
        }.contains(item.notificationType)
        ? ref.read(sessionGateProvider)
        : null;
    final userId = gate?.userId;
    setState(() => _busy = true);
    try {
      final reminder = const {
        'contextual_reminder',
        'trip_discovery',
      }.contains(item.notificationType);
      if ((!item.isRead || reminder) &&
          ref.read(connectivityServiceProvider).canUseBackend) {
        await ref.read(notificationsRepositoryProvider).markRead(item.id);
        if (!mounted) return;
        ref.invalidate(notificationsProvider);
      }
    } catch (_) {
      _showError();
    }
    if (!mounted) return;
    if (gate != null &&
        gate.userId == userId &&
        ref.read(connectivityServiceProvider).canUseBackend) {
      final collections = pushAffectedCollections(gate.state, {
        if (item.relatedTripId != null) 'trip_id': item.relatedTripId,
        if (item.relatedReservationId != null)
          'reservation_id': item.relatedReservationId,
      }, includeNotifications: false);
      try {
        await ref
            .read(offlineCacheProvider)
            .invalidateCollections(collections, discardSaved: false);
      } catch (_) {
        // Navigation remains available if local cache refresh fails.
      }
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (gate != null && (userId == null || gate.userId != userId)) return;
    if (item.notificationType == 'contextual_reminder') {
      final agency = gate?.state == SessionState.agency;
      final path = reminderNotificationPath(agency ? 'agency' : 'traveler', {
        ...item.data,
        'type': item.notificationType,
        'trip_id': item.relatedTripId,
        'reservation_id': item.relatedReservationId,
      });
      context.push(path ?? (agency ? '/agency' : '/traveler'));
      return;
    }
    if (widget.onOpen != null) {
      widget.onOpen!(item);
      return;
    }
    if (item.notificationType == 'trip_discovery') {
      context.go('/traveler');
    } else if (item.notificationType == 'trip_memories' &&
        item.relatedTripId != null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TravelerTripMemoriesPage(tripId: item.relatedTripId!),
        ),
      );
    } else if (item.relatedAnnouncementId != null &&
        item.relatedTripId != null) {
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
    if (widget.bottomNavigationBar != null &&
        (inbox.valueOrNull != null || !inbox.isLoading)) {
      markStartupContentReady(ref, context, routePath: '/agency/alerts');
    }
    return Scaffold(
      appBar: SafraPageAppBar(
        title: _Copy.title,
        showBack:
            widget.bottomNavigationBar != null && Navigator.canPop(context),
      ),
      bottomNavigationBar: widget.bottomNavigationBar,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: () async {
                await ref.read(offlineCacheProvider).invalidateCollections([
                  'notifications',
                ], discardSaved: false);
                if (!mounted) return;
                try {
                  ref.invalidate(notificationsProvider);
                  await ref.read(notificationsProvider.future);
                } catch (_) {
                  /* Shown by the provider. */
                }
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  const LastSyncedLabel(
                    scope: CacheScopeKey('notifications', 'all'),
                  ),
                  inbox.when(
                    skipLoadingOnRefresh: true,
                    skipLoadingOnReload: true,
                    loading: () => SizedBox(
                      height: (MediaQuery.sizeOf(context).height * .55).clamp(
                        240.0,
                        560.0,
                      ),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    error: (error, _) => error is OfflineCacheMiss
                        ? SafraOfflineEmptyCard(
                            onRetry: () =>
                                ref.invalidate(notificationsProvider),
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
                                  listenable: ref.read(
                                    connectivityServiceProvider,
                                  ),
                                  builder: (context, _) => TextButton(
                                    onPressed:
                                        _busy ||
                                            !items.any(
                                              (item) => !item.isRead,
                                            ) ||
                                            !ref
                                                .read(
                                                  connectivityServiceProvider,
                                                )
                                                .canUseBackend
                                        ? null
                                        : _markAll,
                                    child: const LocalizedText(_Copy.markAll),
                                  ),
                                ),
                              ),
                              ...items.asMap().entries.map(
                                (entry) => Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _NotificationTile(
                                    key: ValueKey(entry.value.id),
                                    item: entry.value,
                                    index: entry.key,
                                    onTap: _busy
                                        ? null
                                        : () => _open(entry.value),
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

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({
    required this.item,
    required this.index,
    required this.onTap,
    super.key,
  });

  final AppNotification item;
  final int index;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tone = SafraStatusTone.fromNotification(item.notificationType);
    final date = item.createdAt.toLocal();
    final localizations = MaterialLocalizations.of(context);
    final dateLabel =
        '${localizations.formatMediumDate(date)} · ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
    final reducedMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final card = SafraSurfaceCard(
      color: item.isRead ? SafraColors.surface : SafraColors.infoSurface,
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 4,
                height: 50,
                decoration: BoxDecoration(
                  color: tone.foreground,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 50,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tone.background,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset(
                  'assets/branding/small_brand.png',
                  width: 39,
                  height: 32,
                  fit: BoxFit.contain,
                  filterQuality: FilterQuality.medium,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LocalizedText(
                      localizedNotificationTitle(
                        context,
                        item.notificationType,
                        item.title,
                        data: item.data,
                      ),
                      translate: false,
                      style: SafraTypography.cardTitle.copyWith(
                        color: SafraColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 6),
                    LocalizedText(
                      localizedNotificationBody(
                        context,
                        item.notificationType,
                        item.body,
                        data: item.data,
                      ),
                      translate: false,
                      maxLines: item.notificationType == 'trip_updated'
                          ? null
                          : 3,
                      overflow: item.notificationType == 'trip_updated'
                          ? null
                          : TextOverflow.ellipsis,
                      style: SafraTypography.body.copyWith(
                        color: item.isRead
                            ? SafraColors.muted
                            : SafraColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: SafraColors.muted,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: SafraColors.line),
          const SizedBox(height: 10),
          Row(
            children: [
              AnimatedSwitcher(
                duration: reducedMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 200),
                child: item.isRead
                    ? const SizedBox.shrink(key: ValueKey('read'))
                    : Container(
                        key: const ValueKey('unread'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: tone.background,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: LocalizedText(
                          _Copy.unread,
                          style: SafraTypography.caption.copyWith(
                            color: tone.foreground,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  dateLabel,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SafraTypography.caption,
                ),
              ),
            ],
          ),
        ],
      ),
    );
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: reducedMotion || index >= 6
          ? Duration.zero
          : Duration(milliseconds: 300 + index * 45),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
      child: card,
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
