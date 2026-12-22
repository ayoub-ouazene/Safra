import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/trip_cover_cache.dart';
import 'package:mobile/core/widgets/public_trip_cover.dart';
import 'package:mobile/data/models/reservation_models.dart';
import 'package:mobile/features/reservations/reservation_passes_page.dart';
import 'package:mobile/features/reservations/reservation_details_page.dart';
import 'package:mobile/providers/reservation_providers.dart';
import 'package:mobile/providers/reservation_detail_providers.dart';
import 'package:mobile/providers/trip_providers.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../support/offline_test_overrides.dart';

void main() {
  test('pass response maps participant identity and validity', () {
    final passes = ReservationPasses.fromJson({
      'state': 'active',
      'trip_title': 'Algiers journey',
      'trip_starts_at': '2027-01-01T09:00:00Z',
      'trip_ends_at': '2027-01-03T09:00:00Z',
      'participants': [
        {
          'participant_id': 'person-1',
          'full_name': 'Primary Traveler',
          'is_primary': true,
          'code': 'SP1.example.signature',
          'checked_in_at': '2027-01-01T10:00:00Z',
        },
      ],
    });
    expect(passes.state, 'active');
    expect(passes.participants.single.code, 'SP1.example.signature');
    expect(passes.participants.single.checkedInAt, DateTime.utc(2027, 1, 1, 10));
  });

  Future<void> showPasses(WidgetTester tester, String state) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reservationPassesProvider('reservation').overrideWith(
            (ref) async => ReservationPasses(
              state: state,
              tripTitle: 'Algiers journey',
              startsAt: DateTime.utc(2027, 1, 1),
              endsAt: DateTime.utc(2027, 1, 3),
              participants: [
                ReservationPassParticipant(
                  id: 'one',
                  fullName: 'Primary Traveler',
                  isPrimary: true,
                  code: state == 'active' ? 'SP1.first.signature' : null,
                  checkedInAt: state == 'active' ? DateTime.utc(2027, 1, 1, 10) : null,
                ),
                ReservationPassParticipant(
                  id: 'two',
                  fullName: 'Companion',
                  isPrimary: false,
                  code: state == 'active' ? 'SP1.second.signature' : null,
                ),
              ],
            ),
          ),
        ],
        child: const MaterialApp(
          home: ReservationPassesPage(reservationId: 'reservation'),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('confirmed participants have individual QR cards and actions', (
    tester,
  ) async {
    await showPasses(tester, 'active');
    expect(find.text('Primary Traveler'), findsOneWidget);
    expect(find.text('Checked in'), findsOneWidget);
    expect(find.byType(QrImageView), findsWidgets);
    final validation = QrValidator.validate(data: 'SP1.first.signature');
    expect(validation.isValid, isTrue);
    expect(validation.qrCode, isNotNull);
    expect(find.text('Save'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Trip Details').hitTestable(), findsOneWidget);
    expect(find.text('Trip announcements').hitTestable(), findsOneWidget);
    expect(find.text('Request cancellation').hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Trip Details')).dy,
      lessThan(tester.getTopLeft(find.text('Trip announcements')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Trip announcements')).dy,
      lessThan(tester.getTopLeft(find.text('Request cancellation')).dy),
    );
    await tester.scrollUntilVisible(
      find.text('Companion'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Companion'), findsOneWidget);
    expect(find.byType(QrImageView), findsWidgets);
    expect(find.text('Trip Details'), findsOneWidget);
    expect(find.text('Trip announcements'), findsOneWidget);
    expect(find.text('Request cancellation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('expired ticket explains why no QR is displayed', (tester) async {
    await showPasses(tester, 'expired');
    expect(
      find.text('These trip tickets expired when the trip ended.'),
      findsOneWidget,
    );
    expect(
      find.text('No QR code is available for this ticket.'),
      findsNWidgets(2),
    );
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Request cancellation'), findsNothing);
  });

  testWidgets(
    'ticket details show facts without outbound actions or reference',
    (tester) async {
      const coverUrl = 'https://res.cloudinary.com/test/image/upload/cover.jpg';
      final imageClient = Dio();
      addTearDown(imageClient.close);
      final details = ReservationDetails(
        id: 'reservation',
        referenceCode: 'S-SECRET',
        status: 'confirmed',
        seatCount: 1,
        submittedAt: DateTime.utc(2026, 12, 20),
        trip: ReservationTripSummary(
          id: 'trip',
          title: 'Algiers journey',
          coverImageUrl: coverUrl,
          destinationCity: 'Adrar',
          startsAt: DateTime.utc(2027, 1, 1),
          endsAt: DateTime.utc(2027, 1, 3),
        ),
        nextAction: 'Prepare for departure',
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...offlineTestOverrides(),
            connectionStatusProvider.overrideWith(
              (_) => SafraConnection.offline,
            ),
            tripCoverCacheProvider.overrideWithValue(
              TripCoverCache(client: imageClient, store: null),
            ),
            reservationDetailsProvider('reservation')
                .overrideWith((ref) async => details),
            tripDetailsProvider('trip').overrideWith((ref) async => null),
          ],
          child: const MaterialApp(
            home: ReservationDetailsPage(
              reservationId: 'reservation',
              fromTicket: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Algiers journey'), findsOneWidget);
      final cover = tester.widget<PublicTripCover>(find.byType(PublicTripCover));
      expect(cover.url, coverUrl);
      expect(find.text('S-SECRET'), findsNothing);
      expect(find.text('Booking reference'), findsNothing);
      expect(find.text('View trip tickets'), findsNothing);
      expect(find.text('Trip announcements'), findsNothing);
      expect(find.text('Request cancellation'), findsNothing);
    },
  );

  testWidgets('suspended passes hide codes and export actions', (tester) async {
    await showPasses(tester, 'suspended');
    expect(
      find.text('Trip tickets are suspended while cancellation is requested.'),
      findsOneWidget,
    );
    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Save'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing server route explains ticket availability', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          reservationPassesProvider('reservation').overrideWith((ref) async {
            final request = RequestOptions(
              path: '/reservations/reservation/passes',
            );
            throw DioException(
              requestOptions: request,
              response: Response(
                requestOptions: request,
                statusCode: 404,
                data: {'detail': 'Not Found'},
              ),
            );
          }),
        ],
        child: const MaterialApp(
          home: ReservationPassesPage(reservationId: 'reservation'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Trip tickets are not available yet. You can still view trip details.',
      ),
      findsOneWidget,
    );
    expect(find.text('Trip Details'), findsOneWidget);
    expect(find.textContaining('connection'), findsNothing);
  });
}
