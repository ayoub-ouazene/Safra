import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../features/shared/data/development_mock_environment.dart';
import '../features/shared/domain/repositories.dart';

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.development);

/// One shared store keeps all fake repositories transactionally consistent.
final developmentMockStoreProvider = Provider<DevelopmentMockStore>(
  (ref) => DevelopmentMockStore(),
);

final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => FakeTripRepository(store: ref.watch(developmentMockStoreProvider)),
);
final reservationRepositoryProvider = Provider<ReservationRepository>(
  (ref) =>
      FakeReservationRepository(store: ref.watch(developmentMockStoreProvider)),
);
final announcementRepositoryProvider = Provider<AnnouncementRepository>(
  (ref) => FakeAnnouncementRepository(
    store: ref.watch(developmentMockStoreProvider),
  ),
);
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => FakeNotificationRepository(
    store: ref.watch(developmentMockStoreProvider),
  ),
);
final profileRepositoryProvider = Provider<TravelerProfileRepository>(
  (ref) => FakeTravelerProfileRepository(
    store: ref.watch(developmentMockStoreProvider),
  ),
);
final developmentMockOperationsProvider = Provider<DevelopmentMockOperations>(
  (ref) =>
      FakeReservationRepository(store: ref.watch(developmentMockStoreProvider)),
);
