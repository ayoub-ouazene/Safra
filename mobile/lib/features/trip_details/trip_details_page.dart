import '../../l10n/localized_text.dart';
import '../../l10n/formatters.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/trips_repository.dart';
import 'trip_details_cubit.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/network/connectivity_service.dart';
import '../../providers/reservation_providers.dart';
import '../../providers/offline_cache_providers.dart';
import '../../core/widgets/last_synced_label.dart';
import '../reservations/reservation_details_page.dart';
import '../booking_form/registration_form_page.dart';

class TripDetailsPage extends StatelessWidget {
  const TripDetailsPage({super.key, required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        TripDetailsCubit(context.read<TripsRepository>())..load(tripId),
    child: _TripDetailsContent(tripId: tripId),
  );
}

class _TripDetailsContent extends ConsumerWidget {
  const _TripDetailsContent({required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connection = ref.read(connectivityServiceProvider);
    final tripState = context.watch<TripDetailsCubit>().state;
    final reservations = ref.watch(myReservationsProvider);
    final matching = reservations.valueOrNull
        ?.where(
          (item) =>
              item.tripId == tripId &&
              !const {
                'cancelled_by_traveler',
                'cancelled_by_agency',
                'rejected',
              }.contains(item.status),
        )
        .toList(growable: false);
    final existing = matching == null || matching.isEmpty
        ? null
        : matching.first;
    return Scaffold(
      appBar: const SafraPageAppBar(
        title: 'Details',
        fallbackPath: '/traveler',
      ),
      body: switch (tripState.status) {
        TripDetailsStatus.loading => const Center(
          child: CircularProgressIndicator(),
        ),
        TripDetailsStatus.failed =>
          tripState.error is OfflineCacheMiss
              ? _MessageState(
                  title: "You're offline",
                  message: tripState.error.toString(),
                  onRetry: () => context.read<TripDetailsCubit>().load(tripId),
                )
              : _MessageState(
                  title: 'Trip details unavailable',
                  message: 'Please check your connection and try again.',
                  onRetry: () => context.read<TripDetailsCubit>().load(tripId),
                ),
        TripDetailsStatus.loaded => Builder(
          builder: (context) {
            final trip = tripState.trip;
            if (trip == null) {
              return const _MessageState(
                title: 'Trip not found',
                message: 'This trip is not currently available.',
              );
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                SafraSpacing.screen,
                12,
                SafraSpacing.screen,
                24,
              ),
              children: [
                LastSyncedLabel(
                  scope: CacheScopeKey(
                    'public_trip_detail',
                    tripId,
                    isPublic: true,
                  ),
                ),
                const SizedBox(height: 12),
                SafraSurfaceCard(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: SafraShapes.cardRadius,
                    child: trip.media.where((item) => item.isCover).isNotEmpty
                        ? Image.network(
                            trip.media.firstWhere((item) => item.isCover).url,
                            height: 220,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                const _TripImagePlaceholder(),
                          )
                        : const _TripImagePlaceholder(),
                  ),
                ),
                const SizedBox(height: 16),
                LocalizedText(
                  trip.title,
                  translate: false,
                  style: SafraTypography.pageTitle,
                ),
                const SizedBox(height: 8),
                LocalizedText(
                  trip.description,
                  translate: false,
                  style: SafraTypography.body,
                ),
                ListenableBuilder(
                  listenable: connection.refreshListenable,
                  builder: (context, _) => !connection.showingSavedData
                      ? const SizedBox.shrink()
                      : const Padding(
                          padding: EdgeInsets.only(top: 8),
                          child: LocalizedText(
                            'Saved trip details. Places and prices may have changed. Connect before requesting a place.',
                            style: SafraTypography.caption,
                          ),
                        ),
                ),
                const SizedBox(height: 16),
                _InfoCard(
                  title: 'Route',
                  rows: [
                    (
                      'Departure',
                      '${trip.departureCity} · ${trip.departureLocation} (${trip.departureWilayaCode})',
                    ),
                    (
                      'Destination',
                      '${trip.destinationCity} · ${trip.destinationLocation} (${trip.destinationWilayaCode})',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                _InfoCard(
                  title: 'Dates, price & availability',
                  rows: [
                    ('Starts', localizedDateTime(context, trip.startsAt)),
                    ('Ends', localizedDateTime(context, trip.endsAt)),
                    ('Duration', '${trip.durationDays} days'),
                    ('Price', '${trip.pricePerPersonDzd} DZD / traveler'),
                    (
                      'Places',
                      trip.availableSeats == null
                          ? 'Unavailable'
                          : '${trip.availableSeats} of ${trip.capacity} available',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (trip.agencyName != null)
                  _AgencyCard(
                    name: trip.agencyName!,
                    verificationStatus:
                        trip.agencyVerificationStatus ?? 'unverified',
                  ),
                const SizedBox(height: 12),
                if (trip.includedServices.isNotEmpty)
                  _BulletCard(
                    title: 'Included services',
                    values: trip.includedServices,
                  ),
                if (trip.excludedServices.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _BulletCard(
                    title: 'Not included',
                    values: trip.excludedServices,
                  ),
                ],
                if (trip.scheduleDescription?.isNotEmpty == true) ...[
                  const SizedBox(height: 12),
                  _TextCard(title: 'Schedule', text: trip.scheduleDescription!),
                ],
                if (trip.requirementsDescription?.isNotEmpty == true) ...[
                  const SizedBox(height: 12),
                  _TextCard(
                    title: 'Requirements',
                    text: trip.requirementsDescription!,
                  ),
                ],
                const SizedBox(height: 16),
                SafraSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LocalizedText(
                        localizedDzd(context, trip.pricePerPersonDzd),
                        style: SafraTypography.sectionHeading.copyWith(
                          color: SafraColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      LocalizedText(
                        trip.allowCompanions
                            ? 'Up to ${trip.maxParticipantsPerReservation} participants per request'
                            : 'Individual reservations only',
                        style: SafraTypography.secondary,
                      ),
                      const SizedBox(height: 12),
                      if (existing != null)
                        ElevatedButton.icon(
                          icon: const Icon(Icons.bookmark_added_outlined),
                          onPressed: () =>
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => ReservationDetailsPage(
                                    reservationId: existing.id,
                                  ),
                                ),
                              ),
                          label: LocalizedText(
                            'View your ${existing.status.replaceAll('_', ' ')} reservation',
                          ),
                        )
                      else if (reservations.isLoading &&
                          reservations.valueOrNull == null)
                        const Center(child: CircularProgressIndicator())
                      else if (reservations.hasError)
                        Column(
                          children: [
                            const LocalizedText(
                              'Unable to load reservations. Check your connection and retry.',
                            ),
                            TextButton(
                              onPressed: () =>
                                  ref.invalidate(myReservationsProvider),
                              child: const LocalizedText(
                                'Retry reservation check',
                              ),
                            ),
                          ],
                        )
                      else
                        ListenableBuilder(
                          listenable: connection.refreshListenable,
                          builder: (context, _) => ElevatedButton(
                            onPressed:
                                trip.status == 'published' &&
                                    (trip.availableSeats ?? 0) > 0 &&
                                    connection.canUseBackend
                                ? () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => RegistrationFormPage(
                                        tripId: trip.id,
                                        trip: trip,
                                      ),
                                    ),
                                  )
                                : null,
                            child: const LocalizedText('Request a place'),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      },
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.title,
    required this.message,
    this.onRetry,
  });
  final String title;
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LocalizedText(title, style: SafraTypography.sectionHeading),
          const SizedBox(height: 8),
          LocalizedText(
            message,
            textAlign: TextAlign.center,
            style: SafraTypography.secondary,
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: const LocalizedText('Retry'),
            ),
          ],
        ],
      ),
    ),
  );
}

class _TripImagePlaceholder extends StatelessWidget {
  const _TripImagePlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    height: 220,
    width: double.infinity,
    color: SafraColors.background,
    alignment: Alignment.center,
    child: const Icon(
      Icons.landscape_outlined,
      size: 56,
      color: SafraColors.terracotta,
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.rows});
  final String title;
  final List<(String, String)> rows;
  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(title, style: SafraTypography.cardTitle),
        const SizedBox(height: 10),
        ...rows.map(
          (row) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 92,
                  child: LocalizedText(row.$1, style: SafraTypography.caption),
                ),
                Expanded(
                  child: LocalizedText(row.$2, style: SafraTypography.body),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _AgencyCard extends StatelessWidget {
  const _AgencyCard({required this.name, required this.verificationStatus});
  final String name;
  final String verificationStatus;
  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    child: Row(
      children: [
        const Icon(Icons.business_outlined, color: SafraColors.muted),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LocalizedText(
                name,
                translate: false,
                style: SafraTypography.cardTitle,
              ),
              LocalizedText(
                'Agency status: $verificationStatus',
                style: SafraTypography.secondary,
              ),
            ],
          ),
        ),
        SafraStatusBadge(
          verificationStatus,
          tone: SafraStatusTone.fromStatus(verificationStatus),
        ),
      ],
    ),
  );
}

class _BulletCard extends StatelessWidget {
  const _BulletCard({required this.title, required this.values});
  final String title;
  final List<String> values;
  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(title, style: SafraTypography.cardTitle),
        const SizedBox(height: 8),
        ...values.map(
          (value) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const LocalizedText('• '),
                Expanded(
                  child: LocalizedText(value, style: SafraTypography.body),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _TextCard extends StatelessWidget {
  const _TextCard({required this.title, required this.text});
  final String title;
  final String text;
  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(title, style: SafraTypography.cardTitle),
        const SizedBox(height: 8),
        LocalizedText(text, style: SafraTypography.body),
      ],
    ),
  );
}
