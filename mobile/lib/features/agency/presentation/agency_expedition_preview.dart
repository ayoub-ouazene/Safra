import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/safra_spacing.dart';
import '../../../core/widgets/feedback/async_state_widgets.dart';
import '../../../data/models/trip_models.dart';
import '../../../l10n/l10n.dart';
import '../../trip_details/trip_listing_sections.dart';
import '../agency_models.dart';
import '../agency_provider.dart';
import 'agency_design.dart';
import 'agency_editor_exit.dart';
import 'agency_widgets.dart';

class AgencyExpeditionPreviewPage extends ConsumerWidget {
  const AgencyExpeditionPreviewPage({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(agencyTripProvider(tripId));
    return Scaffold(
      appBar: AgencyTopBar(
        title: 'Preview public listing',
        onBack: () => leaveAgencyTripChild(context, '/agency/trips/$tripId'),
      ),
      bottomNavigationBar: const AgencyBottomBar(currentIndex: 1),
      body: loaded.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Padding(
          padding: const EdgeInsets.all(SafraSpacing.screen),
          child: SafraErrorCard(
            message: error.toString(),
            onRetry: () => ref.invalidate(agencyTripsProvider),
          ),
        ),
        data: (trip) => AgencyExpeditionListing(trip: trip),
      ),
    );
  }
}

class AgencyExpeditionListing extends ConsumerWidget {
  const AgencyExpeditionListing({
    required this.trip,
    this.showLogistics = false,
    this.coverAction,
    super.key,
  });

  final AgencyTrip trip;
  final bool showLogistics;
  final Widget? coverAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final cover = ref.watch(agencyCoverProvider(trip.id));
    final profile = ref.watch(agencyProfileProvider).valueOrNull;
    final published = trip.status == 'published';
    final reservations = published
        ? ref
              .watch(
                agencyReservationsProvider(AgencyReservationQuery(trip.id)),
              )
              .valueOrNull
        : null;
    final available = switch (trip.status) {
      'draft' => trip.capacity,
      'published' when reservations != null =>
        (trip.capacity - reservations.occupiedSeats).clamp(0, trip.capacity),
      _ => null,
    };
    final savedCover = cover.valueOrNull;
    final listing = Trip(
      id: trip.id,
      title: trip.title,
      description: trip.description,
      categoryCode: trip.categoryCode,
      departureWilayaCode: trip.departureWilayaCode,
      departureCity: trip.departureCity,
      departureLocation: trip.departureLocation,
      destinationWilayaCode: trip.destinationWilayaCode,
      destinationCity: trip.destinationCity,
      destinationLocation: trip.destinationLocation,
      startsAt: trip.startsAt,
      endsAt: trip.endsAt,
      durationDays: trip.durationDays,
      pricePerPersonDzd: trip.price,
      capacity: trip.capacity,
      allowCompanions: trip.allowCompanions,
      maxParticipantsPerReservation: trip.maxParticipantsPerReservation,
      includedServices: trip.includedServices,
      excludedServices: trip.excludedServices,
      scheduleDescription: trip.scheduleDescription,
      requirementsDescription: trip.requirementsDescription,
      status: trip.status,
      publishedAt: trip.publishedAt,
      agencyName: profile?.name,
      agencyVerificationStatus: profile?.verificationStatus,
      availableSeats: available,
      media: [
        if (savedCover != null)
          TripMediaItem(
            fileId: savedCover.fileId,
            url: savedCover.url,
            isCover: true,
          ),
      ],
    );
    return ListView(
      padding: const EdgeInsets.all(SafraSpacing.screen),
      children: [
        AgencyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AgencyStatusBadge(status: trip.status),
              const SizedBox(height: SafraSpacing.sm),
              Text(
                showLogistics
                    ? l10n.expeditionReadOnlyLogistics
                    : trip.status == 'draft'
                    ? l10n.expeditionDraftPreview
                    : l10n.expeditionListingPreview,
              ),
              if (showLogistics) ...[
                const SizedBox(height: SafraSpacing.sm),
                Text(l10n.expeditionCapacity(trip.capacity)),
              ],
              if (coverAction case final action?) ...[
                const SizedBox(height: SafraSpacing.sm),
                action,
              ],
            ],
          ),
        ),
        const SizedBox(height: SafraSpacing.lg),
        if (cover.hasError)
          SafraErrorCard(
            message: l10n.expeditionCoverUnavailable,
            onRetry: () => ref.invalidate(agencyCoverProvider(trip.id)),
          ),
        ...tripListingSections(context, listing, cachePublicCover: false),
        const SizedBox(height: SafraSpacing.lg),
        AgencyCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: tripBookingSummary(context, listing),
          ),
        ),
      ],
    );
  }
}
