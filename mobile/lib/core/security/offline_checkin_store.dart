import 'dart:convert';
import 'dart:io' show Platform;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/services.dart';

import '../network/api_config.dart';

final offlineCheckinStoreProvider = Provider<OfflineCheckinStore>(
  (ref) => OfflineCheckinStore(),
);

class OfflineCheckinStore {
  OfflineCheckinStore([
    this._storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(
        storageNamespace: 'safra_offline_checkin',
        resetOnError: false,
      ),
    ),
  ]);

  final FlutterSecureStorage _storage;
  static const _androidStorage = MethodChannel('com.safra.app/checkin_storage');
  static final _environment = sha256
      .convert(utf8.encode(ApiConfig.baseUrl))
      .toString();
  Future<void> _writes = Future.value();
  bool _needsFlush = false;

  String _prefix(String owner) => 'safra.offline-checkin.$_environment.$owner.';
  String _key(String owner, String tripId) => '${_prefix(owner)}$tripId';

  Future<Map<String, dynamic>> read(String owner, String tripId) async {
    await _writes;
    return _decode(await _storage.read(key: _key(owner, tripId)));
  }

  Future<Map<String, Map<String, dynamic>>> trips(String owner) async {
    await _writes;
    final prefix = _prefix(owner);
    final values = await _storage.readAll();
    return {
      for (final entry in values.entries)
        if (entry.key.startsWith(prefix))
          entry.key.substring(prefix.length): _decode(entry.value),
    };
  }

  Future<T> update<T>(
    String owner,
    String tripId,
    T Function(Map<String, dynamic> data) change,
  ) {
    final key = _key(owner, tripId);
    final result = _writes.then((_) async {
      final previous = await _storage.read(key: key);
      final data = _decode(previous);
      final value = change(data);
      final encoded = jsonEncode(data);
      if (encoded != (previous ?? '{}')) {
        _needsFlush = !kIsWeb && Platform.isAndroid;
        await _storage.write(key: key, value: encoded);
      }
      if (_needsFlush) {
        await _androidStorage.invokeMethod<void>('flush');
        _needsFlush = false;
      }
      return value;
    });
    _writes = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  static Map<String, dynamic> _decode(String? value) =>
      value == null ? {} : jsonDecode(value) as Map<String, dynamic>;
}
