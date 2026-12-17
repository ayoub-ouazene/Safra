import 'package:dio/dio.dart';

import '../../core/network/api_client.dart';
import '../../core/security/token_storage.dart';
import '../models/auth_models.dart';
import '../../features/auth/google_auth_service.dart';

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
    required String firstName,
    required String lastName,
    required String phone,
    required String dateOfBirth,
    required String wilaya,
  }) => _authenticate('/auth/register/traveler', {
    'email': email,
    'password': password,
    'first_name': firstName,
    'last_name': lastName,
    'phone_e164': phone,
    'date_of_birth': dateOfBirth,
    'home_wilaya_code': wilaya,
  });

  Future<AuthResponse> registerAgency({
    required String email,
    required String password,
    required String agencyName,
    required String contactPhoneE164,
    String? wilayaCode,
    String? city,
    String? address,
    String? description,
    String? website,
  }) => _authenticate('/auth/register/agency', {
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

  Future<AuthResponse> login({
    required String email,
    required String password,
    String? googleIdToken,
  }) => _authenticate('/auth/login', {
    'email': email,
    'password': password,
    'google_id_token': ?googleIdToken,
  });

  Future<AuthResponse> googleLogin(String idToken) =>
      _authenticate('/auth/google', {'id_token': idToken});

  Future<AuthResponse> googleRegisterTraveler({
    required String idToken,
    required String firstName,
    required String lastName,
    required String phone,
    required String dateOfBirth,
    required String wilaya,
  }) => _authenticate('/auth/google/register/traveler', {
    'id_token': idToken,
    'first_name': firstName,
    'last_name': lastName,
    'phone_e164': phone,
    'date_of_birth': dateOfBirth,
    'home_wilaya_code': wilaya,
  });

  Future<AuthResponse> googleRegisterAgency({
    required String idToken,
    required String agencyName,
    required String contactPhoneE164,
    String? wilayaCode,
    String? city,
    String? address,
    String? description,
    String? website,
  }) => _authenticate('/auth/google/register/agency', {
    'id_token': idToken,
    'agency_name': agencyName,
    'contact_phone_e164': contactPhoneE164,
    'wilaya_code': ?wilayaCode,
    if (city?.isNotEmpty == true) 'city': city!,
    if (address?.isNotEmpty == true) 'address_text': address!,
    if (description?.isNotEmpty == true) 'description': description!,
    if (website?.isNotEmpty == true) 'website_url': website!,
  });

  Future<AuthResponse> _authenticate(
    String path,
    Map<String, dynamic> data,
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

  Future<void> logout({bool localOnly = false}) async {
    // Local sign-out can open the account picker before server revocation ends.
    final googleSignOut = GoogleAuthService.signOut();
    try {
      if (localOnly) {
        await _client.clearSession();
      } else {
        await _client.logout();
      }
    } finally {
      await googleSignOut;
    }
  }
}
