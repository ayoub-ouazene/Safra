import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/core/security/offline_checkin_store.dart';
import 'package:mobile/features/agency/checkin/checkin_repository.dart';
import 'package:mobile/features/agency/checkin/offline_checkin.dart';

String _hash(String text) => sha256.convert(utf8.encode(text)).toString();
String _code(String id) => 'SP1.${id * 32}.${'A' * 43}';

class _CheckinApi extends CheckinRepository {
  _CheckinApi() : super(ApiClient(dio: Dio()));

  final rosters = <String, Map<String, dynamic>>{};
  final operations = <Map<String, dynamic>>[];
  Future<String> Function()? reply;

  @override
  Future<Map<String, dynamic>> prepareOffline(String tripId) async =>
      rosters[tripId]!;

  @override
  Future<String> synchronizeOffline(
    String tripId,
    Map<String, dynamic> operation,
  ) async {
    operations.add(Map.of(operation));
    return reply == null ? 'checked_in' : reply!();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _CheckinApi api;
  late DateTime now;
  late String? owner;
  late bool connected;

  OfflineCheckin service() {
    final instance = OfflineCheckin(
      repository: api,
      store: OfflineCheckinStore(),
      owner: () => owner,
      maySynchronize: () => connected,
      now: () => now,
    );
    addTearDown(instance.dispose);
    return instance;
  }

  void roster(
    String trip,
    List<String> codes, {
    List<String> checkedIn = const [],
  }) {
    final snapshot = '$trip-signed-snapshot';
    api.rosters[trip] = {
      'trip_title': trip,
      'snapshot': snapshot,
      'prepared_at': now.toIso8601String(),
      'expires_at': now.add(const Duration(hours: 24)).toIso8601String(),
      'tickets': [
        for (final code in codes)
          {
            'fingerprint': _hash(_hash('$snapshot:$code')),
            'checked_in': checkedIn.contains(code),
          },
      ],
    };
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    api = _CheckinApi();
    now = DateTime.utc(2027);
    owner = 'owner-one';
    connected = true;
    addTearDown(api.client.close);
  });

  test('prepared scanner recognizes companions, rejects invalid codes and survives restart', () async {
    final primary = _code('1');
    final companion = _code('2');
    final secondCompanion = _code('3');
    final wrongTrip = _code('4');
    roster(
      'trip-a',
      [primary, companion, secondCompanion],
      checkedIn: [primary],
    );
    roster('trip-b', [wrongTrip]);
    final first = service();
    expect(await first.scan('trip-a', companion), LocalScanResult.unavailable);
    await first.prepare('trip-a');
    await first.prepare('trip-b');
    connected = false;
    final restarted = service();
    expect((await restarted.status('trip-a')).tickets, 3);
    expect(await restarted.scan('trip-a', primary), LocalScanResult.duplicate);
    expect(await restarted.scan('trip-a', wrongTrip), LocalScanResult.invalid);
    expect(
      await restarted.scan('trip-a', companion.split('.')[1]),
      LocalScanResult.invalid,
    );
    final forged = '${companion.substring(0, companion.length - 1)}B';
    expect(await restarted.scan('trip-a', forged), LocalScanResult.invalid);
    expect(
      await restarted.scan('trip-a', '$companion\n'),
      LocalScanResult.invalid,
    );
    expect(
      await Future.wait([
        restarted.scan('trip-a', companion),
        restarted.scan('trip-a', companion),
      ]),
      [LocalScanResult.recorded, LocalScanResult.duplicate],
    );
    expect(
      await restarted.scan('trip-a', secondCompanion),
      LocalScanResult.recorded,
    );
    final afterRestart = service();
    expect((await afterRestart.status('trip-a')).pending, 2);
    expect((await afterRestart.status('trip-a')).serverConfirmed, 1);
    expect(
      await afterRestart.scan('trip-a', companion),
      LocalScanResult.duplicate,
    );
    final stored = jsonEncode(await const FlutterSecureStorage().readAll());
    expect(stored, isNot(contains('SP1.')));
    expect(stored, isNot(contains(companion)));
  });

  test(
    'account and trip isolation preserve an expired roster’s outbox',
    () async {
      final code = _code('1');
      roster('trip', [code]);
      final scanner = service();
      await scanner.prepare('trip');
      expect(await scanner.scan('trip', code), LocalScanResult.recorded);
      owner = null;
      expect(await scanner.trips(), isEmpty);
      expect(await scanner.scan('trip', code), LocalScanResult.unavailable);
      owner = 'owner-two';
      expect((await scanner.status('trip')).pending, 0);
      await scanner.synchronize();
      expect(api.operations, isEmpty);
      owner = 'owner-one';
      now = now.add(const Duration(hours: 24));
      expect(await scanner.scan('trip', code), LocalScanResult.unavailable);
      expect((await scanner.status('trip')).pending, 1);
      expect((await scanner.status('other-trip')).tickets, 0);
    },
  );

  test(
    'reconnection retries an identical operation and retains conflicts',
    () async {
      final codes = [_code('1'), _code('2')];
      roster('trip', codes);
      final scanner = service();
      await scanner.prepare('trip');
      for (final code in codes) {
        expect(await scanner.scan('trip', code), LocalScanResult.recorded);
      }
      connected = false;
      await scanner.synchronize();
      expect(api.operations, isEmpty);
      connected = true;
      api.reply = () async => throw const ApiException('Response lost', null);
      await expectLater(scanner.synchronize(), throwsA(isA<ApiException>()));
      expect((await scanner.status('trip')).pending, 2);
      api.reply = () async => api.operations.length == 2
          ? 'already_checked_in'
          : 'attendance_changed';
      final restarted = service();
      await Future.wait([restarted.synchronize(), restarted.synchronize()]);
      expect(api.operations.length, 3);
      expect(api.operations[0], api.operations[1]);
      final saved = await restarted.status('trip');
      expect(saved.pending, 0);
      expect(saved.synchronized, 1);
      expect(saved.serverConfirmed, 1);
      expect(saved.conflicts.single.$2, 'attendance_changed');
      expect((await service().status('trip')).conflicts, saved.conflicts);
    },
  );
}
