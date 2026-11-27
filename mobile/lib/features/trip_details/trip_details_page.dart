import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_shapes.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_status_badge.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../providers/trip_providers.dart';
import '../booking_form/registration_form_page.dart';

class TripDetailsPage extends StatelessWidget {
  const TripDetailsPage({super.key, this.tripId});

  final String? tripId;

  @override
  Widget build(BuildContext context) =>
      ProviderScope(child: _TripDetailsContent(tripId: tripId));
}

class _TripDetailsContent extends ConsumerWidget {
  const _TripDetailsContent({required this.tripId});

  final String? tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remoteTrip = tripId == null
        ? null
        : ref.watch(tripDetailsProvider(tripId!)).value;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          12,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Trip Details', showBack: true),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: SafraShapes.cardRadius,
            child: Stack(
              children: [
                Image.asset(
                  'assets/images/trips/trip1.jpg',
                  height: 210,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
                Positioned(
                  left: 12,
                  top: 12,
                  child: SafraStatusBadge(
                    remoteTrip?.categoryCode ?? 'Sahara Expedition',
                  ),
                ),
                Positioned(
                  right: 12,
                  bottom: 12,
                  child: SafraStatusBadge(
                    remoteTrip == null ? '6 places left' : 'Available',
                    tone: SafraStatusTone.positive,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            remoteTrip?.title ?? 'Timimoun Red Oasis & Desert Trek',
            style: SafraTypography.pageTitle,
          ),
          const SizedBox(height: 6),
          Text(
            remoteTrip == null
                ? 'Algiers to Adrar · 14–16 November 2026'
                : '${remoteTrip.departureCity} to ${remoteTrip.destinationCity} · ${remoteTrip.durationDays} days',
            style: SafraTypography.secondary,
          ),
          const SizedBox(height: 14),
          _AgencyCard(
            agencyName: remoteTrip == null ? 'Nomad Algeria' : 'Travel agency',
          ),
          const SizedBox(height: 14),
          const Text(
            'Included Services',
            style: SafraTypography.sectionHeading,
          ),
          const SizedBox(height: 8),
          Text(
            remoteTrip == null
                ? '✓ Transport: Round-trip AC coach from Algiers\n✓ Accommodation: Traditional guesthouse & desert camp\n✓ Meals: Full board (traditional Algerian breakfast, lunch, dinner)\n✓ Guided visits: Old Ksar, palm groves, and sand dunes'
                : remoteTrip.includedServices
                      .map((service) => '✓ $service')
                      .join('\n'),
            style: SafraTypography.body,
          ),
          const SizedBox(height: 14),
          const Text('Trip Schedule', style: SafraTypography.sectionHeading),
          const SizedBox(height: 8),
          Text(
            remoteTrip?.scheduleDescription ?? '• Day 1: Algiers departure at 06:00, arrival and welcome\n• Day 2: Dune excursions, 4×4 tour, and stargazing dinner\n• Day 3: Ksar cultural visit, local crafts market, and return',
            style: SafraTypography.body,
          ),
          if (remoteTrip?.requirementsDescription != null) ...[
            const SizedBox(height: 14),
            const Text('Requirements', style: SafraTypography.sectionHeading),
            const SizedBox(height: 8),
            Text(
              remoteTrip!.requirementsDescription!,
              style: SafraTypography.body,
            ),
          ],
          const SizedBox(height: 14),
          _RequestCard(
            price: remoteTrip?.pricePerPersonDzd ?? '18,500',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => RegistrationFormPage(tripId: tripId),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AgencyCard extends StatelessWidget {
  const _AgencyCard({required this.agencyName});

  final String agencyName;

  @override
  Widget build(BuildContext context) {
    return SafraSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_outlined,
                color: SafraColors.primary,
                size: 18,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Organized by $agencyName',
                  style: SafraTypography.cardTitle,
                ),
              ),
            ],
          ),
          SizedBox(height: 6),
          Text(
            'Verified domestic agency · 34 completed trips',
            style: SafraTypography.secondary,
          ),
        ],
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.onPressed, required this.price});

  final VoidCallback onPressed;
  final String price;

  @override
  Widget build(BuildContext context) {
    return SafraSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('$price DZD', style: SafraTypography.sectionHeading),
          const SizedBox(height: 2),
          const Text('Per traveler · No fees', style: SafraTypography.caption),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: onPressed,
            child: const Text('Request Place'),
          ),
        ],
      ),
    );
  }
}
