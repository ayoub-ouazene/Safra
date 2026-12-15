import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/api_client.dart';
import '../core/network/api_config.dart';
import '../core/network/connectivity_service.dart';
import '../core/storage/cache_changes.dart';
import '../core/storage/local_cache_database.dart';
import '../core/storage/offline_cache_service.dart';
import '../data/cache_snapshot_validation.dart';
import '../data/models/announcement_models.dart';
import '../data/models/notification_models.dart';
import '../data/models/profile_models.dart';
import '../data/models/registration_models.dart';
import '../data/models/reservation_models.dart';
import '../data/models/trip_models.dart';
import '../data/repositories/announcements_repository.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/files_repository.dart';
import '../data/repositories/forms_repository.dart';
import '../data/repositories/notifications_repository.dart';
import '../data/repositories/profile_repository.dart';
import '../data/repositories/reservations_repository.dart';
import '../data/repositories/trips_repository.dart';
import '../features/agency/agency_catalogs.dart';
import '../features/agency/agency_cubits.dart';
import '../features/agency/agency_models.dart';
import '../features/agency/agency_repository.dart';
import '../features/agency/presentation/attachment_opener.dart';
import '../features/notifications/push_controller.dart';
import '../features/shared_cubits.dart';
import 'app_router.dart';
import 'locale_cubit.dart';
import 'session_cubit.dart';
import 'startup_splash.dart';

class SafraDependencies extends StatelessWidget {
  const SafraDependencies({
    super.key,
    this.preferences,
    this.services,
    required this.child,
  });
  final SharedPreferences? preferences;
  final AppServices? services;
  final Widget child;

  @override
  Widget build(BuildContext context) => MultiRepositoryProvider(
    providers: [
      if (services != null)
        RepositoryProvider.value(value: services!)
      else
        RepositoryProvider(
          create: (_) => AppServices(preferences: preferences),
          dispose: (s) => s.dispose(),
        ),
      RepositoryProvider(create: (c) => c.read<AppServices>().changes),
      RepositoryProvider(create: (c) => c.read<AppServices>().cache),
      RepositoryProvider(create: (c) => c.read<AppServices>().tripsRepository),
      RepositoryProvider(create: (c) => c.read<AppServices>().filesRepository),
      RepositoryProvider(create: (c) => c.read<AppServices>().attachmentOpener),
      RepositoryProvider(
        create: (c) => c.read<AppServices>().profileRepository,
      ),
      RepositoryProvider(
        create: (c) => c.read<AppServices>().reservationsRepository,
      ),
      RepositoryProvider(
        create: (c) => c.read<AppServices>().notificationsRepository,
      ),
    ],
    child: Builder(
      builder: (context) {
        final services = context.read<AppServices>();
        return MultiBlocProvider(
          providers: [
            BlocProvider.value(value: services.session),
            BlocProvider(create: (_) => LocaleCubit(services.preferences)),
            BlocProvider(create: (_) => StartupCubit()),
            BlocProvider(
              create: (_) => AgencyActionsCubit(
                () => services.agencyRepository,
                services.changes,
              ),
            ),
            BlocProvider(
              create: (_) => AgencyDecisionsCubit(
                () => services.agencyRepository,
                services.changes,
              ),
            ),
            BlocProvider(
              create: (c) => ReservationsCubit(
                c.read<ReservationsRepository>(),
                services.myReservations,
                services.changes,
              ),
            ),
            BlocProvider(
              create: (c) => NotificationsCubit(
                c.read<NotificationsRepository>(),
                services.notifications,
                services.changes,
              ),
            ),
            BlocProvider(
              create: (_) => IdentityCubit(services.identity, services.changes),
            ),
            BlocProvider(
              create: (c) => TravelerProfileCubit(
                c.read<ProfileRepository>(),
                services.travelerProfile,
                services.changes,
              ),
            ),
            BlocProvider(
              create: (_) =>
                  WilayasCubit(services.residenceWilayas, services.changes),
            ),
            BlocProvider(
              create: (_) =>
                  AgencyProfileCubit(services.agencyProfile, services.changes),
            ),
            BlocProvider(
              create: (_) =>
                  AgencyTripsCubit(services.agencyTrips, services.changes),
            ),
            BlocProvider(
              create: (_) => RecentReservationsCubit(
                services.agencyRecentReservations,
                services.changes,
              ),
            ),
          ],
          child: child,
        );
      },
    ),
  );
}

/// App-lifetime dependencies. Construct expensive resources on demand and
/// close only the resources created here, in reverse dependency order.
class AppServices {
  AppServices({this.preferences});
  final SharedPreferences? preferences;
  final _disposers = <VoidCallback>[];
  @protected
  T own<T>(T resource, void Function(T) dispose) {
    _disposers.add(() => dispose(resource));
    return resource;
  }

  void dispose() {
    for (final close in _disposers.reversed) {
      close();
    }
    _disposers.clear();
  }

  late final connection = own(
    ConnectivityService()..start(),
    (c) => c.dispose(),
  );
  late final client = own(
    ApiClient(
      onConnectionFailure: connection.reportRequestFailure,
      onConnectionSuccess: connection.reportRequestSuccess,
    ),
    (c) => c.close(),
  );
  Dio get dio => client.dio;
  late final auth = AuthRepository(client);
  late final session = own(SessionCubit(client, auth), (s) => s.close());
  late final router = own(buildAppRouter(session), (r) => r.dispose());
  late final database = own(LocalCacheDatabase.open(), (d) => d.close());
  late final changes = _listenToSession();

  CacheChanges _listenToSession() {
    final events = CacheChanges();
    session.refresh.addListener(events.resetAccount);
    return own(events, (e) {
      session.refresh.removeListener(e.resetAccount);
      e.dispose();
    });
  }

  OfflineAccount? get account {
    final id = session.userId;
    if (id == null) return null;
    return switch (session.status) {
      SessionState.traveler => OfflineAccount(id, 'traveler'),
      SessionState.agency => OfflineAccount(id, 'agency'),
      _ => null,
    };
  }

  late final cache = own(
    OfflineCacheService(
      database: database,
      connection: connection,
      currentAccount: () => account,
      onUpdated: changes.saved,
      onCollectionUpdated: changes.changed,
      onUnauthorized: () => session.check(),
    ),
    (c) => c.dispose(),
  );
  late final push = own(
    startPush(session, notificationsRepository, preferences, cache),
    (p) => p.dispose(),
  );
  late final attachmentOpener = AttachmentOpener();
  late final tripsRepository = TripsRepository(dio, cache: cache);
  late final filesRepository = FilesRepository(dio, cache: cache);
  late final profileRepository = ProfileRepository(dio, cache: cache);
  late final reservationsRepository = ReservationsRepository(dio, cache: cache);
  late final notificationsRepository = NotificationsRepository(
    dio,
    cache: cache,
  );
  late final announcementsRepository = AnnouncementsRepository(
    dio,
    cache: cache,
  );
  late final formsRepository = FormsRepository(dio, cache: cache);

  // Check the verified owner for every operation, even after account switches.
  AgencyRepository get agencyRepository {
    if (account?.role != 'agency') {
      throw const ApiException('An Agency session is required.', 403);
    }
    return AgencyRepository(client, cache: cache);
  }

  Future<List<AgencyReservation>> agencyRecentReservations() async {
    final repository = agencyRepository;
    final owner = session.state;
    final trips = await agencyTrips();
    if (session.state != owner) {
      throw const ApiException('Session changed.', 403);
    }
    final batches = await Future.wait(
      trips.take(10).map(repository.fetchReservationsForTrip),
    );
    final reservations = batches.expand((batch) => batch).toList()
      ..sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return reservations.take(5).toList(growable: false);
  }

  Future<List<ReservationListItem>> myReservations() =>
      reservationsRepository.listMine();
  Future<List<AppNotification>> notifications() =>
      notificationsRepository.list();
  Future<Identity> identity() => profileRepository.getIdentity();
  Future<TravelerProfile> travelerProfile() =>
      profileRepository.getTravelerProfile();
  Future<List<AgencyCatalogOption>> residenceWilayas() => loadWilayas();
  Future<AgencyProfile> agencyProfile() => agencyRepository.fetchProfile();
  Future<List<AgencyTrip>> agencyTrips() => agencyRepository.fetchTrips();

  Future<Trip?> tripDetails(String id) =>
      ApiConfig.useApi ? tripsRepository.getTrip(id) : Future.value(null);
  Future<ReservationDetails?> reservationDetails(String id) =>
      reservationsRepository.getDetails(id);
  Future<List<TripAnnouncement>> tripAnnouncements(String id) =>
      announcementsRepository.listForTrip(id);
  Future<RegistrationForm?> publicRegistrationForm(String id) =>
      formsRepository.getPublicForm(id);
  Future<AgencyForm> agencyForm(String id) => agencyRepository.fetchForm(id);
  Future<AgencyReservation> agencyReservation(String id) =>
      agencyRepository.fetchReservation(id);
  Future<List<AgencyReservation>> agencyReservations(
    AgencyReservationQuery id,
  ) => agencyRepository.fetchReservations(id.tripId, status: id.status);
  Future<List<AgencyRosterParticipant>> agencyParticipants(String id) =>
      agencyRepository.fetchParticipants(id);
  Future<List<AgencyReservation>> agencyWaitingList(String id) =>
      agencyRepository.fetchWaitingList(id);
  Future<AgencyTripCover?> agencyCover(String id) =>
      agencyRepository.fetchCover(id);
  Future<DateTime?> lastSynced(CacheScopeKey id) => cache.lastSynced(
    collection: id.collection,
    scopeKey: id.scopeKey,
    isPublic: id.isPublic,
    validate: (value) => validateCacheSnapshot(id.collection, value),
  );
}
