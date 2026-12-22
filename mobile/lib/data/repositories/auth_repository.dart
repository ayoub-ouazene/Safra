import 'dart:async';

import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/security/token_storage.dart';
import '../models/auth_models.dart';
import '../models/email_registration_models.dart';

class AuthAttempt {
  AuthAttempt._(this.generation, this._routeIsCurrent, this.onCommitted);

  final int generation;
  final bool Function() _routeIsCurrent;
  final void Function()? onCommitted;
  bool _cancelled = false;

  bool get isCurrent => !_cancelled && _routeIsCurrent();

  void cancel() => _cancelled = true;
}

class AuthRepository {
  AuthRepository(Object clientOrDio, [TokenStorage? legacyTokenStorage])
    : _client = clientOrDio is ApiClient
          ? clientOrDio
          : ApiClient(
              dio: clientOrDio as Dio,
              tokenStorage: legacyTokenStorage,
            );

  final ApiClient _client;
  int _attemptId = 0;

  AuthAttempt beginAttempt({
    required bool Function() isCurrent,
    void Function()? onCommitted,
  }) {
    final id = ++_attemptId;
    return AuthAttempt._(
      sessionGeneration,
      () => id == _attemptId && isCurrent(),
      onCommitted,
    );
  }

  Future<RegistrationStart> registerTraveler({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? firstNameArabic,
    String? lastNameArabic,
    required String phone,
    required String dateOfBirth,
    required String wilaya,
    String locale = 'en',
  }) => _startRegistration('/auth/register/traveler', locale, {
    'email': email,
    'password': password,
    'first_name': firstName,
    'last_name': lastName,
      if (firstNameArabic != null) 'first_name_arabic': firstNameArabic,
      if (lastNameArabic != null) 'last_name_arabic': lastNameArabic,
    'phone_e164': phone,
    'date_of_birth': dateOfBirth,
    'home_wilaya_code': wilaya,
  });

  Future<RegistrationStart> registerAgency({
    required String email,
    required String password,
    required String agencyName,
    String? ownerFirstNameLatin,
    String? ownerLastNameLatin,
    String? ownerFirstNameArabic,
    String? ownerLastNameArabic,
    String? ownerDateOfBirth,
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
      if (ownerFirstNameLatin != null) 'owner_first_name_latin': ownerFirstNameLatin,
      if (ownerLastNameLatin != null) 'owner_last_name_latin': ownerLastNameLatin,
      if (ownerFirstNameArabic != null) 'owner_first_name_arabic': ownerFirstNameArabic,
      if (ownerLastNameArabic != null) 'owner_last_name_arabic': ownerLastNameArabic,
      if (ownerDateOfBirth != null) 'owner_date_of_birth': ownerDateOfBirth,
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

  Future<void> requestPasswordReset({
    required String email,
    required String locale,
    required CancelToken cancelToken,
  }) => _recoverPassword(
    '/auth/password-reset/request',
    {'email': email, 'locale': locale},
    expectedStatus: 202,
    cancelToken: cancelToken,
  );

  Future<void> confirmPasswordReset({
    required String token,
    required String newPassword,
    required CancelToken cancelToken,
  }) => _recoverPassword(
    '/auth/password-reset/confirm',
    {'token': token, 'new_password': newPassword},
    expectedStatus: 204,
    cancelToken: cancelToken,
  );

  Future<void> _recoverPassword(
    String path,
    Map<String, String> body, {
    required int expectedStatus,
    required CancelToken cancelToken,
  }) async {
    final response = await _client.post(
      path,
      data: body,
      options: _registrationOptions().copyWith(
        receiveTimeout: const Duration(seconds: 30),
      ),
      cancelToken: cancelToken,
    );
    if (response.statusCode != expectedStatus) {
      throw const ApiException('Unexpected password recovery response.', 503);
    }
  }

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

  Future<bool> installGuardedSession(
    AuthResponse auth, {
    required int expectedGeneration,
    required bool Function() isCurrent,
    required void Function() onCommitted,
  }) => _client.saveGuardedSession(
    accessToken: auth.accessToken,
    refreshToken: auth.refreshToken,
    expectedGeneration: expectedGeneration,
    isCurrent: isCurrent,
    onCommitted: onCommitted,
  );

  Future<void> discardSession(AuthResponse auth) async {
    await _client.post(
      '/auth/logout',
      data: {'refresh_token': auth.refreshToken},
      options: _registrationOptions(),
    );
  }

  Future<AuthResponse?> login({
    required String email,
    required String password,
    String? googleIdToken,
    AuthAttempt? attempt,
  }) => _authenticate('/auth/login', {
    'email': email,
    'password': password,
    'google_id_token': ?googleIdToken,
  }, attempt ?? beginAttempt(isCurrent: () => true));

  Future<AuthResponse?> googleLogin(String idToken, AuthAttempt attempt) =>
      _authenticate('/auth/google', {'id_token': idToken}, attempt);

  Future<AuthResponse?> googleRegisterTraveler({
    required String idToken,
    required AuthAttempt attempt,
    required String firstName,
    required String lastName,
    String? firstNameArabic,
    String? lastNameArabic,
    required String phone,
    required String dateOfBirth,
    required String wilaya,
  }) => _authenticate('/auth/google/register/traveler', {
    'id_token': idToken,
    'first_name': firstName,
    'last_name': lastName,
      if (firstNameArabic != null) 'first_name_arabic': firstNameArabic,
      if (lastNameArabic != null) 'last_name_arabic': lastNameArabic,
    'phone_e164': phone,
    'date_of_birth': dateOfBirth,
    'home_wilaya_code': wilaya,
  }, attempt);

  Future<AuthResponse?> googleRegisterAgency({
    required String idToken,
    required AuthAttempt attempt,
    required String agencyName,
    String? ownerFirstNameLatin,
    String? ownerLastNameLatin,
    String? ownerFirstNameArabic,
    String? ownerLastNameArabic,
    String? ownerDateOfBirth,
    required String contactPhoneE164,
    String? wilayaCode,
    String? city,
    String? address,
    String? description,
    String? website,
  }) => _authenticate('/auth/google/register/agency', {
    'id_token': idToken,
    'agency_name': agencyName,
      if (ownerFirstNameLatin != null) 'owner_first_name_latin': ownerFirstNameLatin,
      if (ownerLastNameLatin != null) 'owner_last_name_latin': ownerLastNameLatin,
      if (ownerFirstNameArabic != null) 'owner_first_name_arabic': ownerFirstNameArabic,
      if (ownerLastNameArabic != null) 'owner_last_name_arabic': ownerLastNameArabic,
      if (ownerDateOfBirth != null) 'owner_date_of_birth': ownerDateOfBirth,
    'contact_phone_e164': contactPhoneE164,
    'wilaya_code': ?wilayaCode,
    if (city?.isNotEmpty == true) 'city': city!,
    if (address?.isNotEmpty == true) 'address_text': address!,
    if (description?.isNotEmpty == true) 'description': description!,
    if (website?.isNotEmpty == true) 'website_url': website!,
  }, attempt);

  Future<AuthResponse?> _authenticate(
    String path,
    Map<String, dynamic> data,
    AuthAttempt attempt,
  ) async {
    if (!attempt.isCurrent || attempt.generation != sessionGeneration) {
      return null;
    }
    final response = await _client.post(
      path,
      data: data,
      options: _registrationOptions(),
    );
    final auth = AuthResponse.fromJson(response.data as Map<String, dynamic>);
    var installed = false;
    try {
      installed = await installGuardedSession(
        auth,
        expectedGeneration: attempt.generation,
        isCurrent: () => attempt.isCurrent,
        onCommitted: () => attempt.onCommitted?.call(),
      );
      return installed ? auth : null;
    } finally {
      if (!installed) {
        unawaited(discardSession(auth).catchError((Object _) {}));
      }
    }
  }

  Future<SessionInfo> session() async {
    final response = await _client.get('/auth/session');
    return SessionInfo.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> logout({bool localOnly = false}) =>
      localOnly ? _client.clearSession() : _client.logout();
}
