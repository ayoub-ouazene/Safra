import 'package:dio/dio.dart';

import '../storage/token_storage.dart';
import 'api_config.dart';

Dio buildSafraDio(TokenStorage tokenStorage) {
  final dio = Dio(
    BaseOptions(
      baseUrl: ApiConfig.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Accept': 'application/json'},
    ),
  );
  Future<String>? refreshInFlight;

  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await tokenStorage.readAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        final request = error.requestOptions;
        if (error.response?.statusCode != 401 ||
            request.extra['authRetried'] == true ||
            request.path == '/auth/refresh' ||
            request.path == '/auth/login' ||
            request.path == '/auth/register/traveler') {
          handler.next(error);
          return;
        }
        final refreshToken = await tokenStorage.readRefreshToken();
        if (refreshToken == null || refreshToken.isEmpty) {
          handler.next(error);
          return;
        }
        Future<String>? future;
        try {
          future = refreshInFlight ??= () async {
            final refreshClient = Dio(BaseOptions(baseUrl: ApiConfig.baseUrl));
            try {
              final response = await refreshClient.post<Map<String, dynamic>>(
                '/auth/refresh',
                data: {'refresh_token': refreshToken},
              );
              final access = response.data!['access_token'] as String;
              await tokenStorage.saveTokens(
                accessToken: access,
                refreshToken: response.data!['refresh_token'] as String,
              );
              return access;
            } on DioException catch (failure) {
              if (failure.response?.statusCode == 401 ||
                  failure.response?.statusCode == 403) {
                await tokenStorage.clear();
              }
              rethrow;
            }
          }();
          final accessToken = await future;
          final retry = request.copyWith(
            headers: {
              ...request.headers,
              'Authorization': 'Bearer $accessToken',
            },
            extra: {...request.extra, 'authRetried': true},
          );
          handler.resolve(await dio.fetch<dynamic>(retry));
        } catch (_) {
          handler.next(error);
        } finally {
          if (identical(refreshInFlight, future)) refreshInFlight = null;
        }
      },
    ),
  );
  return dio;
}
