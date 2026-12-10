import 'package:drift/native.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/providers/api_providers.dart';
import 'package:mobile/providers/notification_providers.dart';
import 'package:mobile/providers/offline_cache_providers.dart';
import 'package:mobile/providers/reservation_providers.dart';
import 'package:mobile/data/repositories/notifications_repository.dart';
import 'package:mobile/data/repositories/reservations_repository.dart';

import '../support/session_backend.dart';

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
        final container = ProviderContainer(
          overrides: [
            apiClientProvider.overrideWithValue(backend.client),
            localCacheDatabaseProvider.overrideWithValue(database),
            connectivityServiceProvider.overrideWithValue(connection),
          ],
        );
        addTearDown(() async {
          container.dispose();
          await connection.close();
          backend.client.close();
          await database.close();
        });
        await container.read(sessionGateProvider).check();
        expect(
          container.read(sessionGateProvider).status,
          SessionState.traveler,
        );
        // A failed background health probe must not block working endpoints.
        await connection.check();
        expect(connection.status, SafraConnection.backendUnavailable);
        final reservations = container.listen(
          myReservationsProvider,
          (_, _) {},
        );
        addTearDown(reservations.close);
        expect(
          await container.read(myReservationsProvider.future),
          hasLength(reservationData.length),
        );
        final notifications = container.listen(
          notificationsProvider,
          (_, _) {},
        );
        addTearDown(notifications.close);
        expect(
          await container.read(notificationsProvider.future),
          hasLength(notificationData.length),
        );
        await container.pump();
        final reservationRepository = container.read(
          reservationsRepositoryProvider,
        );
        final notificationRepository = container.read(
          notificationsRepositoryProvider,
        );
        container.read(cacheRevisionProvider.notifier).state++;
        container
            .read(cacheCollectionRevisionProvider('agency_trips').notifier)
            .state++;
        await container.pump();
        expect(
          identical(
            container.read(reservationsRepositoryProvider),
            reservationRepository,
          ),
          isTrue,
        );
        expect(
          identical(
            container.read(notificationsRepositoryProvider),
            notificationRepository,
          ),
          isTrue,
        );
        container
            .read(
              cacheCollectionRevisionProvider('traveler_reservations').notifier,
            )
            .state++;
        await container.pump();
        expect(
          identical(
            container.read(reservationsRepositoryProvider),
            reservationRepository,
          ),
          isFalse,
        );
        expect(
          identical(
            container.read(notificationsRepositoryProvider),
            notificationRepository,
          ),
          isTrue,
        );
        expect(
          await container.read(myReservationsProvider.future),
          hasLength(reservationData.length),
        );
        expect(
          await container.read(reservationsRepositoryProvider).listMine(),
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
        interfaces = [ConnectivityResult.none];
        await connection.check();
        final count = backend.requests.length;
        container.invalidate(myReservationsProvider);
        container.invalidate(notificationsProvider);
        final savedReservations = await container.read(
          myReservationsProvider.future,
        );
        final savedNotifications = await container.read(
          notificationsProvider.future,
        );
        expect(savedReservations, hasLength(reservationData.length));
        expect(savedNotifications, hasLength(notificationData.length));
        if (populated) {
          expect(savedReservations.single.id, 'reservation');
          expect(savedNotifications.single.id, 'notification');
        }
        expect(backend.requests, hasLength(count));
        expect(
          container.read(sessionGateProvider).status,
          SessionState.traveler,
        );
      },
    );
  }
}
