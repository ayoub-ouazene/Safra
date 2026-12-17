import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  const TokenStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _accessKey = 'safra.access_token';
  static const _refreshKey = 'safra.refresh_token';
  static const _registrationKey = 'safra.pending_registration';
  final FlutterSecureStorage _storage;

  Future<String?> readAccessToken() => _storage.read(key: _accessKey);

  Future<String?> readRefreshToken() => _storage.read(key: _refreshKey);
  Future<String?> readPendingRegistration() =>
      _storage.read(key: _registrationKey);
  Future<void> savePendingRegistration(String value) =>
      _storage.write(key: _registrationKey, value: value);
  Future<void> clearPendingRegistration() =>
      _storage.delete(key: _registrationKey);

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _storage.delete(key: _accessKey);
    await _storage.write(key: _refreshKey, value: refreshToken);
    await _storage.write(key: _accessKey, value: accessToken);
  }

  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }
}
