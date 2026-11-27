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
  var refreshing = false;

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
        final refreshToken = await tokenStorage.readRefreshToken();
        final alreadyRetried =
            error.requestOptions.extra['authRetried'] == true;
        if (error.response?.statusCode != 401 ||
            refreshToken == null ||
            alreadyRetried ||
            refreshing) {
          handler.next(error);
          return;
        }
        refreshing = true;
        try {
          final refreshClient = Dio(BaseOptions(baseUrl: ApiConfig.baseUrl));
          final response = await refreshClient.post<Map<String, dynamic>>(
            '/auth/refresh',
            data: {'refresh_token': refreshToken},
          );
          await tokenStorage.saveTokens(
            accessToken: response.data!['access_token'] as String,
            refreshToken: response.data!['refresh_token'] as String,
          );
          final request = error.requestOptions;
          request.extra['authRetried'] = true;
          request.headers['Authorization'] =
              'Bearer ${response.data!['access_token']}';
          handler.resolve(await dio.fetch<dynamic>(request));
        } catch (_) {
          await tokenStorage.clear();
          handler.next(error);
        } finally {
          refreshing = false;
        }
      },
    ),
  );
  return dio;
}
