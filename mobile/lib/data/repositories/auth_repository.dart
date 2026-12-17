import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/security/token_storage.dart';
import '../models/auth_models.dart';
import '../models/email_registration_models.dart';

class AuthRepository {
  AuthRepository(Object clientOrDio, [TokenStorage? legacyTokenStorage])
    : _client = clientOrDio is ApiClient
          ? clientOrDio
          : ApiClient(
              dio: clientOrDio as Dio,
              tokenStorage: legacyTokenStorage,
            );

  final ApiClient _client;

  Future<RegistrationStart> registerTraveler({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
    required String dateOfBirth,
    required String wilaya,
    String locale = 'en',
  }) => _startRegistration('/auth/register/traveler', locale, {
    'email': email,
    'password': password,
    'first_name': firstName,
    'last_name': lastName,
    'phone_e164': phone,
    'date_of_birth': dateOfBirth,
    'home_wilaya_code': wilaya,
  });

  Future<RegistrationStart> registerAgency({
    required String email,
    required String password,
    required String agencyName,
    required String contactPhoneE164,
    String? wilayaCode,
    String? city,
    String? address,
    String? description,
    String? website,
    String locale = 'en',
  }) => _startRegistration('/auth/register/agency', locale, {
    'email': email,
    'password': password,
    'agency_name': agencyName,
    'contact_phone_e164': contactPhoneE164,
    'wilaya_code': ?wilayaCode,
    if (city?.isNotEmpty == true) 'city': city!,
    if (address?.isNotEmpty == true) 'address_text': address!,
    if (description?.isNotEmpty == true) 'description': description!,
    if (website?.isNotEmpty == true) 'website_url': website!,
  });

  Future<RegistrationStart> _startRegistration(
    String path,
    String locale,
    Map<String, String> data,
  ) async {
    final response = await _client.post(
      path,
      queryParameters: {'locale': locale},
      data: data,
      options: _registrationOptions(),
    );
    if (response.statusCode != 202) {
      throw const ApiException('Unexpected registration response.', 503);
    }
    return RegistrationStart.fromJson(response.data as Map<String, dynamic>);
  }

  Options _registrationOptions([String? continuation]) => Options(
    extra: {'skipAuth': true},
    headers: {
      if (continuation != null) 'Authorization': 'Bearer $continuation',
    },
    followRedirects: false,
  );

  String _registrationPath(String id) =>
      '/auth/registrations/${Uri.encodeComponent(id)}';

  Future<RegistrationStatus> registrationStatus(
    String id,
    String credential,
  ) async {
    final response = await _client.get(
      _registrationPath(id),
      options: _registrationOptions(credential),
    );
    return RegistrationStatus.fromJson(response.data as Map<String, dynamic>);
  }

  Future<RegistrationStatus> resendRegistration(
    String id,
    String credential,
    String? challengeId,
  ) async {
    final response = await _client.post(
      '${_registrationPath(id)}/resend',
      data: {'challenge_id': ?challengeId},
      options: _registrationOptions(credential),
    );
    return RegistrationStatus.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AuthResponse> verifyRegistration(
    String id,
    String credential,
    String challengeId,
    String code,
  ) async {
    final response = await _client.post(
      '${_registrationPath(id)}/verify',
      data: {'challenge_id': challengeId, 'code': code},
      options: _registrationOptions(credential),
    );
    if (response.statusCode != 201) {
      throw const ApiException('Unexpected verification response.', 503);
    }
    return AuthResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> cancelRegistration(String id, String credential) async {
    await _client.delete(
      _registrationPath(id),
      options: _registrationOptions(credential),
    );
  }

  int get sessionGeneration => _client.sessionGeneration;

  Future<bool> installRegistrationSession(
    AuthResponse auth, {
    required int expectedGeneration,
    required bool Function() isCurrent,
    required void Function() onCommitted,
  }) => _client.saveRegistrationSession(
    accessToken: auth.accessToken,
    refreshToken: auth.refreshToken,
    expectedGeneration: expectedGeneration,
    isCurrent: isCurrent,
    onCommitted: onCommitted,
  );

  Future<void> discardRegistrationSession(AuthResponse auth) async {
    await _client.post(
      '/auth/logout',
      data: {'refresh_token': auth.refreshToken},
      options: _registrationOptions(),
    );
  }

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

  Future<void> logout({bool localOnly = false}) =>
      localOnly ? _client.clearSession() : _client.logout();
}
