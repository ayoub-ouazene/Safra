import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/session_gate.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/security/offline_checkin_store.dart';
import 'package:mobile/core/security/offline_session_store.dart';
import 'package:mobile/core/security/token_storage.dart';
import 'package:mobile/data/models/auth_models.dart';
import 'package:mobile/data/repositories/auth_repository.dart';

class _Tokens extends TokenStorage {
  _Tokens(this.access);
  String? access;
  @override
  Future<String?> readAccessToken() async => access;
  @override
  Future<String?> readRefreshToken() async => null;
  @override
  Future<void> clear() async => access = null;
}

class _StoredIdentity extends OfflineSessionStore {
  _StoredIdentity(this.identity);
  SessionInfo? identity;
  @override
  Future<SessionInfo?> readForAccessToken(String? accessToken) async =>
      accessToken == 'valid' ? identity : null;
  @override
  Future<void> clear() async => identity = null;
}

class _UnavailableAuth extends AuthRepository {
  _UnavailableAuth(super.clientOrDio);
  @override
  Future<SessionInfo> session() async =>
      throw const ApiException('Unavailable', null);
}

class _RejectedAuth extends AuthRepository {
  _RejectedAuth(super.clientOrDio);
  @override
  Future<SessionInfo> session() async =>
      throw const ApiException('Expired', 401);
}

void main() {
  test(
    'previously verified account restores during outage and signs out locally',
    () async {
      final tokens = _Tokens('valid');
      final identity = _StoredIdentity(
        const SessionInfo(
          userId: 'traveler-1',
          accountType: 'traveler',
          accountStatus: 'active',
        ),
      );
      final client = ApiClient(tokenStorage: tokens);
      addTearDown(client.close);
      final gate = SessionGate(
        client,
        _UnavailableAuth(client),
        checkOnStart: false,
        tokenStorage: tokens,
        offlineStore: identity,
      );
      addTearDown(gate.dispose);
      await gate.check();
      expect(gate.state, SessionState.traveler);
      expect(gate.userId, 'traveler-1');
      await client.clearSession();
      await Future<void>.delayed(Duration.zero);
      expect(gate.state, SessionState.guest);
      expect(identity.identity, isNull);
      expect(tokens.access, isNull);
    },
  );

  test('outage without a recognized account does not grant access', () async {
    final tokens = _Tokens('unrecognized');
    final identity = _StoredIdentity(null);
    final client = ApiClient(tokenStorage: tokens);
    addTearDown(client.close);
    final gate = SessionGate(
      client,
      _UnavailableAuth(client),
      checkOnStart: false,
      tokenStorage: tokens,
      offlineStore: identity,
    );
    addTearDown(gate.dispose);
    await gate.check();
    expect(gate.state, SessionState.unavailable);
    expect(gate.userId, isNull);
  });

  test('revalidation keeps the screen visible for an outage and rejects a revoked session', () async {
    final tokens = _Tokens('valid');
    final identity = _StoredIdentity(
      const SessionInfo(
        userId: 'traveler-1',
        accountType: 'traveler',
        accountStatus: 'active',
      ),
    );
    final client = ApiClient(tokenStorage: tokens);
    addTearDown(client.close);
    final gate = SessionGate(
      client,
      _UnavailableAuth(client),
      checkOnStart: false,
      tokenStorage: tokens,
      offlineStore: identity,
    )..setStateForTest(SessionState.traveler);
    addTearDown(gate.dispose);
    final states = <SessionState>[];
    gate.addListener(() => states.add(gate.state));
    await gate.check(keepCurrentState: true);
    expect(gate.state, SessionState.traveler);
    expect(states, isNot(contains(SessionState.checking)));

    final rejected = SessionGate(
      client,
      _RejectedAuth(client),
      checkOnStart: false,
      tokenStorage: tokens,
      offlineStore: identity,
    )..setStateForTest(SessionState.traveler);
    addTearDown(rejected.dispose);
    await rejected.check(keepCurrentState: true);
    expect(rejected.state, SessionState.guest);
    expect(tokens.access, isNull);
  });

  test('JWT expiration is read in UTC for offline session checks', () {
    final expiry = DateTime.now().toUtc().add(const Duration(minutes: 10));
    final payload = base64Url.encode(
      utf8.encode(
        jsonEncode({
          'sub': 'traveler-1',
          'exp': expiry.millisecondsSinceEpoch ~/ 1000,
        }),
      ),
    );
    final token = '${base64Url.encode(utf8.encode('{}'))}.$payload.signature';
    final parsed = OfflineSessionStore.expirationOf(token);
    expect(parsed, isNotNull);
    expect(parsed!.difference(expiry).inSeconds.abs(), lessThan(2));
    expect(OfflineSessionStore.expirationOf('invalid'), isNull);
  });

  test(
    'an expired agency login restores only prepared offline check-in',
    () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      FlutterSecureStorage.setMockInitialValues({});
      const identity = OfflineSessionStore();
      final checkin = OfflineCheckinStore();
      final now = DateTime.now().toUtc();
      final payload = base64Url.encode(
        utf8.encode(
          jsonEncode({
            'sub': 'owner',
            'exp':
                now
                    .subtract(const Duration(minutes: 2))
                    .millisecondsSinceEpoch ~/
                1000,
          }),
        ),
      );
      final tokens = _Tokens('header.$payload.signature');
      final client = ApiClient(tokenStorage: tokens);
      await identity.save(
        const SessionInfo(
          userId: 'owner',
          accountType: 'agency_owner',
          accountStatus: 'active',
        ),
      );
      final gate = SessionGate(
        client,
        _UnavailableAuth(client),
        checkOnStart: false,
        tokenStorage: tokens,
        offlineStore: identity,
        checkinStore: checkin,
      );
      addTearDown(client.close);
      addTearDown(gate.dispose);
      await gate.check();
      expect(gate.state, SessionState.unavailable);
      await checkin.update('other', 'trip', (data) {
        data['expires_at'] = now
            .add(const Duration(hours: 1))
            .toIso8601String();
      });
      await gate.check();
      expect(gate.state, SessionState.unavailable);
      await checkin.update('owner', 'trip', (data) {
        data['expires_at'] = now
            .add(const Duration(hours: 1))
            .toIso8601String();
      });
      await gate.check();
      expect(gate.state, SessionState.agencyCheckin);
      expect(gate.userId, 'owner');
      await client.clearSession();
      expect(gate.state, SessionState.guest);
      expect(gate.userId, isNull);
    },
  );
}
