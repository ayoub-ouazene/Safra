import '../../l10n/localized_text.dart';
import '../../l10n/l10n.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../data/models/reservation_models.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../core/network/connectivity_service.dart';
import '../../providers/trip_providers.dart';
import '../../providers/reservation_providers.dart';
import '../../providers/offline_cache_providers.dart';
import '../../core/widgets/last_synced_label.dart';
import '../../app/startup_splash.dart';
import '../reservations/reservation_details_page.dart';
import '../booking_form/registration_form_page.dart';
import 'trip_listing_sections.dart';
import 'trip_sharing.dart';

class TripDetailsPage extends StatelessWidget {
  const TripDetailsPage({super.key, required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context) => _TripDetailsContent(tripId: tripId);
}

class _TripDetailsContent extends ConsumerWidget {
  const _TripDetailsContent({required this.tripId});
  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connection = ref.read(connectivityServiceProvider);
    final tripState = ref.watch(tripDetailsProvider(tripId));
    if (tripState.valueOrNull != null || !tripState.isLoading) {
      markStartupContentReady(
        ref,
        context,
        routePath: '/traveler/trip-details',
      );
    }
    final reservations = ref.watch(myReservationsProvider);
    final existing = reservations.valueOrNull
        ?.where(
          (item) =>
              item.tripId == tripId &&
              activeReservationStatuses.contains(item.status),
        )
        .firstOrNull;
    return Scaffold(
      appBar: const SafraPageAppBar(
        title: 'Details',
        fallbackPath: '/traveler',
      ),
      body: tripState.when(
        skipLoadingOnRefresh: true,
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => error is OfflineCacheMiss
            ? _MessageState(
                title: "You're offline",
                message: error.toString(),
                onRetry: () => ref.invalidate(tripDetailsProvider(tripId)),
              )
            : _MessageState(
                title: 'Trip details unavailable',
                message: 'Please check your connection and try again.',
                onRetry: () => ref.invalidate(tripDetailsProvider(tripId)),
              ),
        data: (trip) {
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
              ...tripListingSections(
                context,
                trip,
                showAgencyContact: true,
                afterDescription: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (trip.status == 'published' &&
                        trip.startsAt.isAfter(DateTime.now())) ...[
                      const SizedBox(height: 18),
                      Center(
                        child: OutlinedButton.icon(
                          onPressed: () =>
                              shareTrip(context, trip.id, trip.title),
                          icon: const Icon(Icons.ios_share_outlined, size: 19),
                          label: Text(context.l10n.tripShareTitle),
                        ),
                      ),
                    ],
                    ListenableBuilder(
                      listenable: connection,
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
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SafraSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...tripBookingSummary(context, trip),
                    const SizedBox(height: 12),
                    if (existing != null)
                      ElevatedButton.icon(
                        icon: const Icon(Icons.bookmark_added_outlined),
                        onPressed: () => Navigator.of(context).push(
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
                        listenable: connection,
                        builder: (context, _) => ElevatedButton(
                          onPressed:
                              trip.status == 'published' &&
                                  trip.startsAt.isAfter(DateTime.now()) &&
                                  (trip.availableSeats ?? 0) > 0 &&
                                  connection.canUseBackend
                              ? () {
                                  final returnRoute = ModalRoute.of(context);
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => RegistrationFormPage(
                                        tripId: trip.id,
                                        trip: trip,
                                        returnRoute: returnRoute,
                                      ),
                                    ),
                                  );
                                }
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
