import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/security/token_storage.dart';
import '../models/auth_models.dart';

class AuthRepository {
  AuthRepository(Object clientOrDio, [TokenStorage? legacyTokenStorage])
    : _client = clientOrDio is ApiClient
          ? clientOrDio
          : ApiClient(
              dio: clientOrDio as Dio,
              tokenStorage: legacyTokenStorage,
            );

  final ApiClient _client;

  Future<AuthResponse> registerTraveler({
    required String email,
    required String password,
    required String fullName,
  }) => _authenticate('/auth/register/traveler', {
    'email': email,
    'password': password,
    'full_name': fullName,
  });

  Future<AuthResponse> registerAgency({
    required String email,
    required String password,
    required String agencyName,
    required String contactPhoneE164,
  }) => _authenticate('/auth/register/agency', {
    'email': email,
    'password': password,
    'agency_name': agencyName,
    'contact_phone_e164': contactPhoneE164,
  });

  Future<AuthResponse> login({
    required String email,
    required String password,
  }) => _authenticate('/auth/login', {'email': email, 'password': password});

  Future<AuthResponse> _authenticate(
    String path,
    Map<String, String> data,
  ) async {
    final response = await _client.post(
      path,
      data: data,
      options: Options(extra: {'skipAuth': true}),
    );
    final auth = AuthResponse.fromJson(response.data as Map<String, dynamic>);
    await _client.saveSession(
      accessToken: auth.accessToken,
      refreshToken: auth.refreshToken,
    );
    return auth;
  }

  Future<SessionInfo> session() async {
    final response = await _client.get('/auth/session');
    return SessionInfo.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> logout() => _client.logout();
}