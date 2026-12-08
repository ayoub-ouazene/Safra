import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/network/api_client_provider.dart';
import '../core/storage/token_storage.dart';
import '../data/repositories/announcements_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/files_repository.dart';
import '../data/repositories/forms_repository.dart';
import '../data/repositories/notifications_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/reservations_repository.dart';
import '../data/repositories/trips_repository.dart';
import 'offline_cache_providers.dart';

final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => const TokenStorage(FlutterSecureStorage()),
);

final dioProvider = Provider<Dio>((ref) => ref.watch(apiClientProvider).dio);

final announcementsRepositoryProvider = Provider<AnnouncementsRepository>((
  ref,
) {
  ref.watch(cacheCollectionRevisionProvider('traveler_announcements'));
  ref.watch(offlineAccountProvider);
  return AnnouncementsRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepository(ref.watch(apiClientProvider)),
);

final tripsRepositoryProvider = Provider<TripsRepository>((ref) {
  ref.watch(cacheCollectionRevisionProvider('public_trips'));
  ref.watch(cacheCollectionRevisionProvider('public_trip_detail'));
  return TripsRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});

final filesRepositoryProvider = Provider<FilesRepository>(
  (ref) => FilesRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  ),
);

final notificationsRepositoryProvider = Provider<NotificationsRepository>((
  ref,
) {
  ref.watch(cacheCollectionRevisionProvider('notifications'));
  ref.watch(offlineAccountProvider);
  return NotificationsRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});

final formsRepositoryProvider = Provider<FormsRepository>((ref) {
  ref.watch(cacheCollectionRevisionProvider('public_form'));
  return FormsRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  ref.watch(cacheCollectionRevisionProvider('identity'));
  ref.watch(cacheCollectionRevisionProvider('traveler_profile'));
  ref.watch(offlineAccountProvider);
  return ProfileRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});

final reservationsRepositoryProvider = Provider<ReservationsRepository>((ref) {
  ref.watch(cacheCollectionRevisionProvider('traveler_reservations'));
  ref.watch(cacheCollectionRevisionProvider('traveler_reservation_detail'));
  ref.watch(offlineAccountProvider);
  return ReservationsRepository(
    ref.watch(dioProvider),
    cache: ref.watch(offlineCacheProvider),
  );
});
