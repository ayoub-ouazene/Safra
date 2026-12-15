import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/app/session_cubit.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/state/load_cubit.dart';
import 'package:mobile/core/storage/cache_changes.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/data/repositories/trips_repository.dart';
import 'package:mobile/features/agency/agency_cubits.dart';
import 'package:mobile/features/auth/auth_cubit.dart';
import 'package:mobile/features/explore/trip_explore_cubit.dart';
import 'package:mobile/features/shared_cubits.dart';

import '../support/session_backend.dart';
import '../support/test_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CacheChanges changes;
  setUp(() {
    changes = CacheChanges();
  });
  tearDown(() => changes.dispose());

  blocTest<LoadCubit<int>, LoadState<int>>(
    'refresh retains data on transient errors, then drops it on revoked access',
    build: () {
      var calls = 0;
      return LoadCubit(
        () async => switch (++calls) {
          1 => 42,
          2 => throw const ApiException('Offline', 503),
          _ => throw const ApiException('Forbidden', 403),
        },
        changes,
        'identity',
      );
    },
    act: (c) async {
      await c.ensureLoaded();
      await c.refresh();
      await c.refresh();
    },
    expect: () => [
      isA<LoadState<int>>().having((s) => s.isLoading, 'loading', true),
      isA<LoadState<int>>().having((s) => s.value, 'loaded', 42),
      isA<LoadState<int>>().having(
        (s) => (s.isLoading, s.value),
        'refreshing',
        (true, 42),
      ),
      isA<LoadState<int>>().having((s) => (s.hasError, s.value), 'transient', (
        true,
        42,
      )),
      isA<LoadState<int>>().having((s) => s.isLoading, 'retrying', true),
      isA<LoadState<int>>().having((s) => (s.hasError, s.hasValue), 'revoked', (
        true,
        false,
      )),
    ],
  );

  test('old responses cannot cross accounts or complete after close', () async {
    final requests = <Completer<String>>[];
    final c = LoadCubit<String>(
      () {
        final pending = Completer<String>();
        requests.add(pending);
        return pending.future;
      },
      changes,
      'identity',
    );
    final first = c.ensureLoaded();
    expect(c.ensureLoaded(), same(first));
    changes.resetAccount();
    final next = c.ensureLoaded();
    requests.last.complete('next');
    await next;
    requests.first.complete('previous');
    await first;
    expect(c.state.value, 'next');
    changes.resetAccount();
    expect(c.state.hasValue, isFalse);
    final last = c.ensureLoaded();
    await c.close();
    requests.last.completeError(StateError('late'));
    await last;
    changes.changed('identity');
    expect(requests, hasLength(3));
    expect(c.state.hasError, isFalse);
  });

  test(
    'only the latest search can update results, including a late error',
    () async {
      final first = Completer<TestReply>();
      final started = Completer<void>();
      final backend = SessionBackend((request) {
        if (request.queryParameters['query'] == 'old') {
          started.complete();
          return first.future;
        }
        return (
          200,
          {
            'items': [],
            'total': 0,
            'limit': 20,
            'offset': 0,
            'has_more': false,
          },
        );
      });
      addTearDown(backend.client.close);
      final c = TripExploreCubit(TripsRepository(backend.client.dio));
      addTearDown(c.close);
      final pending = c.load(
        reset: true,
        search: const TripExploreFilters(query: 'old'),
      );
      await started.future;
      await c.load(
        reset: true,
        search: const TripExploreFilters(
          query: 'new',
          departureCode: '16',
          durationDays: 3,
          sortBy: 'price_low_to_high',
        ),
      );
      first.complete((503, {}));
      await pending;
      expect(c.state.status, TripExploreStatus.loaded);
      expect(c.state.filters.query, 'new');
      expect(c.state.error, isNull);
      final params = backend.requests.last.queryParameters;
      expect(params['departure_wilaya_code'], '16');
      expect(params['duration_days'], 3);
      expect(params['sort_by'], 'price_low_to_high');
      expect(params['available_only'], false);
    },
  );

  test('login deduplicates taps and waits for session verification before granting a role', () async {
    final login = Completer<TestReply>();
    final verify = Completer<TestReply>();
    final backend = SessionBackend(
      (r) => r.path == '/auth/login' ? login.future : verify.future,
    );
    addTearDown(backend.client.close);
    final repository = AuthRepository(backend.client);
    final session = SessionCubit(
      backend.client,
      repository,
      checkOnStart: false,
    );
    final auth = AuthCubit(repository);
    addTearDown(session.close);
    addTearDown(auth.close);
    final pending = auth.signIn(
      email: 'test@example.test',
      password: 'fixture',
    );
    await auth.signIn(email: 'test@example.test', password: 'fixture');
    expect(auth.state.isSubmitting, isTrue);
    login.complete((
      200,
      {
        'access_token': 'access',
        'refresh_token': 'refresh',
        'account_type': 'agency_owner',
        'expires_in': 600,
      },
    ));
    await pending;
    expect(auth.state.status, AuthStatus.succeeded);
    expect(session.status, SessionState.checking);
    expect(
      backend.requests.where((r) => r.path == '/auth/login'),
      hasLength(1),
    );
    final verified = session.stream.firstWhere(
      (s) => s.status == SessionState.traveler,
    );
    verify.complete((
      200,
      {
        'user_id': 'one',
        'account_type': 'traveler',
        'account_status': 'active',
      },
    ));
    expect((await verified).userId, 'one');
    expect(backend.requests.last.headers['Authorization'], 'Bearer access');
    var detached = false;
    await session.logout(
      detachDevice: () async {
        detached = true;
      },
      localOnly: true,
    );
    expect(detached, isTrue);
    expect(session.status, SessionState.guest);
    expect(await backend.client.hasStoredSession(), isFalse);
  });

  test(
    'agency save, publish and cancel refresh a real cached list once per write',
    () async {
      var status = 'draft';
      var reads = 0;
      final trip = {
        'id': 'trip-1',
        'title': 'Timimoun Trek',
        'description': 'A desert trip',
        'category_code': 'sahara',
        'departure_wilaya_code': '16',
        'departure_city': 'Algiers',
        'departure_location': 'Ruisseau',
        'destination_wilaya_code': '01',
        'destination_city': 'Adrar',
        'destination_location': 'Timimoun',
        'starts_at': '2026-12-01T08:00:00Z',
        'ends_at': '2026-12-02T18:00:00Z',
        'duration_days': 2,
        'capacity': 20,
        'allow_companions': false,
        'max_participants_per_reservation': 1,
        'included_services': <String>[],
        'excluded_services': <String>[],
        'status': 'published',
        'price_per_person_dzd': '10000.00',
      };
      final backend = SessionBackend((r) {
        if (r.method == 'GET') {
          reads++;
          return (
            200,
            [
              {...trip, 'status': status},
            ],
          );
        }
        if (r.path.endsWith('/publish')) status = 'published';
        if (r.path.endsWith('/cancel')) status = 'cancelled';
        return (200, {...trip, 'status': status});
      });
      addTearDown(backend.client.close);
      final services = TestServices(apiClient: backend.client);
      addTearDown(services.dispose);
      await services.session.check();
      services.session.setStateForTest(SessionState.agency, 'owner');
      final list = AgencyTripsCubit(services.agencyTrips, services.changes);
      final actions = AgencyActionsCubit(
        () => services.agencyRepository,
        services.changes,
      );
      addTearDown(list.close);
      addTearDown(actions.close);
      await list.ensureLoaded();
      await actions.saveTrip(null, {'title': 'Timimoun Trek'});
      await list.ensureLoaded();
      await actions.saveTrip('trip-1', {'capacity': 20});
      await list.ensureLoaded();
      await actions.publishTrip('trip-1');
      await list.ensureLoaded();
      expect(list.state.value!.single.status, 'published');
      await actions.cancelTrip('trip-1');
      await list.ensureLoaded();
      expect(list.state.value!.single.status, 'cancelled');
      expect(reads, 5);
      expect(
        backend.requests.where((r) => r.method != 'GET').map((r) => r.method),
        ['POST', 'PATCH', 'POST', 'POST'],
      );
      services.session.signedOut();
      expect(list.state.hasValue, isFalse);
      await expectLater(
        actions.publishTrip('trip-1'),
        throwsA(isA<ApiException>()),
      );
      expect(actions.state.error, isA<ApiException>());
    },
  );

  test('submit, edit and withdraw preserve request fields and invalidate the traveler list', () async {
    final backend = SessionBackend((r) {
      if (r.method == 'GET') return (200, []);
      return (
        200,
        {
          'id': 'booking',
          'reference_code': 'S1',
          'status': 'pending_review',
          'seat_count': 1,
          'submitted_at': '2026-12-15T09:00:00Z',
          'next_action': 'wait',
          'trip': {
            'id': 'trip',
            'title': 'Dunes',
            'destination_city': 'Adrar',
            'starts_at': '2027-01-10T08:00:00Z',
            'ends_at': '2027-01-11T08:00:00Z',
          },
        },
      );
    });
    addTearDown(backend.client.close);
    final services = TestServices(apiClient: backend.client);
    addTearDown(services.dispose);
    await services.session.check();
    services.session.setStateForTest(SessionState.traveler, 'traveler');
    final c = ReservationsCubit(
      services.reservationsRepository,
      services.myReservations,
      services.changes,
    );
    addTearDown(c.close);
    await c.ensureLoaded();
    final submitted = await c.submit(
      tripId: 'trip',
      formVersionId: 'v1',
      participants: [
        {'full_name': 'Test'},
      ],
      bookingAnswers: [],
      participantAnswers: [],
      idempotencyKey: 'unique',
    );
    await c.ensureLoaded();
    await c.edit(
      reservationId: submitted.id,
      formVersionId: 'v1',
      participants: [
        {'full_name': 'Updated'},
      ],
      bookingAnswers: [],
      participantAnswers: [],
    );
    await c.ensureLoaded();
    await c.withdraw(submitted.id);
    await c.ensureLoaded();
    final writes = backend.requests.where((r) => r.method != 'GET').toList();
    expect(writes.map((r) => r.path), [
      '/trips/trip/reservations',
      '/reservations/booking',
      '/reservations/booking/withdraw',
    ]);
    expect(writes.first.data['idempotency_key'], 'unique');
    expect(writes[1].data['participants'].single['full_name'], 'Updated');
    expect(backend.requests.where((r) => r.method == 'GET'), hasLength(4));
    expect(c.state.value, isEmpty);
  });
}
