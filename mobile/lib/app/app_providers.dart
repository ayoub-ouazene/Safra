import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/app_config.dart';
import '../features/shared/data/fake_repositories.dart';
import '../features/shared/domain/repositories.dart';

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.development);
final tripRepositoryProvider = Provider<TripRepository>(
  (ref) => FakeTripRepository(),
);
final reservationRepositoryProvider = Provider<ReservationRepository>(
  (ref) => FakeReservationRepository(seedData: true),
);
final announcementRepositoryProvider = Provider<AnnouncementRepository>(
  (ref) => FakeAnnouncementRepository(),
);
final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) => FakeNotificationRepository(),
);
final profileRepositoryProvider = Provider<TravelerProfileRepository>(
  (ref) => FakeTravelerProfileRepository(),
);
