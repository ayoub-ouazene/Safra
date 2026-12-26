import 'package:flutter/material.dart';

import '../reviews/agency_reviews.dart';

import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/public_trip_cover.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../core/widgets/contact_actions.dart';
import '../../data/models/trip_models.dart';
import '../../data/models/trip_coordinates.dart';
import '../../l10n/formatters.dart';
import '../../l10n/l10n.dart';
import '../../l10n/localized_text.dart';
import 'trip_location_map.dart';

/// Display-only listing content shared by the traveler page and agency preview.
List<Widget> tripListingSections(
  BuildContext context,
  Trip trip, {
  Widget? afterDescription,
  bool cachePublicCover = true,
  bool showAgencyContact = false,
}) => [
  SafraSurfaceCard(
    padding: EdgeInsets.zero,
    child: ClipRRect(
      borderRadius: SafraShapes.cardRadius,
      child: _TripListingCover(
        tripId: trip.id,
        url: trip.media.where((item) => item.isCover).firstOrNull?.url,
        cachePublicCover: cachePublicCover,
      ),
    ),
  ),
  const SizedBox(height: 16),
  LocalizedText(trip.title, translate: false, style: SafraTypography.pageTitle),
  const SizedBox(height: 8),
  LocalizedText(
    trip.description,
    translate: false,
    style: SafraTypography.body,
  ),
  ?afterDescription,
  const SizedBox(height: 16),
  SafraSurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.uiRoute, style: SafraTypography.cardTitle),
        const SizedBox(height: 10),
        _RouteLocation(
          label: context.l10n.uiDeparture2,
          mapTitle: context.l10n.tripMapDeparture,
          description:
              '${trip.departureCity} · ${trip.departureLocation} (${trip.departureWilayaCode})',
          point: trip.departureCoordinates,
        ),
        const Divider(),
        _RouteLocation(
          label: context.l10n.uiDestination2,
          mapTitle: context.l10n.tripMapDestination,
          description:
              '${trip.destinationCity} · ${trip.destinationLocation} (${trip.destinationWilayaCode})',
          point: trip.destinationCoordinates,
        ),
      ],
    ),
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
      id: trip.agencyId,
      sourceTripId: trip.id,
      name: trip.agencyName!,
      logoUrl: trip.agencyLogoUrl,
      phone: showAgencyContact ? trip.agencyContactPhone : null,
    ),
  const SizedBox(height: 12),
  if (trip.agencyId case final id?) ...[
    AgencyReviewsCard(agencyId: id),
    const SizedBox(height: 12),
  ],
  if (trip.includedServices.isNotEmpty)
    _BulletCard(title: 'Included services', values: trip.includedServices),
  if (trip.excludedServices.isNotEmpty) ...[
    const SizedBox(height: 12),
    _BulletCard(title: 'Not included', values: trip.excludedServices),
  ],
  if (trip.scheduleDescription?.isNotEmpty == true) ...[
    const SizedBox(height: 12),
    _TextCard(title: 'Schedule', text: trip.scheduleDescription!),
  ],
  if (trip.requirementsDescription?.isNotEmpty == true) ...[
    const SizedBox(height: 12),
    _TextCard(title: 'Requirements', text: trip.requirementsDescription!),
  ],
];

List<Widget> tripBookingSummary(BuildContext context, Trip trip) => [
  LocalizedText(
    localizedDzd(context, trip.pricePerPersonDzd),
    style: SafraTypography.sectionHeading.copyWith(color: SafraColors.primary),
  ),
  const SizedBox(height: 4),
  LocalizedText(
    trip.allowCompanions
        ? 'Up to ${trip.maxParticipantsPerReservation} participants per request'
        : 'Individual reservations only',
    style: SafraTypography.secondary,
  ),
];

class _RouteLocation extends StatelessWidget {
  const _RouteLocation({
    required this.label,
    required this.mapTitle,
    required this.description,
    required this.point,
  });

  final String label;
  final String mapTitle;
  final String description;
  final TripCoordinates? point;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final location = point;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: SafraTypography.caption),
        Text(description, style: SafraTypography.body),
        if (location != null) ...[
          const SizedBox(height: 4),
          Text(l10n.tripMapProvided, style: SafraTypography.secondary),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) =>
                        TripLocationMap(title: mapTitle, point: location),
                  ),
                ),
                icon: const Icon(Icons.map_outlined),
                label: Text(l10n.tripMapView),
              ),
              TextButton.icon(
                onPressed: () =>
                    openTripLocationLink(context, tripDirectionsUri(location)),
                icon: const Icon(Icons.directions_outlined),
                label: Text(l10n.tripMapDirections),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _TripListingCover extends StatelessWidget {
  const _TripListingCover({
    required this.tripId,
    required this.url,
    required this.cachePublicCover,
  });

  final String tripId;
  final String? url;
  final bool cachePublicCover;

  @override
  Widget build(BuildContext context) {
    const placeholder = _TripImagePlaceholder();
    if (cachePublicCover) {
      return PublicTripCover(
        tripId: tripId,
        url: url,
        placeholder: placeholder,
        height: 220,
        width: double.infinity,
      );
    }
    final imageUrl = url;
    if (imageUrl == null || imageUrl.isEmpty) return placeholder;
    return Image.network(
      imageUrl,
      height: 220,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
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
  const _AgencyCard({
    this.id,
    this.sourceTripId,
    required this.name,
    this.logoUrl,
    this.phone,
  });
  final String? id;
  final String? sourceTripId;
  final String name;
  final String? logoUrl;
  final String? phone;
  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          button: id != null,
          label: id == null ? null : context.l10n.publicAgencyViewProfile,
          child: InkWell(
            onTap: id == null
                ? null
                : () => context.push(
                    Uri(
                      path: '/agencies/$id',
                      queryParameters: {'from_trip': ?sourceTripId},
                    ).toString(),
                  ),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: SafraColors.sage,
                    foregroundImage: logoUrl == null
                        ? null
                        : NetworkImage(logoUrl!),
                    onForegroundImageError: logoUrl == null ? null : (_, _) {},
                    child: Text(
                      name.isEmpty ? 'S' : name.substring(0, 1).toUpperCase(),
                      style: SafraTypography.cardTitle.copyWith(
                        color: SafraColors.primary,
                      ),
                    ),
                  ),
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
                        Text(
                          context.l10n.publicAgencyViewProfile,
                          style: SafraTypography.caption.copyWith(
                            color: SafraColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (id != null) ...[
                    const SizedBox(width: 6),
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.chevron_left
                          : Icons.chevron_right,
                      color: SafraColors.primary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (contactPhoneE164(phone) != null) ...[
          const SizedBox(height: 10),
          ContactActions(phone: phone),
        ],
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
