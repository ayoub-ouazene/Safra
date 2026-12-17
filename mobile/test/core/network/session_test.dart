import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/data/repositories/auth_repository.dart';

import '../../support/session_backend.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const stored = {
    'safra.access_token': 'old',
    'safra.refresh_token': 'refresh',
  };
  const rotated = {'access_token': 'new', 'refresh_token': 'rotated'};

  test(
    'real API errors update connection state and retries restore it',
    () async {
      final connection = ConnectivityService(
        initialStatus: SafraConnection.online,
      );
      addTearDown(connection.dispose);
      var status = 503;
      final backend = SessionBackend(
        (_) => (status, {}),
        onConnectionFailure: connection.reportRequestFailure,
        onConnectionSuccess: connection.reportRequestSuccess,
      );
      addTearDown(backend.client.close);
      await expectLater(
        backend.client.get('/trips'),
        throwsA(isA<ApiException>()),
      );
      expect(connection.status, SafraConnection.backendUnavailable);
      status = 200;
      await backend.client.get('/trips');
      expect(connection.status, SafraConnection.online);
      expect(connection.restorations, 1);
    },
  );

  test('concurrent protected requests rotate once and retry with the issued bearer', () async {
    final backend = SessionBackend((request) {
      if (request.path == '/auth/refresh') {
        expect(request.headers['Authorization'], isNull);
        expect(request.data, {'refresh_token': 'refresh'});
        return (200, rotated);
      }
      return (request.headers['Authorization'] == 'Bearer new' ? 200 : 401, {});
    }, stored: stored);
    addTearDown(backend.client.close);
    final results = await Future.wait([
      backend.client.get('/agency/trips'),
      backend.client.dio.get<Map<String, dynamic>>('/me'),
    ]);
    expect(results.every((r) => r.statusCode == 200), isTrue);
    expect(
      backend.requests.where((r) => r.path == '/auth/refresh'),
      hasLength(1),
    );
  });

  test('an account change discards an outstanding response from the previous owner', () async {
    final sent = Completer<void>();
    final finish = Completer<void>();
    final backend = SessionBackend((request) async {
      sent.complete();
      await finish.future;
      return (200, {'agency_name': 'Previous owner'});
    }, stored: stored);
    addTearDown(backend.client.close);
    final denied = expectLater(
      backend.client.get('/agency/me'),
      throwsA(isA<ApiException>()),
    );
    await sent.future;
    await backend.client.saveSession(
      accessToken: 'another-access',
      refreshToken: 'another-refresh',
    );
    finish.complete();
    await denied;
    expect(backend.requests, hasLength(1));
  });

  for (final status in [401, 422, 503]) {
    test('refresh status $status controls credential removal', () async {
      final backend = SessionBackend(
        (r) => (r.path == '/auth/refresh' ? status : 401, {}),
        stored: stored,
      );
      addTearDown(backend.client.close);
      await expectLater(
        backend.client.get('/agency/me'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.statusCode,
            'status',
            status == 422 ? 401 : status,
          ),
        ),
      );
      expect(await backend.client.hasStoredSession(), status == 503);
    });
  }

  test(
    'logout during rotation revokes the rotated token and cancels replay',
    () async {
      final started = Completer<void>();
      final finish = Completer<void>();
      final backend = SessionBackend((r) async {
        if (r.path == '/auth/refresh') {
          started.complete();
          await finish.future;
          return (200, rotated);
        }
        if (r.path == '/auth/logout') return (204, null);
        return (401, {});
      }, stored: stored);
      addTearDown(backend.client.close);
      final rejected = expectLater(
        backend.client.get('/agency/me'),
        throwsA(isA<ApiException>()),
      );
      await started.future;
      final logout = backend.client.logout();
      finish.complete();
      await Future.wait([logout, rejected]);
      expect(await backend.client.hasStoredSession(), isFalse);
      expect(backend.requests.last.data, {'refresh_token': 'rotated'});
      expect(
        backend.requests.where((r) => r.path == '/agency/me'),
        hasLength(1),
      );
    },
  );

  test('server logout failure does not undo local sign-out', () async {
    final backend = SessionBackend(
      (request) => request.path == '/auth/logout' ? (503, {}) : (200, {}),
      stored: stored,
    );
    addTearDown(backend.client.close);

    await backend.client.logout();

    expect(await backend.client.hasStoredSession(), isFalse);
    expect(
      backend.requests.where((request) => request.path == '/auth/logout'),
      hasLength(1),
    );
  });

  for (final role in ['traveler', 'agency']) {
    test(
      'late Google $role registration cannot replace a newer login',
      () async {
        final sent = Completer<void>();
        final response = Completer<TestReply>();
        final discarded = Completer<void>();
        final registrationPath = '/auth/google/register/$role';
        final backend = SessionBackend((request) {
          if (request.path == registrationPath) {
            sent.complete();
            return response.future;
          }
          if (request.path == '/auth/logout') {
            expect(request.data, {'refresh_token': 'stale'});
            discarded.complete();
            return (204, null);
          }
          if (request.path == '/auth/session') {
            return (
              200,
              {
                'user_id': 'current-user',
                'account_type': 'traveler',
                'account_status': 'active',
              },
            );
          }
          return (
            200,
            {
              'access_token': 'current',
              'refresh_token': 'current-refresh',
              'expires_in': 900,
              'account_type': 'traveler',
            },
          );
        });
        addTearDown(backend.client.close);
        final auth = AuthRepository(backend.client);
        final attempt = auth.beginAttempt(isCurrent: () => true);
        final signup = role == 'traveler'
            ? auth.googleRegisterTraveler(
                idToken: 'firebase-token',
                attempt: attempt,
                firstName: 'Test',
                lastName: 'Traveler',
                phone: '0555123456',
                dateOfBirth: '1998-03-12',
                wilaya: '16',
              )
            : auth.googleRegisterAgency(
                idToken: 'firebase-token',
                attempt: attempt,
                agencyName: 'Test Agency',
                contactPhoneE164: '0555123456',
              );
        await sent.future;
        await auth.login(
          email: 'traveler@example.com',
          password: 'test-password',
        );
        response.complete((
          201,
          {
            'access_token': 'stale-access',
            'refresh_token': 'stale',
            'expires_in': 900,
            'account_type': role == 'traveler' ? role : 'agency_owner',
          },
        ));
        expect(await signup, isNull);
        await discarded.future;
        await auth.session();
        expect(
          backend.requests.last.headers['Authorization'],
          'Bearer current',
        );
      },
    );
  }

  test('failed login and external uploads never send a Safra bearer or trigger rotation', () async {
    final backend = SessionBackend(
      (r) => (r.path == '/auth/login' ? 401 : 200, {}),
      stored: stored,
    );
    addTearDown(backend.client.close);
    await expectLater(
      AuthRepository(backend.client)
          .login(email: 'account@example.com', password: 'incorrect'),
      throwsA(isA<ApiException>()),
    );
    await backend.client.uploadExternal(
      'https://media.example/upload',
      data: {},
    );
    expect(backend.requests, hasLength(2));
    expect(
      backend.requests.every((r) => r.headers['Authorization'] == null),
      isTrue,
    );
    expect(await backend.client.hasStoredSession(), isTrue);
  });
}
