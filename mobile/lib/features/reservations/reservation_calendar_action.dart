import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/connectivity_service.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../l10n/l10n.dart';
import '../../providers/api_providers.dart';
import '../../providers/offline_cache_providers.dart';
import '../../providers/reservation_detail_providers.dart';
import 'google_calendar_event.dart';

final googleCalendarLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (_) =>
      (uri) => launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        // The live reservation read can outlast a browser's popup gesture.
        webOnlyWindowName: '_self',
      ),
);

bool _canVerify(SafraConnection status) =>
    status == SafraConnection.online || status == SafraConnection.syncing;

class ReservationCalendarAction extends ConsumerStatefulWidget {
  const ReservationCalendarAction({required this.reservationId, super.key});

  final String reservationId;

  @override
  ConsumerState<ReservationCalendarAction> createState() =>
      _ReservationCalendarActionState();
}

class _ReservationCalendarActionState
    extends ConsumerState<ReservationCalendarAction> {
  bool _opening = false;
  bool _unconfirmed = false;

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(offlineAccountProvider);
    if (account?.role != 'traveler' || _unconfirmed) {
      return const SizedBox.shrink();
    }

    final online = ref.watch(connectionStatusProvider.select(_canVerify));
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(bottom: SafraSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: !online || _opening ? null : _open,
            icon: _opening
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.calendar_today_outlined),
            label: Text(l10n.calendarAdd),
          ),
          if (!online) ...[
            const SizedBox(height: SafraSpacing.xs),
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.calendarConnect,
                style: SafraTypography.secondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _notice(String message) {
    if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _open() async {
    if (_opening || _unconfirmed) return;
    final account = ref.read(offlineAccountProvider);
    if (account == null || account.role != 'traveler') return;
    if (!_canVerify(ref.read(connectionStatusProvider))) {
      _notice(context.l10n.calendarConnect);
      return;
    }

    setState(() => _opening = true);
    try {
      final reservationId = widget.reservationId;
      final current = await ref
          .read(reservationsRepositoryProvider)
          .fetchLiveDetails(reservationId);
      if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
      final activeAccount = ref.read(offlineAccountProvider);
      if (activeAccount?.role != 'traveler' ||
          activeAccount?.userId != account.userId ||
          widget.reservationId != reservationId ||
          current.id != reservationId) {
        return;
      }
      if (current.status != 'confirmed') {
        setState(() => _unconfirmed = true);
        ref.invalidate(reservationDetailsProvider(reservationId));
        _notice(context.l10n.calendarNoLongerConfirmed);
        return;
      }
      if (!_canVerify(ref.read(connectionStatusProvider))) {
        _notice(context.l10n.calendarConnect);
        return;
      }
      final url = googleCalendarEventUrl(current.trip, context.l10n);
      if (url == null) {
        _notice(context.l10n.calendarInvalidTrip);
        return;
      }

      try {
        if (!await ref.read(googleCalendarLauncherProvider)(url) && mounted) {
          _notice(context.l10n.calendarLaunchFailed);
        }
      } catch (_) {
        if (mounted) _notice(context.l10n.calendarLaunchFailed);
      }
    } catch (_) {
      if (mounted) _notice(context.l10n.calendarVerifyFailed);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }
}
