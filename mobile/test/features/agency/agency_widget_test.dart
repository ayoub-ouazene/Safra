import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/features/agency/agency_models.dart';
import 'package:mobile/features/agency/agency_provider.dart';
import 'package:mobile/features/agency/presentation/agency_design.dart';
import 'package:mobile/features/agency/presentation/agency_forms.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/features/agency/presentation/agency_widgets.dart';

void main() {
  testWidgets('uses Trips in the Agency bottom navigation', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AgencyBottomBar(currentIndex: 1))),
    );

    expect(find.text('Trips'), findsOneWidget);
    expect(find.text('Expedition'), findsNothing);
  });

  testWidgets('renders the agency name in the dashboard greeting', (
    tester,
  ) async {
    final profile = AgencyProfile(
      id: 'agency-1',
      name: 'Nomad Algeria',
      phone: '+213550000000',
      verificationStatus: 'unverified',
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agencyProfileProvider.overrideWith((ref) async => profile),
          agencyTripsProvider.overrideWith((ref) async => const []),
          agencyRecentReservationsProvider.overrideWith(
            (ref) async => const [],
          ),
        ],
        child: const MaterialApp(home: AgencyDashboardPage()),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Good morning, Nomad Algeria'), findsOneWidget);
    final metrics = find.text('Active trips');
    final create = find.widgetWithText(FilledButton, 'Create New Expedition');
    final trips = find.text('Active Trips');
    expect(
      tester.getTopLeft(metrics).dy,
      lessThan(tester.getTopLeft(create).dy),
    );
    expect(tester.getTopLeft(create).dy, lessThan(tester.getTopLeft(trips).dy));
  });

  testWidgets(
    'refreshes the dashboard recent request status after a decision',
    (tester) async {
      final profile = AgencyProfile(
        id: 'agency-1',
        name: 'Nomad Algeria',
        phone: '+213550000000',
        verificationStatus: 'unverified',
      );

      final trip = AgencyTrip.fromJson({
        'id': 'trip-1',
        'title': 'Timimoun Trek',
        'description': 'A desert trip',
        'category_code': 'sahara',
        'departure_wilaya_code': '16',
        'departure_city': 'Algiers',
        'departure_location': 'Ruisseau',
        'destination_wilaya_code': '01',
        'destination_city': 'Adrar',
        'destination_location': 'Timimoun',
        'starts_at': '2026-12-01T08:00:00Z',
        'ends_at': '2026-12-02T18:00:00Z',
        'duration_days': 2,
        'capacity': 20,
        'allow_companions': false,
        'max_participants_per_reservation': 1,
        'included_services': <String>[],
        'excluded_services': <String>[],
        'status': 'published',
        'price_per_person_dzd': '10000.00',
      });

      var reservationStatus = 'pending_review';
      AgencyReservation reservation() => AgencyReservation.fromListJson({
        'id': 'reservation-1',
        'reference_code': 'SFR-0001',
        'status': reservationStatus,
        'seat_count': 1,
        'submitted_at': '2026-11-26T10:00:00Z',
        'trip_id': 'trip-1',
        'booker_user_id': 'traveler-1',
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            agencyProfileProvider.overrideWith((ref) async => profile),
            agencyTripsProvider.overrideWith((ref) async => [trip]),
            agencyRecentReservationsProvider.overrideWith(
              (ref) async => [reservation()],
            ),
          ],
          child: const MaterialApp(home: AgencyDashboardPage()),
        ),
      );

      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -1200));
      await tester.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is AgencyStatusBadge && widget.status == 'pending_review',
        ),
        findsOneWidget,
      );

      reservationStatus = 'confirmed';
      // Re-invalidation is the same operation performed by the mutation
      // controller after the backend decision succeeds.
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AgencyDashboardPage)),
      );
      container.invalidate(agencyRecentReservationsProvider);
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is AgencyStatusBadge && widget.status == 'confirmed',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('renders an empty Agency trips state', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: const [],
        child: const MaterialApp(home: AgencyTripsPage()),
      ),
    );

    await tester.pump();
    expect(find.text('My Expeditions'), findsOneWidget);
  });

  testWidgets('shows the trip editor form', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: AgencyTripEditorForm(onSubmit: (_) async {})),
      ),
    );

    expect(find.text('Trip title'), findsOneWidget);
  });
}
