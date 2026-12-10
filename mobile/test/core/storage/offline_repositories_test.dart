import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/core/storage/offline_cache_service.dart';
import 'package:mobile/data/repositories/announcements_repository.dart';
import 'package:mobile/data/repositories/profile_repository.dart';
import 'package:mobile/features/agency/agency_repository.dart';

import '../../support/session_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late LocalCacheDatabase db;
  late ConnectivityService connection;
  late OfflineCacheService cache;
  late OfflineAccount account;
  late List<ConnectivityResult> interfaces;
  setUp(() {
    db = LocalCacheDatabase(NativeDatabase.memory());
    interfaces = [ConnectivityResult.wifi];
    account = const OfflineAccount('a', 'traveler');
    connection = ConnectivityService(
      initialStatus: SafraConnection.online,
      checkInterfaces: () async => interfaces,
      checkBackend: () async => true,
    );
    cache = OfflineCacheService(
      database: db,
      connection: connection,
      currentAccount: () => account,
      onUpdated: () {},
      onUnauthorized: () {},
    );
  });
  tearDown(() async {
    cache.dispose();
    await connection.close();
    await db.close();
  });

  test('traveler and agency announcements are available offline only in their account', () async {
    final backend = SessionBackend(
      (_) => (
        200,
        [
          {
            'id': 'message',
            'trip_id': 'trip',
            'title': 'Departure',
            'body': 'Meet at 8.',
            'is_urgent': false,
            'announcement_status': 'published',
            'published_at': '2026-12-07T08:00:00Z',
          },
        ],
      ),
    );
    addTearDown(backend.client.close);
    final traveler = AnnouncementsRepository(backend.client.dio, cache: cache);
    expect((await traveler.listForTrip('trip')).single.title, 'Departure');
    account = const OfflineAccount('agency', 'agency');
    final agency = AgencyRepository(backend.client, cache: cache);
    expect((await agency.fetchAnnouncements('trip')).single.title, 'Departure');
    interfaces = [ConnectivityResult.none];
    await connection.check();
    expect((await agency.fetchAnnouncements('trip')).single.body, 'Meet at 8.');
    account = const OfflineAccount('a', 'traveler');
    expect((await traveler.listForTrip('trip')).single.body, 'Meet at 8.');
    account = const OfflineAccount('other', 'traveler');
    await expectLater(
      traveler.listForTrip('trip'),
      throwsA(isA<OfflineCacheMiss>()),
    );
    expect(backend.requests, hasLength(2));
  });

  test('agency details keep participants online but persist only a read-only summary', () async {
    account = const OfflineAccount('agency', 'agency');
    final backend = SessionBackend(
      (_) => (
        200,
        {
          'id': 'reservation',
          'reference_code': 'REF',
          'status': 'pending_review',
          'seat_count': 1,
          'submitted_at': '2026-12-07T08:00:00Z',
          'trip': {'id': 'trip', 'title': 'Trip'},
          'participants': [
            {
              'id': 'person',
              'participant_order': 1,
              'is_primary': true,
              'full_name': 'Private name',
            },
          ],
          'answers': [
            {
              'field_id': 'field',
              'value': 'Private answer',
              'file_ids': <String>[],
            },
          ],
        },
      ),
    );
    addTearDown(backend.client.close);
    final agency = AgencyRepository(backend.client, cache: cache);
    expect(
      (await agency.fetchReservation('reservation'))
          .participants
          .single
          .fullName,
      'Private name',
    );
    expect(
      (await agency.fetchReservation('reservation')).answers.single.value,
      'Private answer',
    );
    interfaces = [ConnectivityResult.none];
    await connection.check();
    final saved = await agency.fetchReservation('reservation');
    expect(saved.referenceCode, 'REF');
    expect(saved.participants, isEmpty);
    expect(saved.answers, isEmpty);
    await expectLater(
      agency.fetchParticipants('trip'),
      throwsA(isA<OfflineCacheMiss>()),
    );
    await expectLater(
      agency.decideReservation('reservation', 'confirm'),
      throwsA(isA<ApiException>()),
    );
    expect(backend.requests, hasLength(1));
  });

  test('profile edits invalidate old disk and memory data and offline writes never reach API', () async {
    var name = 'Before';
    final backend = SessionBackend((request) {
      if (request.method == 'PATCH') name = 'After';
      return (200, {'full_name': name});
    });
    addTearDown(backend.client.close);
    final profile = ProfileRepository(backend.client.dio, cache: cache);
    expect((await profile.getTravelerProfile()).fullName, 'Before');
    await profile.updateTravelerProfile(fullName: 'After');
    expect((await profile.getTravelerProfile()).fullName, 'After');
    interfaces = [ConnectivityResult.none];
    await connection.check();
    expect((await profile.getTravelerProfile()).fullName, 'After');
    await expectLater(
      profile.updateTravelerProfile(fullName: 'Offline'),
      throwsA(isA<ApiException>()),
    );
    expect(backend.requests, hasLength(3));
  });
}
