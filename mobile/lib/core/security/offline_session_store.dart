import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../data/models/auth_models.dart';

class OfflineSessionStore {
  const OfflineSessionStore([this._storage = const FlutterSecureStorage()]);

  static const _key = 'safra.last_verified_identity';
  final FlutterSecureStorage _storage;

  Future<void> save(SessionInfo session) => _storage.write(
    key: _key,
    value: jsonEncode({
      'user_id': session.userId,
      'account_type': session.accountType,
      'account_status': session.accountStatus,
      'google_uid': session.googleUid,
    }),
  );

  Future<SessionInfo?> readForAccessToken(String? accessToken) =>
      _readForAccessToken(accessToken, allowExpiredAgency: false);

  Future<SessionInfo?> readAgencyForExpiredAccessToken(String? accessToken) =>
      _readForAccessToken(accessToken, allowExpiredAgency: true);

  Future<SessionInfo?> _readForAccessToken(
    String? accessToken, {
    bool allowExpiredAgency = false,
  }) async {
    if (accessToken == null || accessToken.isEmpty) return null;
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      final session = SessionInfo.fromJson(
        jsonDecode(raw) as Map<String, dynamic>,
      );
      final payload = _payload(accessToken);
      final expiresAt = expirationOf(accessToken);
      if (payload?['sub'] != session.userId ||
          expiresAt == null ||
          (!expiresAt.isAfter(DateTime.now().toUtc()) &&
              !(allowExpiredAgency && session.accountType == 'agency_owner'))) {
        return null;
      }
      return session.accountStatus == 'active' ? session : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() => _storage.delete(key: _key);

  static DateTime? expirationOf(String token) {
    final exp = _payload(token)?['exp'];
    return exp is num
        ? DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000, isUtc: true)
        : null;
  }

  static Map<String, dynamic>? _payload(String token) {
    try {
      final pieces = token.split('.');
      if (pieces.length != 3) return null;
      return jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(pieces[1]))),
      ) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}
