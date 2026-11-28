import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../data/models/reservation_models.dart';
import '../../providers/api_providers.dart';
import '../../providers/reservation_detail_providers.dart';
import '../../providers/reservation_providers.dart';
import '../../providers/trip_providers.dart';
import '../announcements/trip_announcements_page.dart';
import '../trip_details/trip_details_page.dart';
import 'withdraw_reservation_dialog.dart';
import 'edit_reservation_page.dart';

class ReservationDetailsPage extends ConsumerWidget {
  const ReservationDetailsPage({super.key, required this.reservationId});
  final String reservationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(reservationDetailsProvider(reservationId));
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            SafraSpacing.screen,
            12,
            SafraSpacing.screen,
            24,
          ),
          children: [
            const SafraPageHeader(title: 'Reservation Details', showBack: true),
            const SizedBox(height: 16),
            state.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (_, _) => Column(
                children: [
                  const Text(
                    'Unable to load this reservation. Please sign in or retry.',
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(
                      reservationDetailsProvider(reservationId),
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
              data: (details) => details == null
                  ? const Text('Reservation not found.')
                  : _ReservationContent(details: details),
            ),
          ],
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
    final tripState = ref.watch(tripDetailsProvider(details.trip.id));
    final trip = tripState.valueOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SafraSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(details.trip.title, style: SafraTypography.sectionHeading),
              const SizedBox(height: 8),
              Text(
                'Reference: ${details.referenceCode}',
                style: SafraTypography.secondary,
              ),
              Text(
                'Status: ${details.status.replaceAll('_', ' ')}',
                style: SafraTypography.body,
              ),
              Text(
                '${details.seatCount} traveler${details.seatCount == 1 ? '' : 's'} · ${details.nextAction}',
                style: SafraTypography.body,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SafraSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your trip', style: SafraTypography.sectionHeading),
              const SizedBox(height: 8),
              if (details.trip.agencyName?.isNotEmpty == true)
                Text(
                  'Agency: ${details.trip.agencyName}',
                  style: SafraTypography.body,
                ),
              if (details.trip.description?.isNotEmpty == true)
                Text(details.trip.description!, style: SafraTypography.body),
              if (details.trip.departureLocation?.isNotEmpty == true)
                Text(
                  'Meeting point: ${details.trip.departureCity} · ${details.trip.departureLocation}',
                  style: SafraTypography.body,
                ),
              Text(
                'Destination: ${details.trip.destinationCity}${details.trip.destinationLocation == null ? '' : ' · ${details.trip.destinationLocation}'}',
                style: SafraTypography.body,
              ),
              if (details.trip.pricePerPersonDzd != null)
                Text(
                  'Price per traveler: ${details.trip.pricePerPersonDzd} DZD',
                  style: SafraTypography.body,
                ),
              Text(
                'Starts: ${details.trip.startsAt.toLocal()}',
                style: SafraTypography.body,
              ),
              Text(
                'Ends: ${details.trip.endsAt.toLocal()}',
                style: SafraTypography.body,
              ),
              if (details.status == 'confirmed')
                _Countdown(startsAt: details.trip.startsAt),
              if (details.trip.scheduleDescription?.isNotEmpty == true)
                Text(
                  'Schedule: ${details.trip.scheduleDescription}',
                  style: SafraTypography.body,
                ),
              if (details.trip.requirementsDescription?.isNotEmpty == true)
                Text(
                  'Requirements: ${details.trip.requirementsDescription}',
                  style: SafraTypography.body,
                ),
              if (trip != null && details.trip.departureLocation == null) ...[
                Text(
                  'Meeting point: ${trip.departureCity} · ${trip.departureLocation}',
                  style: SafraTypography.body,
                ),
                Text(
                  'Destination meeting area: ${trip.destinationCity} · ${trip.destinationLocation}',
                  style: SafraTypography.body,
                ),
                if (trip.scheduleDescription?.isNotEmpty == true)
                  Text(
                    'Schedule: ${trip.scheduleDescription}',
                    style: SafraTypography.body,
                  ),
                if (trip.requirementsDescription?.isNotEmpty == true)
                  Text(
                    'Requirements: ${trip.requirementsDescription}',
                    style: SafraTypography.body,
                  ),
              ] else if (details.trip.departureLocation == null &&
                  tripState.isLoading)
                const LinearProgressIndicator()
              else if (details.trip.departureLocation == null &&
                  tripState.hasError)
                const Text(
                  'Current trip details unavailable; reservation details above are still available.',
                ),
            ],
          ),
        ),
        if (details.participants.isNotEmpty) ...[
          const SizedBox(height: 14),
          SafraSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Participants',
                  style: SafraTypography.sectionHeading,
                ),
                for (final participant in details.participants)
                  Text(
                    '${participant.fullName}${participant.isPrimary ? ' · Primary traveler' : ''}',
                    style: SafraTypography.body,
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
                Text(
                  details.form!.title,
                  style: SafraTypography.sectionHeading,
                ),
                const SizedBox(height: 8),
                for (final answer in details.answers)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${details.form!.fields.where((field) => field.id == answer.fieldId).map((field) => field.label).firstOrNull ?? 'Question'}${answer.participantOrder == null ? '' : ' · Participant ${answer.participantOrder}'}',
                          style: SafraTypography.secondary,
                        ),
                        if (answer.value != null)
                          Text(
                            answer.value is List
                                ? (answer.value as List).join(', ')
                                : '${answer.value}',
                            style: SafraTypography.body,
                          ),
                        if (answer.fileIds.isNotEmpty)
                          Text(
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
                const Text(
                  'Status history',
                  style: SafraTypography.sectionHeading,
                ),
                for (final event in details.statusHistory)
                  Text(
                    '${event.toStatus.replaceAll('_', ' ')} · ${event.createdAt.toLocal()}${event.reason == null ? '' : '\n${event.reason}'}',
                    style: SafraTypography.body,
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 16),
        OutlinedButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => TripDetailsPage(tripId: details.trip.id),
            ),
          ),
          child: const Text('See full trip details'),
        ),
        if (details.status == 'confirmed')
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => TripAnnouncementsPage(tripId: details.trip.id),
              ),
            ),
            child: const Text('Trip announcements'),
          ),
        if (const {'pending_review', 'waitlisted'}.contains(details.status) &&
            details.form != null &&
            details.formVersionId != null)
          OutlinedButton.icon(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => EditReservationPage(reservation: details),
              ),
            ),
            label: const Text('Edit request'),
          ),
        if (const {
          'pending_review',
          'waitlisted',
          'confirmed',
        }.contains(details.status))
          ElevatedButton(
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
                ref.invalidate(reservationDetailsProvider(details.id));
                ref.invalidate(myReservationsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Reservation status updated')),
                  );
                }
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Unable to change reservation status. Please try again.',
                      ),
                    ),
                  );
                }
              }
            },
            child: Text(
              details.status == 'confirmed'
                  ? 'Request cancellation'
                  : 'Cancel request',
            ),
          ),
      ],
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.startsAt});
  final DateTime startsAt;
  @override
  Widget build(BuildContext context) {
    final remaining = startsAt.difference(DateTime.now());
    if (remaining.isNegative) {
      return const Text('Trip has started', style: SafraTypography.secondary);
    }
    return Text(
      'Departure in ${remaining.inDays} days and ${remaining.inHours.remainder(24)} hours',
      style: SafraTypography.sectionHeading,
    );
  }
}
