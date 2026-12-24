import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../app/session_gate.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_client_provider.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/security/offline_checkin_store.dart';
import 'checkin_repository.dart';

final checkinRepositoryProvider = Provider<CheckinRepository>(
  (ref) => CheckinRepository(ref.watch(apiClientProvider)),
);

final offlineCheckinProvider = Provider<OfflineCheckin>((ref) {
  final gate = ref.watch(sessionGateProvider);
  final repository = ref.watch(checkinRepositoryProvider);
  final connection = ref.watch(connectivityServiceProvider);
  final service = OfflineCheckin(
    repository: repository,
    store: ref.watch(offlineCheckinStoreProvider),
    owner: () =>
        gate.state == SessionState.agency ||
            gate.state == SessionState.agencyCheckin
        ? gate.userId
        : null,
    maySynchronize: () =>
        gate.state == SessionState.agency && connection.canUseBackend,
  );
  ref.onDispose(service.dispose);
  return service;
});

final offlineCheckinStatusProvider = FutureProvider.autoDispose
    .family<OfflineCheckinStatus, String>((ref, tripId) {
      final service = ref.watch(offlineCheckinProvider);
      service.addListener(ref.invalidateSelf);
      ref.onDispose(() => service.removeListener(ref.invalidateSelf));
      final gate = ref.watch(sessionGateProvider);
      gate.addListener(ref.invalidateSelf);
      ref.onDispose(() => gate.removeListener(ref.invalidateSelf));
      return service.status(tripId);
    });

final offlineCheckinTripsProvider = FutureProvider.autoDispose((ref) {
  final gate = ref.watch(sessionGateProvider);
  gate.addListener(ref.invalidateSelf);
  ref.onDispose(() => gate.removeListener(ref.invalidateSelf));
  return ref.watch(offlineCheckinProvider).trips();
});

enum LocalScanResult { recorded, duplicate, invalid, unavailable }

class OfflineCheckinStatus {
  OfflineCheckinStatus(Map<String, dynamic> data, {this.owner})
    : title = data['title'] as String?,
      preparedAt = DateTime.tryParse(data['prepared_at'] as String? ?? ''),
      expiresAt = DateTime.tryParse(data['expires_at'] as String? ?? ''),
      tickets = _tickets(data).length,
      serverConfirmed = _tickets(data).values.where((value) => value).length,
      pending = _operations(data)
          .where((item) => item['result'] == null)
          .length,
      synchronized = data['synchronized'] as int? ?? 0,
      conflicts = [
        for (final item in _operations(data))
          if (item['result'] case final String reason)
            (DateTime.parse(item['recorded_at'] as String), reason),
      ];

  final String? title;
  final String? owner;
  final DateTime? preparedAt;
  final DateTime? expiresAt;
  final int tickets;
  final int serverConfirmed;
  final int pending;
  final int synchronized;
  final List<(DateTime, String)> conflicts;

  bool usableAt(DateTime now) =>
      preparedAt != null &&
      !now.isBefore(preparedAt!) &&
      (expiresAt?.isAfter(now) ?? false);
}

Map<String, bool> _tickets(Map<String, dynamic> data) =>
    ((data['tickets'] as Map<String, dynamic>?) ?? {}).cast<String, bool>();

List<Map<String, dynamic>> _operations(Map<String, dynamic> data) =>
    ((data['operations'] as List?) ?? []).cast<Map<String, dynamic>>();

String _digest(String value) => sha256.convert(utf8.encode(value)).toString();

class OfflineCheckin extends ChangeNotifier {
  OfflineCheckin({
    required this._repository,
    required this._store,
    required this._owner,
    required this._maySynchronize,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final CheckinRepository _repository;
  final OfflineCheckinStore _store;
  final String? Function() _owner;
  final bool Function() _maySynchronize;
  final DateTime Function() _now;
  static final _ticket = RegExp(r'^SP1\.([0-9a-f]{32})\.[A-Za-z0-9_-]{43}$');
  Future<void>? _synchronizing;
  (String, int)? _syncAccount;
  bool _disposed = false;

  bool get synchronizing => _synchronizing != null;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<OfflineCheckinStatus> status(String tripId) async {
    final owner = _owner();
    final data = owner == null
        ? <String, dynamic>{}
        : await _store.read(owner, tripId);
    return _owner() == owner
        ? OfflineCheckinStatus(data, owner: owner)
        : OfflineCheckinStatus({});
  }

  Future<Map<String, OfflineCheckinStatus>> trips() async {
    final owner = _owner();
    if (owner == null) return {};
    final data = await _store.trips(owner);
    if (_owner() != owner) return {};
    return data.map(
      (id, trip) => MapEntry(id, OfflineCheckinStatus(trip, owner: owner)),
    );
  }

  Future<void> prepare(String tripId) async {
    final owner = _owner();
    if (owner == null) return;
    final generation = _repository.client.sessionGeneration;
    final roster = await _repository.prepareOffline(tripId);
    if (!_sameSession(owner, generation)) return;
    final tickets = roster['tickets'] as List<dynamic>;
    final fingerprints = {
      for (final ticket in tickets)
        ticket['fingerprint'] as String: ticket['checked_in'] as bool,
    };
    if (fingerprints.length != tickets.length) {
      throw const FormatException('Duplicate ticket fingerprint');
    }
    await _store.update(owner, tripId, (data) {
      if (!_sameSession(owner, generation)) return;
      data.addAll({
        'title': roster['trip_title'],
        'prepared_at': roster['prepared_at'],
        'expires_at': roster['expires_at'],
        'snapshot': roster['snapshot'],
        'tickets': fingerprints,
      });
    });
    _changed();
  }

  Future<void> invalidateRoster(String tripId) async {
    final owner = _owner();
    if (owner == null) return;
    await _store.update(owner, tripId, (data) {
      data.remove('snapshot');
      data.remove('expires_at');
      data.remove('tickets');
    });
    _changed();
  }

  Future<void> confirmLiveScan(String tripId, String rawCode) async {
    final owner = _owner();
    if (owner == null ||
        (await _store.read(owner, tripId))['snapshot'] == null) {
      return;
    }
    await _store.update(owner, tripId, (data) {
      if (data['snapshot'] case final String snapshot) {
        final fingerprint = _digest(_digest('$snapshot:$rawCode'));
        final tickets = _tickets(data);
        if (tickets.containsKey(fingerprint)) tickets[fingerprint] = true;
      }
    });
    _changed();
  }

  Future<LocalScanResult> scan(String tripId, String rawCode) async {
    final owner = _owner();
    if (owner == null) return LocalScanResult.unavailable;
    final match = _ticket.firstMatch(rawCode);
    if (match == null || match.end != rawCode.length) {
      return LocalScanResult.invalid;
    }
    final passId = match[1]!;
    final generation = _repository.client.sessionGeneration;
    final result = await _store.update(owner, tripId, (data) {
      final now = _now().toUtc();
      if (!_sameSession(owner, generation) ||
          !OfflineCheckinStatus(data).usableAt(now)) {
        return LocalScanResult.unavailable;
      }
      final snapshot = data['snapshot'] as String;
      final proof = _digest('$snapshot:$rawCode');
      final fingerprint = _digest(proof);
      final previouslyCheckedIn = _tickets(data)[fingerprint];
      if (previouslyCheckedIn == null) return LocalScanResult.invalid;
      final operations = _operations(data);
      if (previouslyCheckedIn ||
          operations.any(
            (item) =>
                item['pass_id'] == passId &&
                (item['result'] == null || item['snapshot'] == snapshot),
          )) {
        return LocalScanResult.duplicate;
      }
      data['operations'] = [
        ...operations,
        {
          'operation_id': const Uuid().v4(),
          'pass_id': passId,
          'snapshot': snapshot,
          'proof': proof,
          'recorded_at': now.toIso8601String(),
        },
      ];
      return LocalScanResult.recorded;
    });
    if (result == LocalScanResult.recorded) _changed();
    return result;
  }

  Future<void> synchronize() {
    final owner = _owner();
    if (_disposed || owner == null || !_maySynchronize()) return Future.value();
    final generation = _repository.client.sessionGeneration;
    final account = (owner, generation);
    if (_synchronizing case final current?) {
      if (_syncAccount == account) return current;
      return current
          .then<void>((_) {}, onError: (Object _) {})
          .then(
            (_) => _sameSession(owner, generation)
                ? synchronize()
                : Future.value(),
          );
    }
    final future = _synchronize(owner, generation).whenComplete(() {
      _synchronizing = null;
      _syncAccount = null;
      _changed();
    });
    _syncAccount = account;
    _synchronizing = future;
    _changed();
    return future;
  }

  Future<void> _synchronize(String owner, int generation) async {
    final trips = await _store.trips(owner);
    for (final MapEntry(key: tripId, value: data) in trips.entries) {
      for (final item in _operations(data)) {
        if (item['result'] != null) continue;
        if (!_sameSession(owner, generation) || !_maySynchronize()) return;
        final id = item['operation_id'];
        final snapshot = item['snapshot'];
        final proof = item['proof'] as String;
        String result;
        try {
          result = await _repository.synchronizeOffline(tripId, {
            'operation_id': id,
            'pass_id': item['pass_id'],
            'snapshot': snapshot,
            'proof': proof,
          });
        } on ApiException catch (error) {
          if (![404, 409, 422].contains(error.statusCode)) rethrow;
          result = error.statusCode == 404
              ? 'trip_unavailable'
              : 'operation_conflict';
        }
        if (!_sameSession(owner, generation)) return;
        await _store.update(owner, tripId, (current) {
          final operations = _operations(current);
          final index = operations.indexWhere(
            (item) => item['operation_id'] == id,
          );
          if (index < 0) return;
          if (result == 'checked_in' || result == 'already_checked_in') {
            operations.removeAt(index);
            current['synchronized'] =
                (current['synchronized'] as int? ?? 0) + 1;
            if (current['snapshot'] == snapshot) {
              _tickets(current)[_digest(proof)] = true;
            }
          } else {
            operations[index] = {
              'operation_id': id,
              'recorded_at': item['recorded_at'],
              'result': result,
            };
            if (current['snapshot'] == snapshot &&
                const {
                  'session_closed',
                  'trip_unavailable',
                  'invalid_snapshot',
                }.contains(result)) {
              current.remove('expires_at');
              current.remove('tickets');
              current.remove('snapshot');
            } else if (current['snapshot'] == snapshot) {
              _tickets(current).remove(_digest(proof));
            }
          }
        });
        _changed();
      }
    }
  }

  bool _sameSession(String owner, int generation) =>
      !_disposed &&
      _owner() == owner &&
      _repository.client.sessionGeneration == generation;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
