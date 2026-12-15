import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/app/dependencies.dart';
import 'package:mobile/app/session_cubit.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/cache_changes.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/core/storage/offline_cache_service.dart';
import 'package:mobile/data/models/announcement_models.dart';
import 'package:mobile/data/models/notification_models.dart';
import 'package:mobile/data/models/profile_models.dart';
import 'package:mobile/data/models/registration_models.dart';
import 'package:mobile/data/models/reservation_models.dart';
import 'package:mobile/data/models/trip_models.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/files_repository.dart';
import 'package:mobile/data/repositories/notifications_repository.dart';
import 'package:mobile/data/repositories/profile_repository.dart';
import 'package:mobile/data/repositories/trips_repository.dart';
import 'package:mobile/features/agency/agency_catalogs.dart';
import 'package:mobile/features/agency/agency_models.dart';
import 'package:mobile/features/agency/agency_repository.dart';
import 'package:mobile/features/agency/presentation/attachment_opener.dart';
import 'package:mobile/features/notifications/push_controller.dart';

Widget testTree({Key? key, TestServices? services, required Widget child}) {
  final dependencies = services ?? TestServices();
  addTearDown(dependencies.dispose);
  return SafraDependencies(key: key, services: dependencies, child: child);
}

class TestServices extends AppServices {
  TestServices({
    super.preferences,
    this._auth,
    this._apiClient,
    this._sessionGate,
    this._appRouter,
    this._connectivityService,
    this._localCacheDatabase,
    this._offlineCache,
    this._notificationsRepository,
    this._profileRepository,
    this._tripsRepository,
    this._filesRepository,
    this._attachmentOpener,
    this._agencyRepository,
    this._pushController,
    this._dio,
    this._loadReservations,
    this._loadNotifications,
    this._loadIdentity,
    this._loadTravelerProfile,
    this._loadWilayas,
    this._loadAgencyProfile,
    this._loadAgencyTrips,
    this._loadRecentReservations,
    this._loadTripDetails,
    this._loadReservationDetails,
    this._loadTripAnnouncements,
    this._loadPublicRegistrationForm,
    this._loadAgencyForm,
    this._loadAgencyReservation,
    this._loadLastSynced,
  });
  final AuthRepository? _auth;
  @override
  AuthRepository get auth => _auth ?? super.auth;
  final ApiClient? _apiClient;
  final SessionCubit? _sessionGate;
  final GoRouter? _appRouter;
  final ConnectivityService? _connectivityService;
  final LocalCacheDatabase? _localCacheDatabase;
  final OfflineCacheService? _offlineCache;
  final NotificationsRepository? _notificationsRepository;
  final ProfileRepository? _profileRepository;
  final TripsRepository? _tripsRepository;
  final FilesRepository? _filesRepository;
  final AttachmentOpener? _attachmentOpener;
  final AgencyRepository? _agencyRepository;
  final PushController? _pushController;
  final Dio? _dio;
  final Future<List<ReservationListItem>> Function()? _loadReservations;
  final Future<List<AppNotification>> Function()? _loadNotifications;
  final Future<Identity> Function()? _loadIdentity;
  final Future<TravelerProfile> Function()? _loadTravelerProfile;
  final Future<List<AgencyCatalogOption>> Function()? _loadWilayas;
  final Future<AgencyProfile> Function()? _loadAgencyProfile;
  final Future<List<AgencyTrip>> Function()? _loadAgencyTrips;
  final Future<List<AgencyReservation>> Function()? _loadRecentReservations;
  final Future<Trip?> Function(String)? _loadTripDetails;
  final Future<ReservationDetails?> Function(String)? _loadReservationDetails;
  final Future<List<TripAnnouncement>> Function(String)? _loadTripAnnouncements;
  final Future<RegistrationForm?> Function(String)? _loadPublicRegistrationForm;
  final Future<AgencyForm> Function(String)? _loadAgencyForm;
  final Future<AgencyReservation> Function(String)? _loadAgencyReservation;
  final Future<DateTime?> Function(CacheScopeKey)? _loadLastSynced;
  @override
  ApiClient get client => _apiClient ?? super.client;
  late final _sessionInstance =
      _sessionGate ??
      own<SessionCubit>(
        SessionCubit(client, auth, checkOnStart: _apiClient != null),
        (s) => s.close(),
      );
  @override
  SessionCubit get session => _sessionInstance;
  @override
  GoRouter get router => _appRouter ?? super.router;
  late final _connectionInstance =
      _connectivityService ??
      own<ConnectivityService>(
        ConnectivityService(initialStatus: SafraConnection.online),
        (c) => c.dispose(),
      );
  @override
  ConnectivityService get connection => _connectionInstance;
  late final _databaseInstance =
      _localCacheDatabase ??
      own<LocalCacheDatabase>(
        LocalCacheDatabase(NativeDatabase.memory()),
        (d) => d.close(),
      );
  @override
  LocalCacheDatabase get database => _databaseInstance;
  @override
  OfflineCacheService get cache => _offlineCache ?? super.cache;
  @override
  NotificationsRepository get notificationsRepository =>
      _notificationsRepository ?? super.notificationsRepository;
  @override
  ProfileRepository get profileRepository =>
      _profileRepository ?? super.profileRepository;
  @override
  TripsRepository get tripsRepository =>
      _tripsRepository ?? super.tripsRepository;
  @override
  FilesRepository get filesRepository =>
      _filesRepository ?? super.filesRepository;
  @override
  AttachmentOpener get attachmentOpener =>
      _attachmentOpener ?? super.attachmentOpener;
  @override
  AgencyRepository get agencyRepository =>
      _agencyRepository ?? super.agencyRepository;
  @override
  PushController get push => _pushController ?? super.push;
  @override
  Dio get dio => _dio ?? super.dio;
  @override
  Future<List<ReservationListItem>> myReservations() =>
      _loadReservations?.call() ?? super.myReservations();
  @override
  Future<List<AppNotification>> notifications() =>
      _loadNotifications?.call() ?? super.notifications();
  @override
  Future<Identity> identity() => _loadIdentity?.call() ?? super.identity();
  @override
  Future<TravelerProfile> travelerProfile() =>
      _loadTravelerProfile?.call() ?? super.travelerProfile();
  @override
  Future<List<AgencyCatalogOption>> residenceWilayas() =>
      _loadWilayas?.call() ?? super.residenceWilayas();
  @override
  Future<AgencyProfile> agencyProfile() =>
      _loadAgencyProfile?.call() ?? super.agencyProfile();
  @override
  Future<List<AgencyTrip>> agencyTrips() =>
      _loadAgencyTrips?.call() ?? super.agencyTrips();
  @override
  Future<List<AgencyReservation>> agencyRecentReservations() =>
      _loadRecentReservations?.call() ?? super.agencyRecentReservations();
  @override
  Future<Trip?> tripDetails(String id) =>
      _loadTripDetails?.call(id) ?? super.tripDetails(id);
  @override
  Future<ReservationDetails?> reservationDetails(String id) =>
      _loadReservationDetails?.call(id) ?? super.reservationDetails(id);
  @override
  Future<List<TripAnnouncement>> tripAnnouncements(String id) =>
      _loadTripAnnouncements?.call(id) ?? super.tripAnnouncements(id);
  @override
  Future<RegistrationForm?> publicRegistrationForm(String id) =>
      _loadPublicRegistrationForm?.call(id) ?? super.publicRegistrationForm(id);
  @override
  Future<AgencyForm> agencyForm(String id) =>
      _loadAgencyForm?.call(id) ?? super.agencyForm(id);
  @override
  Future<AgencyReservation> agencyReservation(String id) =>
      _loadAgencyReservation?.call(id) ?? super.agencyReservation(id);
  @override
  Future<DateTime?> lastSynced(CacheScopeKey id) =>
      _loadLastSynced?.call(id) ?? super.lastSynced(id);
  @override
  void dispose() {
    _pushController?.dispose();
    super.dispose();
  }
}
