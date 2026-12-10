import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/auth/data/auth_repository.dart';

void main() {
  test(
    'traveler registration sends profile fields and saves the refresh token',
    () async {
      final adapter = _JsonAdapter(
        (request) => _response({
          'access_token': 'access-token',
          'refresh_token': 'refresh-token',
          'account_type': 'traveler',
        }),
      );
      final tokenStore = _MemoryTokenStore();
      final repository = RemoteAuthRepository(
        dio: _dio(adapter),
        tokenStore: tokenStore,
      );

      await repository.registerTraveler(
        email: ' traveler@example.com ',
        password: 'A-strong-test-password-123!',
        fullName: ' Traveler Name ',
        phoneE164: '+213 550 12 34 56',
        homeWilayaCode: '16',
      );

      expect(adapter.request?.uri.path, '/api/v1/auth/register/traveler');
      expect(adapter.request?.data, {
        'email': 'traveler@example.com',
        'password': 'A-strong-test-password-123!',
        'full_name': 'Traveler Name',
        'phone_e164': '+213550123456',
        'home_wilaya_code': '16',
      });
      expect(repository.accessToken, 'access-token');
      expect(tokenStore.refreshToken, 'refresh-token');
    },
  );

  test('agency registration maps the form to the agency endpoint', () async {
    final adapter = _JsonAdapter(
      (request) => _response({
        'access_token': 'agency-access-token',
        'refresh_token': 'agency-refresh-token',
        'account_type': 'agency_owner',
      }),
    );
    final repository = RemoteAuthRepository(
      dio: _dio(adapter),
      tokenStore: _MemoryTokenStore(),
    );

    await repository.registerAgency(
      email: 'agency@example.com',
      password: 'A-strong-test-password-123!',
      agencyName: 'Safra Agency',
      contactPhoneE164: '+213 550 12 34 56',
      addressText: 'Oran, Centre-ville',
    );

    expect(adapter.request?.uri.path, '/api/v1/auth/register/agency');
    expect(adapter.request?.data, {
      'email': 'agency@example.com',
      'password': 'A-strong-test-password-123!',
      'agency_name': 'Safra Agency',
      'contact_phone_e164': '+213550123456',
      'address_text': 'Oran, Centre-ville',
    });
  });

  test('traveler registration omits an unselected home Wilaya', () async {
    final adapter = _JsonAdapter(
      (_) => _response({
        'access_token': 'access-token',
        'refresh_token': 'refresh-token',
        'account_type': 'traveler',
      }),
    );
    final repository = RemoteAuthRepository(
      dio: _dio(adapter),
      tokenStore: _MemoryTokenStore(),
    );

    await repository.registerTraveler(
      email: 'traveler@example.com',
      password: 'A-strong-test-password-123!',
      fullName: 'Traveler Name',
      phoneE164: '+213550123456',
      homeWilayaCode: null,
    );

    expect(adapter.request?.data, {
      'email': 'traveler@example.com',
      'password': 'A-strong-test-password-123!',
      'full_name': 'Traveler Name',
      'phone_e164': '+213550123456',
    });
  });

  test(
    'login surfaces API authentication errors without storing a token',
    () async {
      final adapter = _JsonAdapter(
        (_) => _response({
          'error': {
            'code': 'INVALID_CREDENTIALS',
            'message': 'Email or password is incorrect.',
          },
        }, statusCode: 401),
      );
      final tokenStore = _MemoryTokenStore();
      final repository = RemoteAuthRepository(
        dio: _dio(adapter),
        tokenStore: tokenStore,
      );

      await expectLater(
        repository.signIn(
          email: 'traveler@example.com',
          password: 'wrong-password',
          accountType: 'traveler',
        ),
        throwsA(
          isA<AuthApiException>()
              .having((error) => error.code, 'code', 'INVALID_CREDENTIALS')
              .having(
                (error) => error.message,
                'message',
                'Email or password is incorrect.',
              ),
        ),
      );
      expect(tokenStore.refreshToken, isNull);
    },
  );
}

Dio _dio(HttpClientAdapter adapter) {
  return Dio(BaseOptions(baseUrl: 'https://safra.test/api/v1/'))
    ..httpClientAdapter = adapter;
}

ResponseBody _response(Map<String, Object?> body, {int statusCode = 201}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

class _JsonAdapter implements HttpClientAdapter {
  _JsonAdapter(this.respond);

  final ResponseBody Function(RequestOptions request) respond;
  RequestOptions? request;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

class _MemoryTokenStore implements AuthTokenStore {
  String? refreshToken;

  @override
  Future<void> saveRefreshToken(String refreshToken) async {
    this.refreshToken = refreshToken;
  }
}
