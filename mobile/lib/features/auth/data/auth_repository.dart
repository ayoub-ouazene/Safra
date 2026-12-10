import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const _apiBaseUrl = String.fromEnvironment(
  'SAFRA_API_BASE_URL',
  defaultValue: 'http://10.0.2.2:8000/api/v1',
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = Dio(
    BaseOptions(
      baseUrl: _apiBaseUrl.endsWith('/') ? _apiBaseUrl : '$_apiBaseUrl/',
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
      headers: const {'Accept': 'application/json'},
    ),
  );
  ref.onDispose(() => dio.close());
  return RemoteAuthRepository(dio: dio, tokenStore: SecureAuthTokenStore());
});

abstract interface class AuthRepository {
  Future<void> signIn({
    required String email,
    required String password,
    required String accountType,
  });

  Future<void> registerTraveler({
    required String email,
    required String password,
    required String fullName,
    required String phoneE164,
    required String? homeWilayaCode,
  });

  Future<void> registerAgency({
    required String email,
    required String password,
    required String agencyName,
    required String contactPhoneE164,
    required String addressText,
  });
}

abstract interface class AuthTokenStore {
  Future<void> saveRefreshToken(String refreshToken);
}

class SecureAuthTokenStore implements AuthTokenStore {
  SecureAuthTokenStore() : _storage = const FlutterSecureStorage();

  static const _refreshTokenKey = 'safra.refresh_token';

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveRefreshToken(String refreshToken) {
    return _storage.write(key: _refreshTokenKey, value: refreshToken);
  }
}

class AuthApiException implements Exception {
  const AuthApiException({required this.code, required this.message});

  final String code;
  final String message;

  @override
  String toString() => message;
}

class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository({required this.dio, required this.tokenStore});

  final Dio dio;
  final AuthTokenStore tokenStore;

  String? _accessToken;

  String? get accessToken => _accessToken;

  @override
  Future<void> signIn({
    required String email,
    required String password,
    required String accountType,
  }) {
    return _authenticate('auth/login', {
      'email': email.trim(),
      'password': password,
      'account_type': accountType,
    });
  }

  @override
  Future<void> registerTraveler({
    required String email,
    required String password,
    required String fullName,
    required String phoneE164,
    required String? homeWilayaCode,
  }) {
    final payload = <String, Object?>{
      'email': email.trim(),
      'password': password,
      'full_name': fullName.trim(),
      'phone_e164': normalizeE164Phone(phoneE164),
    };
    if (homeWilayaCode != null) {
      payload['home_wilaya_code'] = homeWilayaCode;
    }
    return _authenticate('auth/register/traveler', payload);
  }

  @override
  Future<void> registerAgency({
    required String email,
    required String password,
    required String agencyName,
    required String contactPhoneE164,
    required String addressText,
  }) {
    return _authenticate('auth/register/agency', {
      'email': email.trim(),
      'password': password,
      'agency_name': agencyName.trim(),
      'contact_phone_e164': normalizeE164Phone(contactPhoneE164),
      'address_text': addressText.trim(),
    });
  }

  Future<void> _authenticate(String path, Map<String, Object?> payload) async {
    late final Map<String, dynamic>? response;
    try {
      response = (await dio.post<Map<String, dynamic>>(
        path,
        data: payload,
      )).data;
    } on DioException catch (error) {
      throw _mapDioError(error);
    }

    final accessToken = response?['access_token'];
    final refreshToken = response?['refresh_token'];
    if (accessToken is! String || refreshToken is! String) {
      throw const AuthApiException(
        code: 'INVALID_AUTH_RESPONSE',
        message:
            'Safra returned an invalid sign-in response. Please try again.',
      );
    }

    try {
      await tokenStore.saveRefreshToken(refreshToken);
    } on PlatformException {
      throw const AuthApiException(
        code: 'AUTH_STORAGE_FAILED',
        message: 'Your account was accepted, but this device could not securely save the session. Please sign in again.',
      );
    }
    _accessToken = accessToken;
  }

  AuthApiException _mapDioError(DioException error) {
    final responseData = error.response?.data;
    final errorBody = responseData is Map<String, dynamic>
        ? responseData['error']
        : null;
    if (errorBody is Map<String, dynamic>) {
      final code = errorBody['code'];
      final message = errorBody['message'];
      if (code is String && message is String) {
        return AuthApiException(code: code, message: message);
      }
    }
    if (error.response == null) {
      return const AuthApiException(
        code: 'NETWORK_ERROR',
        message: 'Unable to reach Safra. Check your connection and try again.',
      );
    }
    return const AuthApiException(
      code: 'REQUEST_FAILED',
      message: 'Safra could not complete the request. Please try again.',
    );
  }
}

String normalizeE164Phone(String phone) {
  return phone.replaceAll(RegExp(r'[\s()-]'), '');
}

bool isValidE164Phone(String phone) {
  return RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(normalizeE164Phone(phone));
}
