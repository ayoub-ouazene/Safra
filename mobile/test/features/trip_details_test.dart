import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/data/models/reservation_models.dart';
import 'package:mobile/features/trip_details/trip_details_page.dart';
import 'package:mobile/core/widgets/safra_page_header.dart';
import 'package:mobile/providers/reservation_providers.dart';
import 'package:mobile/providers/reservation_detail_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mobile/providers/api_providers.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/storage/token_storage.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/trips_repository.dart';
import 'package:mobile/core/network/api_client.dart';

import '../support/offline_test_overrides.dart';

class _TripsRepositoryFake extends TripsRepository {
  _TripsRepositoryFake(this.trip) : super(Dio());

  final Trip trip;

  @override
  Future<Trip> getTrip(String tripId) async => trip;
}

void main() {
  testWidgets('reservation failure offers retry and recovers without sign-in', (
    tester,
  ) async {
    final trip = Trip.fromJson({
      'id': 'trip-id',
      'title': 'Agency trip',
      'description': 'Details',
      'category_code': 'sahara',
      'departure_wilaya_code': '16',
      'departure_city': 'Algiers',
      'departure_location': 'Station',
      'destination_wilaya_code': '01',
      'destination_city': 'Adrar',
      'destination_location': 'Camp',
      'starts_at': '2027-01-01T08:00:00Z',
      'ends_at': '2027-01-03T08:00:00Z',
      'duration_days': 3,
      'price_per_person_dzd': '12000.00',
      'capacity': 4,
      'allow_companions': false,
      'max_participants_per_reservation': 1,
      'status': 'published',
      'available_seats': 3,
    });
    var failRequest = true;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...offlineTestOverrides(),
          myReservationsProvider.overrideWith((ref) async {
            if (failRequest) {
              throw const ApiException('Temporarily unavailable', 503);
            }
            return [];
          }),
        ],
        child: RepositoryProvider<TripsRepository>(
          create: (_) => _TripsRepositoryFake(trip),
          child: const MaterialApp(home: TripDetailsPage(tripId: 'trip-id')),
        ),
      ),
    );
    await tester.pump();
    final headerTop = tester.getTopLeft(find.byType(SafraPageAppBar)).dy;
    await tester.scrollUntilVisible(find.text('Retry reservation check'), 300);
    expect(tester.getTopLeft(find.byType(SafraPageAppBar)).dy, headerTop);
    expect(find.text('Sign in'), findsNothing);
    expect(
      find.text(
        'Unable to load reservations. Check your connection and retry.',
      ),
      findsOneWidget,
    );
    failRequest = false;
    await tester.ensureVisible(find.text('Retry reservation check'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Retry reservation check'));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(ElevatedButton, 'Request a place');
    expect(button, findsOneWidget);
    expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);
  });

  testWidgets(
    'an existing pending reservation replaces the registration action',
    (tester) async {
      final trip = Trip.fromJson({
        'id': 'trip-id',
        'title': 'Agency trip',
        'description': 'Details',
        'category_code': 'sahara',
        'departure_wilaya_code': '16',
        'departure_city': 'Algiers',
        'departure_location': 'Station',
        'destination_wilaya_code': '01',
        'destination_city': 'Adrar',
        'destination_location': 'Camp',
        'starts_at': '2027-01-01T08:00:00Z',
        'ends_at': '2027-01-03T08:00:00Z',
        'duration_days': 3,
        'price_per_person_dzd': '12000.00',
        'capacity': 4,
        'allow_companions': false,
        'max_participants_per_reservation': 1,
        'included_services': <String>[],
        'excluded_services': <String>[],
        'schedule_description': null,
        'requirements_description': null,
        'status': 'published',
        'published_at': '2026-11-01T08:00:00Z',
        'available_seats': 3,
      });
      final booking = ReservationListItem.fromJson({
        'id': 'reservation-id',
        'reference_code': 'BOOK-1',
        'trip_id': 'trip-id',
        'status': 'pending_review',
        'seat_count': 1,
        'submitted_at': '2026-11-01T08:00:00Z',
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            myReservationsProvider.overrideWith((ref) async => [booking]),
            reservationDetailsProvider('reservation-id')
                .overrideWith((ref) async => null),
          ],
          child: RepositoryProvider<TripsRepository>(
            create: (_) => _TripsRepositoryFake(trip),
            child: const MaterialApp(home: TripDetailsPage(tripId: 'trip-id')),
          ),
        ),
      );
      await tester.pump();
      await tester.scrollUntilVisible(find.text('3 days'), 250);
      expect(find.text('3 days'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('View your pending review reservation'),
        300,
      );
      expect(find.text('Request a place'), findsNothing);
      expect(
        find.textContaining('View your pending review reservation'),
        findsOneWidget,
      );
      await tester.ensureVisible(
        find.textContaining('View your pending review reservation'),
      );
      await tester.tap(
        find.textContaining('View your pending review reservation'),
      );
      await tester.pump();
      expect(find.text('Trip Details'), findsNothing);
    },
  );

  testWidgets('Explore renders live empty state when API has no trips', (
    tester,
  ) async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) => handler.resolve(
          Response(
            requestOptions: options,
            statusCode: 200,
            data: {
              'items': <dynamic>[],
              'total': 0,
              'limit': 20,
              'offset': 0,
              'min_price_dzd': null,
              'max_price_dzd': null,
              'has_more': false,
            },
          ),
        ),
      ),
    );
    final gate = SessionGate(
      const TokenStorage(FlutterSecureStorage()),
      AuthRepository(Dio(), const TokenStorage(FlutterSecureStorage())),
      checkOnStart: false,
    )..setStateForTest(SessionState.traveler);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dioProvider.overrideWithValue(dio),
          sessionGateProvider.overrideWithValue(gate),
          ...offlineTestOverrides(),
        ],
        child: const SafraApp(),
      ),
    );
    expect(find.text('Explore Algeria'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump(const Duration(milliseconds: 350));

    expect(find.text('Explore Algeria'), findsOneWidget);
    expect(find.text('No trips match your search.'), findsOneWidget);
    expect(find.text('Timimoun Red Oasis & Desert Dunes Trek'), findsNothing);
  });
}
