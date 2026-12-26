import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/network/api_client.dart';
import '../../app/startup_splash.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/feedback/async_state_widgets.dart';
import '../../data/models/reservation_models.dart';
import '../../data/models/registration_models.dart';
import '../../l10n/l10n.dart';
import '../../l10n/formatters.dart';
import '../../providers/reservation_providers.dart';
import '../../providers/reservation_detail_providers.dart';
import '../../providers/api_providers.dart';
import '../announcements/trip_announcements_page.dart';
import '../memories/trip_memories_page.dart';
import '../reminders/reminder_service.dart';
import 'reservation_details_page.dart';
import '../trip_location/location_sharing.dart';
import 'withdraw_reservation_dialog.dart';

class ReservationPassesPage extends ConsumerStatefulWidget {
  const ReservationPassesPage({super.key, required this.reservationId});

  final String reservationId;

  @override
  ConsumerState<ReservationPassesPage> createState() =>
      _ReservationPassesPageState();
}

class _ReservationPassesPageState extends ConsumerState<ReservationPassesPage> {
  final Map<String, GlobalKey> _captureKeys = {};
  String? _busyId;
  Timer? _checkinRefresh;

  @override
  void initState() {
    super.initState();
    if (!Platform.isAndroid) return;
    // A traveler often keeps the QR open while the agency scans it.
    _checkinRefresh = Timer.periodic(const Duration(seconds: 20), (_) {
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
      final provider = reservationPassesProvider(widget.reservationId);
      final state = ref.read(provider);
      final passes = state.valueOrNull;
      if (state.isLoading || passes == null || passes.state != 'active') return;
      final now = DateTime.now();
      if (now.isBefore(passes.startsAt)) return;
      if (!now.isBefore(passes.endsAt)) {
        _checkinRefresh?.cancel();
        ref.invalidate(provider);
        return;
      }
      if (passes.canShareLocation) return;
      final booking = ref
          .read(reservationDetailsProvider(widget.reservationId))
          .valueOrNull;
      final question = booking?.form?.fields
          .where((f) => f.fieldKey == locationOptInKey)
          .firstOrNull;
      if (question != null &&
          booking!.answers.any(
            (a) => a.fieldId == question.id && a.value == 'yes',
          )) {
        ref.invalidate(provider);
      }
    });
  }

  @override
  void dispose() {
    _checkinRefresh?.cancel();
    super.dispose();
  }

  void _showDetails() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReservationDetailsPage(
          reservationId: widget.reservationId,
          fromTicket: true,
        ),
      ),
    );
  }

  Future<void> _showAnnouncements() async {
    try {
      final details = await ref.read(
        reservationDetailsProvider(widget.reservationId).future,
      );
      if (!mounted) return;
      if (details == null) throw StateError('Reservation not found');
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => TripAnnouncementsPage(tripId: details.trip.id),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.qrPassAnnouncementsFailed)),
        );
      }
    }
  }

  Future<void> _requestCancellation() async {
    final consent = await showWithdrawReservationDialog(
      context,
      confirmed: true,
    );
    if (!consent || !mounted) return;
    try {
      await ref
          .read(reservationsRepositoryProvider)
          .withdraw(widget.reservationId);
      if (!mounted) return;
      await stopTripSharing(widget.reservationId);
      if (!mounted) return;
      ref.invalidate(reservationDetailsProvider(widget.reservationId));
      ref.invalidate(reservationPassesProvider(widget.reservationId));
      ref.invalidate(myReservationsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SafraFeedback.success('Reservation status updated'));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SafraFeedback.error(
            error is ApiException && error.code == 'OFFLINE_ACTION'
                ? error.message
                : 'Unable to change reservation status. Please try again.',
          ),
        );
      }
    }
  }

  bool _serverHasNoTicketsRoute(Object error) {
    if (error is! DioException || error.response?.statusCode != 404) {
      return false;
    }
    final data = error.response?.data;
    return data is Map && data['detail'] == 'Not Found';
  }

  Future<Uint8List> _imageBytes(String id) async {
    final boundary =
        _captureKeys[id]?.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) throw StateError('Ticket image is unavailable');
    final image = await boundary.toImage(pixelRatio: 3);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Ticket image could not be rendered');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  Future<void> _export(
    ReservationPassParticipant person, {
    required bool share,
  }) async {
    if (_busyId != null) return;
    setState(() => _busyId = person.id);
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      final bytes = await _imageBytes(person.id);
      if (share) {
        if (!mounted) return;
        final box = context.findRenderObject() as RenderBox?;
        await SharePlus.instance.share(
          ShareParams(
            files: [XFile.fromData(bytes, mimeType: 'image/png')],
            fileNameOverrides: ['safra-trip-ticket.png'],
            sharePositionOrigin: box == null
                ? null
                : box.localToGlobal(Offset.zero) & box.size,
          ),
        );
      } else {
        final directory = await getTemporaryDirectory();
        final file = File('${directory.path}/safra-ticket-${person.id}.png');
        try {
          await file.writeAsBytes(bytes, flush: true);
          await Gal.putImage(file.path);
        } finally {
          if (await file.exists()) {
            await file.delete();
          }
        }
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(context.l10n.qrPassSaved)));
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              share
                  ? context.l10n.qrPassShareFailed
                  : context.l10n.qrPassSaveFailed,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(reservationPassesProvider(widget.reservationId));
    if (state.valueOrNull != null || !state.isLoading) {
      markStartupContentReady(
        ref,
        context,
        routePath: '/traveler/reservations/${widget.reservationId}/ticket',
      );
    }
    if (state.valueOrNull?.state == 'active') {
      recordReminderFeature(ref, 'tickets');
    }
    final booking = ref
        .watch(reservationDetailsProvider(widget.reservationId))
        .valueOrNull;
    final memoriesAvailable =
        booking != null &&
        const {
          'confirmed',
          'cancellation_requested',
        }.contains(booking.status) &&
        booking.trip.endsAt.isBefore(DateTime.now());
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SafraSpacing.screen,
              ),
              child: SafraPageHeader(
                title: context.l10n.qrPassTitle,
                showBack: true,
                fallbackPath: '/traveler/reservations/${widget.reservationId}',
              ),
            ),
            Expanded(
              child: state.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _serverHasNoTicketsRoute(error)
                              ? context.l10n.qrPassServerUnavailable
                              : context.l10n.qrPassLoadFailed,
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () => ref.invalidate(
                            reservationPassesProvider(widget.reservationId),
                          ),
                          child: Text(context.l10n.uiRetry),
                        ),
                        TextButton.icon(
                          onPressed: _showDetails,
                          icon: const Icon(Icons.route_outlined),
                          label: Text(context.l10n.uiTripDetails),
                        ),
                      ],
                    ),
                  ),
                ),
                data: (passes) => RefreshIndicator(
                  onRefresh: () => ref
                      .refresh(
                        reservationPassesProvider(widget.reservationId).future,
                      )
                      .then((_) {}),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      SafraSpacing.screen,
                      12,
                      SafraSpacing.screen,
                      32,
                    ),
                    children: [
                      Text(passes.tripTitle, style: SafraTypography.pageTitle),
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.qrPassHint,
                        style: SafraTypography.secondary,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        localizedDateTime(context, passes.startsAt),
                        style: SafraTypography.secondary,
                      ),
                      if (passes.canShareLocation && Platform.isAndroid)
                        LocationSharing(reservationId: widget.reservationId),
                      if (passes.state != 'active') ...[
                        const SizedBox(height: 20),
                        _StatusNotice(
                          text: switch (passes.state) {
                            'suspended' => context.l10n.qrPassSuspended,
                            'expired' => context.l10n.qrPassExpired,
                            _ => context.l10n.qrPassInactive,
                          },
                        ),
                      ],
                      const SizedBox(height: 16),
                      for (final person in passes.participants) ...[
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            border: Border.all(color: SafraColors.line),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Column(
                            children: [
                              RepaintBoundary(
                                key: _captureKeys.putIfAbsent(
                                  person.id,
                                  GlobalKey.new,
                                ),
                                child: ColoredBox(
                                  color: Colors.white,
                                  child: Column(
                                    children: [
                                      Text(
                                        person.fullName,
                                        textAlign: TextAlign.center,
                                        style: SafraTypography.sectionHeading,
                                      ),
                                      if (person.checkedInAt != null &&
                                          passes.state != 'suspended' &&
                                          passes.state != 'inactive') ...[
                                        const SizedBox(height: 8),
                                        Chip(
                                          avatar: const Icon(
                                            Icons.check_circle_outline,
                                            size: 18,
                                            color: SafraColors.primary,
                                          ),
                                          label: Text(
                                            context.l10n.checkinTicketStatus,
                                          ),
                                          backgroundColor: SafraColors.sage,
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      Text(
                                        passes.tripTitle,
                                        textAlign: TextAlign.center,
                                        style: SafraTypography.secondary,
                                      ),
                                      if (person.code != null) ...[
                                        const SizedBox(height: 10),
                                        Semantics(
                                          label:
                                              '${context.l10n.qrPassTitle}: ${person.fullName}',
                                          child: QrImageView(
                                            data: person.code!,
                                            version: QrVersions.auto,
                                            size:
                                                (MediaQuery.sizeOf(context)
                                                            .width -
                                                        2 *
                                                            SafraSpacing
                                                                .screen -
                                                        36)
                                                    .clamp(0.0, 210.0),
                                            backgroundColor: Colors.white,
                                          ),
                                        ),
                                      ] else ...[
                                        const SizedBox(height: 12),
                                        Icon(
                                          Icons.qr_code_2_outlined,
                                          size: 56,
                                          color: SafraColors.muted,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(
                                          context.l10n.qrPassNoCode,
                                          textAlign: TextAlign.center,
                                          style: SafraTypography.secondary,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                              if (person.code != null) ...[
                                const SizedBox(height: 10),
                                const Divider(height: 1),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _busyId == null
                                            ? () =>
                                                  _export(person, share: false)
                                            : null,
                                        icon: const Icon(
                                          Icons.download_outlined,
                                          size: 18,
                                        ),
                                        label: Text(
                                          context.l10n.qrPassSaveShort,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _busyId == null
                                            ? () => _export(person, share: true)
                                            : null,
                                        icon: const Icon(
                                          Icons.share_outlined,
                                          size: 18,
                                        ),
                                        label: Text(
                                          context.l10n.qrPassShareShort,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (state.valueOrNull != null || memoriesAvailable)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(
                  SafraSpacing.screen,
                  10,
                  SafraSpacing.screen,
                  12,
                ),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: SafraColors.line)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (memoriesAvailable) ...[
                      FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => TravelerTripMemoriesPage(
                              tripId: booking.trip.id,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.collections_outlined),
                        label: Text(context.l10n.memoriesTitle),
                      ),
                      const SizedBox(height: 6),
                    ],
                    OutlinedButton.icon(
                      onPressed: _showDetails,
                      icon: const Icon(Icons.route_outlined),
                      label: Text(context.l10n.uiTripDetails),
                    ),
                    if (state.valueOrNull?.state == 'active') ...[
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: _showAnnouncements,
                        icon: const Icon(Icons.campaign_outlined),
                        label: Text(context.l10n.uiTripAnnouncements),
                      ),
                      const SizedBox(height: 6),
                      OutlinedButton.icon(
                        onPressed: _requestCancellation,
                        icon: const Icon(Icons.cancel_outlined),
                        label: Text(context.l10n.uiRequestCancellation2),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusNotice extends StatelessWidget {
  const _StatusNotice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: SafraColors.softGold,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(text, style: SafraTypography.body),
  );
}
