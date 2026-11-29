import 'package:dio/dio.dart';

import '../../core/storage/token_storage.dart';
import '../models/auth_models.dart';

class AuthRepository {
  const AuthRepository(this._dio, this._tokenStorage);

  final Dio _dio;
  final TokenStorage _tokenStorage;

  Future<AuthResponse> registerTraveler({
    required String email,
    required String password,
    required String fullName,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/register/traveler',
      data: {'email': email, 'password': password, 'full_name': fullName},
    );
    final auth = AuthResponse.fromJson(response.data!);
    await _tokenStorage.saveTokens(
      accessToken: auth.accessToken,
      refreshToken: auth.refreshToken,
    );
    return auth;
  }

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    final auth = AuthResponse.fromJson(response.data!);
    await _tokenStorage.saveTokens(
      accessToken: auth.accessToken,
      refreshToken: auth.refreshToken,
    );
    return auth;
  }

  Future<SessionInfo> session() async {
    final response = await _dio.get<Map<String, dynamic>>('/auth/session');
    return SessionInfo.fromJson(response.data!);
  }

  Future<void> logout() async {
    try {
      final refreshToken = await _tokenStorage.readRefreshToken();
      if (refreshToken != null) {
        await _dio.post<void>(
          '/auth/logout',
          data: {'refresh_token': refreshToken},
        );
      }
    } finally {
      await _tokenStorage.clear();
    }
  }
}
