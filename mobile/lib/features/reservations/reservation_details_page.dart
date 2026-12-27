import '../../l10n/localized_text.dart';
import '../../l10n/formatters.dart';
import '../../l10n/ui_translation.dart';
import '../../l10n/translation_lookup.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_client.dart';

import '../../core/widgets/feedback/async_state_widgets.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../data/models/reservation_models.dart';
import '../../providers/api_providers.dart';
import '../../providers/reservation_detail_providers.dart';
import '../../providers/reservation_providers.dart';
import '../../providers/trip_providers.dart';
import '../../providers/offline_cache_providers.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/widgets/last_synced_label.dart';
import '../payment/payment_pages.dart';
import '../../app/startup_splash.dart';
import '../announcements/trip_announcements_page.dart';
import 'withdraw_reservation_dialog.dart';
import 'edit_reservation_page.dart';

class ReservationDetailsPage extends ConsumerWidget {
  const ReservationDetailsPage({super.key, required this.reservationId});
  final String reservationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reservationDetailsProvider(reservationId));
    if (state.valueOrNull != null || !state.isLoading) {
      markStartupContentReady(
        ref,
        context,
        routePath: '/traveler/reservations/$reservationId',
      );
    }
    return Scaffold(
      appBar: const SafraPageAppBar(
        title: 'Details',
        fallbackPath: '/traveler',
      ),
      body: SafeArea(
        child: state.isLoading && state.valueOrNull == null
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: () async {
                  await ref.read(offlineCacheProvider).invalidateCollections([
                    'traveler_reservations',
                    'traveler_reservation_detail',
                    'public_trip_detail',
                  ], discardSaved: false);
                  if (!context.mounted) return;
                  final details = reservationDetailsProvider(reservationId);
                  ref.invalidate(details);
                  try {
                    await ref.read(details.future);
                  } catch (_) {
                    // The watched provider displays the failure and retry action.
                  }
                },
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    SafraSpacing.screen,
                    12,
                    SafraSpacing.screen,
                    24,
                  ),
                  children: [
                    state.when(
                      skipLoadingOnRefresh: true,
                      skipLoadingOnReload: true,
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (error, _) => error is OfflineCacheMiss
                          ? SafraOfflineEmptyCard(
                              onRetry: () => ref.invalidate(
                                reservationDetailsProvider(reservationId),
                              ),
                            )
                          : Column(
                              children: [
                                const LocalizedText(
                                  'Unable to load reservations. Check your connection and retry.',
                                ),
                                TextButton(
                                  onPressed: () => ref.invalidate(
                                    reservationDetailsProvider(reservationId),
                                  ),
                                  child: const LocalizedText('Retry'),
                                ),
                              ],
                            ),
                      data: (details) => details == null
                          ? const LocalizedText('Reservation not found.')
                          : _ReservationContent(details: details),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _ReservationContent extends ConsumerWidget {
  const _ReservationContent({required this.details});
  final ReservationDetails details;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(connectionStatusProvider);
    final tripState = ref.watch(tripDetailsProvider(details.trip.id));
    final trip = tripState.valueOrNull;
    final pricePerTraveler = double.tryParse(
      details.trip.pricePerPersonDzd ?? '',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LastSyncedLabel(
          scope: CacheScopeKey('traveler_reservation_detail', details.id),
        ),
        SafraSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LocalizedText(
                details.trip.title,
                translate: false,
                style: SafraTypography.pageTitle,
              ),
              const SizedBox(height: 12),
              SafraStatusBadge(
                details.status.replaceAll('_', ' '),
                tone: SafraStatusTone.fromStatus(details.status),
                icon: Icons.verified_outlined,
              ),
              const SizedBox(height: 10),
              LocalizedText(
                '${details.seatCount} traveler${details.seatCount == 1 ? '' : 's'}',
                style: SafraTypography.secondary,
              ),
              const SizedBox(height: 8),
              LocalizedText(details.nextAction, style: SafraTypography.body),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SafraSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const LocalizedText(
                'Your trip',
                style: SafraTypography.sectionHeading,
              ),
              const SizedBox(height: 14),
              if (trip?.media.where((item) => item.isCover).isNotEmpty ==
                  true) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    trip!.media.firstWhere((item) => item.isCover).url,
                    height: 180,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (details.trip.agencyName?.isNotEmpty == true)
                _DetailLine(
                  icon: Icons.business_outlined,
                  text: 'Agency: ${details.trip.agencyName}',
                ),
              if (details.trip.description?.isNotEmpty == true) ...[
                const SizedBox(height: 12),
                LocalizedText(
                  details.trip.description!,
                  translate: false,
                  style: SafraTypography.body,
                ),
              ],
              const Divider(height: 30),
              if (details.trip.departureLocation?.isNotEmpty == true)
                _DetailLine(
                  icon: Icons.place_outlined,
                  text:
                      'Meeting point: ${details.trip.departureCity} - ${details.trip.departureLocation}',
                )
              else if (trip != null)
                _DetailLine(
                  icon: Icons.place_outlined,
                  text:
                      'Meeting point: ${trip.departureCity} - ${trip.departureLocation}',
                )
              else if (tripState.isLoading)
                const LinearProgressIndicator()
              else if (tripState.hasError)
                const LocalizedText(
                  'Current trip details unavailable; reservation details above are still available.',
                ),
              const SizedBox(height: 12),
              _DetailLine(
                icon: Icons.flag_outlined,
                text:
                    'Destination: ${details.trip.destinationCity}${details.trip.destinationLocation == null ? '' : ' - ${details.trip.destinationLocation}'}',
              ),
              const Divider(height: 30),
              _DetailLine(
                icon: Icons.event_outlined,
                text:
                    'Starts: ${localizedDateTime(context, details.trip.startsAt)}',
              ),
              const SizedBox(height: 12),
              _DetailLine(
                icon: Icons.event_available_outlined,
                text:
                    'Ends: ${localizedDateTime(context, details.trip.endsAt)}',
              ),
              if (trip != null) ...[
                const SizedBox(height: 12),
                _DetailLine(
                  icon: Icons.access_time_outlined,
                  text: 'Duration: ${trip.durationDays} days',
                ),
                const SizedBox(height: 12),
                _DetailLine(
                  icon: Icons.people_outline,
                  text:
                      '${trip.availableSeats ?? 0} of ${trip.capacity} places available',
                ),
              ],
              if (details.trip.pricePerPersonDzd != null) ...[
                const SizedBox(height: 12),
                _DetailLine(
                  icon: Icons.payments_outlined,
                  text:
                      'Price per traveler: ${details.trip.pricePerPersonDzd} DZD',
                ),
              ],
              if (details.status == 'confirmed') ...[
                const SizedBox(height: 16),
                _Countdown(startsAt: details.trip.startsAt),
              ],
            ],
          ),
        ),
        if (trip?.includedServices.isNotEmpty == true ||
            trip?.excludedServices.isNotEmpty == true) ...[
          const SizedBox(height: 14),
          SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LocalizedText(
                  'Services',
                  style: SafraTypography.sectionHeading,
                ),
                if (trip!.includedServices.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const LocalizedText(
                    'Included',
                    style: SafraTypography.secondary,
                  ),
                  ...trip.includedServices.map(
                    (service) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: LocalizedText(
                        '• $service',
                        style: SafraTypography.body,
                      ),
                    ),
                  ),
                ],
                if (trip.excludedServices.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const LocalizedText(
                    'Not included',
                    style: SafraTypography.secondary,
                  ),
                  ...trip.excludedServices.map(
                    (service) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: LocalizedText(
                        '• $service',
                        style: SafraTypography.body,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (details.trip.scheduleDescription?.isNotEmpty == true ||
            details.trip.requirementsDescription?.isNotEmpty == true ||
            (trip?.scheduleDescription?.isNotEmpty ?? false) ||
            (trip?.requirementsDescription?.isNotEmpty ?? false)) ...[
          const SizedBox(height: 14),
          SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LocalizedText(
                  'Plan & requirements',
                  style: SafraTypography.sectionHeading,
                ),
                if ((details.trip.scheduleDescription ??
                            trip?.scheduleDescription)
                        ?.isNotEmpty ==
                    true) ...[
                  const SizedBox(height: 12),
                  LocalizedText('Schedule', style: SafraTypography.secondary),
                  LocalizedText(
                    details.trip.scheduleDescription ??
                        trip!.scheduleDescription!,
                    style: SafraTypography.body,
                  ),
                ],
                if ((details.trip.requirementsDescription ??
                            trip?.requirementsDescription)
                        ?.isNotEmpty ==
                    true) ...[
                  const SizedBox(height: 12),
                  LocalizedText(
                    'Requirements',
                    style: SafraTypography.secondary,
                  ),
                  LocalizedText(
                    details.trip.requirementsDescription ??
                        trip!.requirementsDescription!,
                    style: SafraTypography.body,
                  ),
                ],
              ],
            ),
          ),
        ],
        if (details.participants.isNotEmpty) ...[
          const SizedBox(height: 14),
          SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LocalizedText(
                  'Participants',
                  style: SafraTypography.sectionHeading,
                ),
                for (final participant in details.participants)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _DetailLine(
                      icon: participant.isPrimary
                          ? Icons.person
                          : Icons.person_outline,
                      text:
                          '${participant.fullName}${participant.isPrimary ? ' · Primary traveler' : ''}',
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (details.answers.isNotEmpty && details.form != null) ...[
          const SizedBox(height: 14),
          SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LocalizedText(
                  details.form!.title,
                  translate: false,
                  style: SafraTypography.sectionHeading,
                ),
                const SizedBox(height: 8),
                for (final answer in details.answers)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LocalizedText(
                          '${details.form!.fields.where((field) => field.id == answer.fieldId).map((field) => field.label).firstOrNull ?? translateUi(context, 'Question')}${answer.participantOrder == null ? '' : ' · Participant ${answer.participantOrder}'}',
                          style: SafraTypography.secondary,
                        ),
                        if (answer.value != null)
                          LocalizedText(
                            answer.value is List
                                ? (answer.value as List).join(', ')
                                : '${answer.value}',
                            translate: false,
                            style: SafraTypography.body,
                          ),
                        if (answer.fileIds.isNotEmpty)
                          LocalizedText(
                            '${answer.fileIds.length} attachment(s) submitted',
                            style: SafraTypography.caption,
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (details.statusHistory.isNotEmpty) ...[
          const SizedBox(height: 14),
          SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LocalizedText(
                  'Status history',
                  style: SafraTypography.sectionHeading,
                ),
                for (final event in details.statusHistory)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: _DetailLine(
                      icon: Icons.history_outlined,
                      text:
                          '${localizedStatus(context, event.toStatus)} · ${localizedDateTime(context, event.createdAt)}${event.reason == null ? '' : '\n${event.reason}'}',
                    ),
                  ),
              ],
            ),
          ),
        ],
        ExpansionTile(
          title: const LocalizedText('Booking reference'),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SelectableText(details.referenceCode),
            ),
          ],
        ),
        const SizedBox(height: 20),
        if (details.status == 'confirmed' && pricePerTraveler != null) ...[
          FilledButton.icon(
            icon: const Icon(Icons.payments_outlined),
            onPressed: () => context.push(
              PaymentRoutes.location(
                PaymentRoutes.method,
                PaymentFlowData(
                  reservationId: details.id,
                  tripId: details.trip.id,
                  tripTitle: details.trip.title,
                  reference: details.referenceCode,
                  totalDzd: pricePerTraveler * details.seatCount,
                  seats: details.seatCount,
                ),
              ),
            ),
            label: const LocalizedText('Preview payment options'),
          ),
          const SizedBox(height: 12),
        ],
        if (details.status == 'confirmed')
          OutlinedButton.icon(
            icon: const Icon(Icons.campaign_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TripAnnouncementsPage(tripId: details.trip.id),
              ),
            ),
            label: const LocalizedText('Trip announcements'),
          ),
        if (details.status == 'confirmed') const SizedBox(height: 12),
        if (const {'pending_review', 'waitlisted'}.contains(details.status) &&
            details.form != null &&
            details.formVersionId != null)
          OutlinedButton.icon(
            icon: const Icon(Icons.edit_outlined),
            onPressed:
                !ref.read(connectivityServiceProvider).canUseBackend ||
                    details.participants.length != details.seatCount
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => EditReservationPage(reservation: details),
                    ),
                  ),
            label: const LocalizedText('Edit request'),
          ),
        if (const {'pending_review', 'waitlisted'}.contains(details.status) &&
            details.form != null &&
            details.formVersionId != null)
          const SizedBox(height: 12),
        if (const {
          'pending_review',
          'waitlisted',
          'confirmed',
        }.contains(details.status))
          OutlinedButton.icon(
            icon: const Icon(Icons.cancel_outlined),
            onPressed: () async {
              final consent = await showWithdrawReservationDialog(
                context,
                confirmed: details.status == 'confirmed',
              );
              if (!consent || !context.mounted) return;
              try {
                await ref
                    .read(reservationsRepositoryProvider)
                    .withdraw(details.id);
                if (!context.mounted) return;
                ref.invalidate(reservationDetailsProvider(details.id));
                ref.invalidate(myReservationsProvider);
                ScaffoldMessenger.of(context).showSnackBar(
                  SafraFeedback.success('Reservation status updated'),
                );
              } catch (error) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SafraFeedback.error(
                      error is ApiException && error.code == 'OFFLINE_ACTION'
                          ? error.message
                          : 'Unable to change reservation status. Please try again.',
                    ),
                  );
                }
              }
            },
            label: LocalizedText(
              details.status == 'confirmed'
                  ? 'Request cancellation'
                  : 'Cancel request',
            ),
          ),
      ],
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 20, color: SafraColors.muted),
      const SizedBox(width: 12),
      Expanded(child: LocalizedText(text, style: SafraTypography.body)),
    ],
  );
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.startsAt});
  final DateTime startsAt;
  @override
  Widget build(BuildContext context) {
    final remaining = startsAt.difference(DateTime.now());
    if (remaining.isNegative) {
      return const LocalizedText(
        'Trip has started',
        style: SafraTypography.secondary,
      );
    }
    return LocalizedText(
      'Departure in ${remaining.inDays} days and ${remaining.inHours.remainder(24)} hours',
      style: SafraTypography.sectionHeading,
    );
  }
}
