import 'package:flutter/material.dart';

import '../profile/profile_avatar.dart';

import '../reviews/agency_reviews.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/session_gate.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../l10n/l10n.dart';
import '../../l10n/formatters.dart';
import '../../l10n/localized_text.dart';
import '../../providers/api_providers.dart';
import '../../providers/offline_cache_providers.dart';

class PublicAgencyTrip {
  const PublicAgencyTrip({
    required this.id,
    required this.title,
    required this.description,
    required this.departureCity,
    required this.departureLocation,
    required this.destinationCity,
    required this.destinationLocation,
    required this.startsAt,
    required this.endsAt,
    required this.pricePerPersonDzd,
    required this.capacity,
    this.coverUrl,
  });

  factory PublicAgencyTrip.fromJson(Map<String, dynamic> json) =>
      PublicAgencyTrip(
        id: json['id'] as String,
        title: json['title'] as String,
        description: json['description'] as String,
        departureCity: json['departure_city'] as String,
        departureLocation: json['departure_location'] as String,
        destinationCity: json['destination_city'] as String,
        destinationLocation: json['destination_location'] as String,
        startsAt: DateTime.parse(json['starts_at'] as String),
        endsAt: DateTime.parse(json['ends_at'] as String),
        pricePerPersonDzd: json['price_per_person_dzd'].toString(),
        capacity: (json['capacity'] as num).toInt(),
        coverUrl: json['cover_image_url'] as String?,
      );

  final String id;
  final String title;
  final String description;
  final String departureCity;
  final String departureLocation;
  final String destinationCity;
  final String destinationLocation;
  final DateTime startsAt;
  final DateTime endsAt;
  final String pricePerPersonDzd;
  final int capacity;
  final String? coverUrl;
}

class PublicAgencyProfile {
  const PublicAgencyProfile({
    required this.name,
    required this.verificationStatus,
    required this.previousTrips,
    required this.previousHasMore,
    required this.currentTrips,
    required this.currentHasMore,
    this.description,
    this.city,
    this.logoUrl,
    this.websiteUrl,
    this.facebookUrl,
    this.instagramUrl,
  });

  factory PublicAgencyProfile.fromJson(
    Map<String, dynamic> json,
  ) => PublicAgencyProfile(
    name: json['agency_name'] as String,
    verificationStatus: json['verification_status'] as String,
    description: json['description'] as String?,
    city: json['city'] as String?,
    logoUrl: json['logo_url'] as String?,
    websiteUrl: json['website_url'] as String?,
    facebookUrl: json['facebook_url'] as String?,
    instagramUrl: json['instagram_url'] as String?,
    previousTrips: (json['previous_trips'] as List<dynamic>)
        .map((item) => PublicAgencyTrip.fromJson(item as Map<String, dynamic>))
        .toList(),
    previousHasMore: json['previous_trips_has_more'] as bool,
    currentTrips: (json['current_trips'] as List<dynamic>)
        .map((item) => PublicAgencyTrip.fromJson(item as Map<String, dynamic>))
        .toList(),
    currentHasMore: json['current_trips_has_more'] as bool,
  );

  final String name;
  final String verificationStatus;
  final String? description;
  final String? city;
  final String? logoUrl;
  final String? websiteUrl;
  final String? facebookUrl;
  final String? instagramUrl;
  final List<PublicAgencyTrip> previousTrips;
  final bool previousHasMore;
  final List<PublicAgencyTrip> currentTrips;
  final bool currentHasMore;
}

final publicAgencyProfileProvider = FutureProvider.autoDispose
    .family<PublicAgencyProfile, (String, String?)>((ref, request) async {
      final dio = ref.watch(dioProvider);
      final account = ref.watch(offlineAccountProvider);
      ref.watch(cacheCollectionRevisionProvider('public_agency_profile'));
      final value = await ref
          .watch(offlineCacheProvider)
          .readThrough(
            collection: 'public_agency_profile',
            scopeKey: '${request.$1}/${request.$2 ?? ''}',
            isPublic: account == null,
            remote: () async => (await dio.get<Map<String, dynamic>>(
              '/agencies/${request.$1}/profile',
              queryParameters: {
                if (request.$2 != null) 'source_trip_id': request.$2,
              },
            )).data!,
            validate: (json) =>
                PublicAgencyProfile.fromJson(json as Map<String, dynamic>),
          );
      return PublicAgencyProfile.fromJson(value as Map<String, dynamic>);
    });

class PublicAgencyProfilePage extends ConsumerStatefulWidget {
  const PublicAgencyProfilePage({
    required this.agencyId,
    this.sourceTripId,
    super.key,
  });

  final String agencyId;
  final String? sourceTripId;

  @override
  ConsumerState<PublicAgencyProfilePage> createState() =>
      _PublicAgencyProfilePageState();
}

class _PublicAgencyProfilePageState
    extends ConsumerState<PublicAgencyProfilePage> {
  final List<PublicAgencyTrip> _morePreviousTrips = [];
  final List<PublicAgencyTrip> _moreCurrentTrips = [];
  bool _loadingPrevious = false;
  bool _loadingCurrent = false;
  bool _hasMorePrevious = false;
  bool _hasMoreCurrent = false;

  Future<void> _loadMore({
    required bool current,
    required int firstPageCount,
  }) async {
    if (current ? _loadingCurrent : _loadingPrevious) return;
    setState(() {
      if (current) {
        _loadingCurrent = true;
      } else {
        _loadingPrevious = true;
      }
    });
    try {
      final response = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>(
            '/agencies/${widget.agencyId}/profile',
            queryParameters: {
              if (widget.sourceTripId != null)
                'source_trip_id': widget.sourceTripId,
              current ? 'current_offset' : 'offset':
                  firstPageCount +
                  (current
                      ? _moreCurrentTrips.length
                      : _morePreviousTrips.length),
            },
          );
      final page = PublicAgencyProfile.fromJson(response.data!);
      if (!mounted) return;
      setState(() {
        if (current) {
          _moreCurrentTrips.addAll(page.currentTrips);
          _hasMoreCurrent = page.currentHasMore;
        } else {
          _morePreviousTrips.addAll(page.previousTrips);
          _hasMorePrevious = page.previousHasMore;
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.publicAgencyUnavailable)),
      );
    } finally {
      if (mounted) {
        setState(() {
          if (current) {
            _loadingCurrent = false;
          } else {
            _loadingPrevious = false;
          }
        });
      }
    }
  }

  Future<void> _open(String link) async {
    final uri = Uri.tryParse(link);
    if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          return;
        }
      } catch (_) {
        // The same feedback covers a missing browser and a rejected URL.
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.publicAgencyOpenFailed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final request = (widget.agencyId, widget.sourceTripId);
    final profile = ref.watch(publicAgencyProfileProvider(request));
    final canReport = ref.watch(offlineAccountProvider)?.role == 'traveler';
    return Scaffold(
      appBar: SafraPageAppBar(
        title: context.l10n.publicAgencyTitle,
        fallbackPath: '/guest',
      ),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.l10n.publicAgencyUnavailable),
              TextButton(
                onPressed: () =>
                    ref.invalidate(publicAgencyProfileProvider(request)),
                child: const LocalizedText('Retry'),
              ),
            ],
          ),
        ),
        data: (agency) {
          final previousTrips = [
            ...agency.previousTrips,
            ..._morePreviousTrips,
          ];
          final currentTrips = [...agency.currentTrips, ..._moreCurrentTrips];
          final hasMorePrevious = _morePreviousTrips.isEmpty
              ? agency.previousHasMore
              : _hasMorePrevious;
          final hasMoreCurrent = _moreCurrentTrips.isEmpty
              ? agency.currentHasMore
              : _hasMoreCurrent;
          return ListView(
            padding: const EdgeInsets.fromLTRB(
              SafraSpacing.screen,
              12,
              SafraSpacing.screen,
              32,
            ),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [SafraColors.sage, SafraColors.surface],
                  ),
                  border: Border.all(color: SafraColors.line),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ListingLogo(
                      radius: 28,
                      backgroundColor: SafraColors.surface,
                      url: agency.logoUrl,
                      child: Text(
                        agency.name.isEmpty
                            ? 'S'
                            : agency.name.characters.first.toUpperCase(),
                        style: SafraTypography.pageTitle.copyWith(
                          color: SafraColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(agency.name, style: SafraTypography.pageTitle),
                          if (agency.city?.isNotEmpty == true)
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 16,
                                  color: SafraColors.muted,
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    agency.city!,
                                    style: SafraTypography.secondary,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 100),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SafraStatusBadge(
                          agency.verificationStatus,
                          tone: SafraStatusTone.fromStatus(
                            agency.verificationStatus,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (agency.description?.isNotEmpty == true) ...[
                const SizedBox(height: 18),
                Text(
                  context.l10n.publicAgencyAbout,
                  style: SafraTypography.sectionHeading,
                ),
                const SizedBox(height: 8),
                SafraSurfaceCard(
                  child: Text(agency.description!, style: SafraTypography.body),
                ),
              ],
              if ([
                agency.websiteUrl,
                agency.facebookUrl,
                agency.instagramUrl,
              ].any((link) => link?.isNotEmpty == true)) ...[
                const SizedBox(height: 20),
                Text(
                  context.l10n.publicAgencySocial,
                  style: SafraTypography.sectionHeading,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (agency.websiteUrl?.isNotEmpty == true)
                      _LinkButton(
                        label: context.l10n.publicAgencyWebsite,
                        icon: const Icon(Icons.language_outlined, size: 18),
                        onPressed: () => _open(agency.websiteUrl!),
                      ),
                    if (agency.facebookUrl?.isNotEmpty == true)
                      _LinkButton(
                        label: 'Facebook',
                        icon: const FaIcon(
                          FontAwesomeIcons.facebookF,
                          size: 18,
                          color: Color(0xFF1877F2),
                        ),
                        onPressed: () => _open(agency.facebookUrl!),
                      ),
                    if (agency.instagramUrl?.isNotEmpty == true)
                      _LinkButton(
                        label: 'Instagram',
                        icon: const FaIcon(
                          FontAwesomeIcons.instagram,
                          size: 18,
                          color: Color(0xFFC13584),
                        ),
                        onPressed: () => _open(agency.instagramUrl!),
                      ),
                  ],
                ),
              ],
              AgencyReviewsCard(agencyId: widget.agencyId),
              if (currentTrips.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  context.l10n.publicAgencyCurrentTrips,
                  style: SafraTypography.sectionHeading,
                ),
                const SizedBox(height: 10),
                for (final trip in currentTrips) ...[
                  _AgencyTripCard(
                    trip: trip,
                    current: true,
                    onTap: () {
                      final state = ref.read(sessionGateProvider).state;
                      final path = switch (state) {
                        SessionState.agency =>
                          '/agency/shared-trips/${trip.id}',
                        SessionState.traveler =>
                          '/traveler/trip-details?trip_id=${trip.id}',
                        _ => '/guest/trips/${trip.id}',
                      };
                      context.push(path);
                    },
                  ),
                  const SizedBox(height: 12),
                ],
                if (hasMoreCurrent)
                  TextButton(
                    onPressed: _loadingCurrent
                        ? null
                        : () => _loadMore(
                            current: true,
                            firstPageCount: agency.currentTrips.length,
                          ),
                    child: Text(context.l10n.publicAgencyLoadMore),
                  ),
              ],
              if (previousTrips.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(
                  context.l10n.publicAgencyPreviousTrips,
                  style: SafraTypography.sectionHeading,
                ),
                const SizedBox(height: 10),
                for (final trip in previousTrips) ...[
                  _AgencyTripCard(trip: trip, current: false),
                  const SizedBox(height: 12),
                ],
                if (hasMorePrevious)
                  TextButton(
                    onPressed: _loadingPrevious
                        ? null
                        : () => _loadMore(
                            current: false,
                            firstPageCount: agency.previousTrips.length,
                          ),
                    child: Text(context.l10n.publicAgencyLoadMore),
                  ),
              ],
              if (canReport) ...[
                const SizedBox(height: 24),
                const Divider(),
                Center(
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: SafraColors.error,
                    ),
                    onPressed: () => context.push(
                      '/traveler/agencies/${widget.agencyId}/report',
                    ),
                    icon: const Icon(Icons.flag_outlined, size: 18),
                    label: Text(context.l10n.agencyReportAction),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final Widget icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) =>
      OutlinedButton.icon(onPressed: onPressed, icon: icon, label: Text(label));
}

class _AgencyTripCard extends StatelessWidget {
  const _AgencyTripCard({
    required this.trip,
    required this.current,
    this.onTap,
  });

  final PublicAgencyTrip trip;
  final bool current;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SafraSurfaceCard(
    padding: EdgeInsets.zero,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
          child: trip.coverUrl == null
              ? const _TripCoverFallback()
              : Image.network(
                  trip.coverUrl!,
                  height: 152,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const _TripCoverFallback(),
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(trip.title, style: SafraTypography.cardTitle),
              const SizedBox(height: 6),
              Text(
                trip.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: SafraTypography.secondary,
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              _TripInfoLine(
                icon: Icons.trip_origin,
                label: context.l10n.publicAgencyDeparture,
                value: '${trip.departureCity} · ${trip.departureLocation}',
              ),
              const SizedBox(height: 8),
              _TripInfoLine(
                icon: Icons.place_outlined,
                label: context.l10n.publicAgencyDestination,
                value: '${trip.destinationCity} · ${trip.destinationLocation}',
              ),
              const SizedBox(height: 8),
              _TripInfoLine(
                icon: Icons.calendar_month_outlined,
                label: context.l10n.publicAgencyDate,
                value: MaterialLocalizations.of(context)
                    .formatFullDate(trip.startsAt.toLocal()),
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.publicAgencyPricePerTraveler,
                          style: SafraTypography.caption,
                        ),
                        Text(
                          localizedDzd(context, trip.pricePerPersonDzd),
                          style: SafraTypography.cardTitle.copyWith(
                            color: SafraColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.people_outline,
                        size: 17,
                        color: SafraColors.muted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${localizedNumber(context, trip.capacity)} ${context.l10n.publicAgencyPlaces}',
                        style: SafraTypography.secondary,
                      ),
                    ],
                  ),
                ],
              ),
              if (current && onTap != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    onPressed: onTap,
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    label: Text(context.l10n.publicAgencyViewTrip),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _TripInfoLine extends StatelessWidget {
  const _TripInfoLine({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, size: 18, color: SafraColors.primary),
      const SizedBox(width: 9),
      Expanded(
        child: RichText(
          text: TextSpan(
            style: SafraTypography.secondary.copyWith(color: SafraColors.ink),
            children: [
              TextSpan(
                text: '$label  ',
                style: const TextStyle(color: SafraColors.muted),
              ),
              TextSpan(text: value),
            ],
          ),
        ),
      ),
    ],
  );
}

class _TripCoverFallback extends StatelessWidget {
  const _TripCoverFallback();

  @override
  Widget build(BuildContext context) => Container(
    height: 152,
    color: SafraColors.sage,
    alignment: Alignment.center,
    child: const Icon(
      Icons.landscape_outlined,
      color: SafraColors.primary,
      size: 42,
    ),
  );
}
