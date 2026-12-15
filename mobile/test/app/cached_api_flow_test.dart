import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/session_cubit.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/data/repositories/notifications_repository.dart';
import 'package:mobile/data/repositories/reservations_repository.dart';
import 'package:mobile/features/shared_cubits.dart';

import '../support/session_backend.dart';
import '../support/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final populated in [false, true]) {
    test(
      'reservations and notifications survive cache refresh (populated: $populated)',
      () async {
        final reservationData = [
          if (populated)
            {
              'id': 'reservation',
              'reference_code': 'BOOK-1',
              'trip_id': 'trip',
              'status': 'pending_review',
              'seat_count': 1,
              'submitted_at': '2026-12-01T08:00:00Z',
            },
        ];
        final notificationData = [
          if (populated)
            {
              'id': 'notification',
              'notification_type': 'reservation_confirmed',
              'title': 'Confirmed',
              'body': 'Your reservation was confirmed.',
              'created_at': '2026-12-01T09:00:00Z',
            },
        ];
        final backend = SessionBackend(
          (request) {
            switch (request.path) {
              case '/auth/session':
                return (
                  200,
                  {
                    'user_id': 'traveler',
                    'account_type': 'traveler',
                    'account_status': 'active',
                  },
                );
              case '/me/reservations':
                return (200, reservationData);
              case '/me/notifications':
                return (200, notificationData);
              default:
                throw StateError('Unexpected request: ${request.path}');
            }
          },
          stored: {
            'safra.access_token': 'access',
            'safra.refresh_token': 'refresh',
          },
        );
        final database = LocalCacheDatabase(NativeDatabase.memory());
        var interfaces = [ConnectivityResult.wifi];
        final connection = ConnectivityService(
          checkInterfaces: () async => interfaces,
          checkBackend: () async => false,
        );
        final container = TestServices(
          apiClient: backend.client,
          localCacheDatabase: database,
          connectivityService: connection,
        );
        addTearDown(() async {
          container.dispose();
          connection.dispose();
          backend.client.close();
          await database.close();
        });
        await container.session.check();
        expect(container.session.status, SessionState.traveler);
        // A failed background health probe must not block working endpoints.
        await connection.check();
        expect(connection.status, SafraConnection.backendUnavailable);
        final reservations = ReservationsCubit(
          container.reservationsRepository,
          container.myReservations,
          container.changes,
        );
        final notifications = NotificationsCubit(
          container.notificationsRepository,
          container.notifications,
          container.changes,
        );
        addTearDown(reservations.close);
        addTearDown(notifications.close);
        await reservations.ensureLoaded();
        await notifications.ensureLoaded();
        expect(reservations.state.value, hasLength(reservationData.length));
        expect(notifications.state.value, hasLength(notificationData.length));
        final reservationState = reservations.state;
        final notificationState = notifications.state;
        final reservationRepository = container.reservationsRepository;
        final notificationRepository = container.notificationsRepository;
        container.changes.saved();
        container.changes.changed('agency_trips');
        await Future.wait([
          reservations.ensureLoaded(),
          notifications.ensureLoaded(),
        ]);
        expect(
          identical(container.reservationsRepository, reservationRepository),
          isTrue,
        );
        expect(
          identical(container.notificationsRepository, notificationRepository),
          isTrue,
        );
        expect(identical(reservations.state, reservationState), isTrue);
        container.changes.changed('traveler_reservations');
        await Future.wait([
          reservations.ensureLoaded(),
          notifications.ensureLoaded(),
        ]);
        expect(identical(reservations.state, reservationState), isFalse);
        expect(
          identical(container.notificationsRepository, notificationRepository),
          isTrue,
        );
        expect(reservations.state.value, hasLength(reservationData.length));
        expect(
          await container.reservationsRepository.listMine(),
          hasLength(reservationData.length),
        );
        // The same decoding must work without a cache, too.
        expect(
          await ReservationsRepository(backend.client.dio).listMine(),
          hasLength(reservationData.length),
        );
        expect(
          await NotificationsRepository(backend.client.dio).list(),
          hasLength(notificationData.length),
        );
        expect(identical(notifications.state, notificationState), isTrue);
        interfaces = [ConnectivityResult.none];
        await connection.check();
        final count = backend.requests.length;
        container.changes.changed('traveler_reservations');
        container.changes.changed('notifications');
        await Future.wait([
          reservations.ensureLoaded(),
          notifications.ensureLoaded(),
        ]);
        final savedReservations = reservations.state.value!;
        final savedNotifications = notifications.state.value!;
        expect(savedReservations, hasLength(reservationData.length));
        expect(savedNotifications, hasLength(notificationData.length));
        if (populated) {
          expect(savedReservations.single.id, 'reservation');
          expect(savedNotifications.single.id, 'notification');
        }
        expect(backend.requests, hasLength(count));
        expect(container.session.status, SessionState.traveler);
      },
    );
  }
}
