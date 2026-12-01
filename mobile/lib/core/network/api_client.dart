import 'dart:async';

import 'package:dio/dio.dart';

import '../security/token_storage.dart';

class ApiClient {
  ApiClient({Dio? dio, TokenStorage? tokenStorage})
    : _tokenStorage = tokenStorage ?? TokenStorage(),
      _dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: const String.fromEnvironment(
                'SAFRA_API_BASE_URL',
                defaultValue: 'http://localhost:8000/api/v1',
              ),
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 15),
              headers: {'Content-Type': 'application/json'},
            ),
          ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (options.extra['skipAuth'] != true &&
              options.uri.origin == Uri.parse(_dio.options.baseUrl).origin) {
            final generation =
                options.extra['sessionGeneration'] ?? _generation;
            try {
              await _tokenOperation;
              final token = await _tokenStorage.readAccessToken();
              if (generation != _generation) {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.cancel,
                  ),
                );
                return;
              }
              if (token != null && token.isNotEmpty) {
                options.headers['Authorization'] = 'Bearer $token';
              }
            } catch (error) {
              handler.reject(
                DioException(requestOptions: options, error: error),
              );
              return;
            }
          }
          handler.next(options);
        },
        onResponse: (response, handler) {
          final extra = response.requestOptions.extra;
          if (extra['skipAuth'] != true &&
              extra.containsKey('sessionGeneration') &&
              extra['sessionGeneration'] != _generation) {
            handler.reject(
              DioException(
                requestOptions: response.requestOptions,
                type: DioExceptionType.cancel,
              ),
            );
            return;
          }
          handler.next(response);
        },
      ),
    );
  }

  final Dio _dio;
  final TokenStorage _tokenStorage;
  final _sessionChanges = StreamController<bool>.broadcast(sync: true);
  Stream<bool> get sessionChanges => _sessionChanges.stream;
  int _generation = 0;
  Future<void> _tokenOperation = Future.value();

  // A logout queued during rotation must revoke the newly issued refresh token.
  Future<T> _withTokens<T>(Future<T> Function() action) {
    final result = _tokenOperation.then((_) => action());
    _tokenOperation = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<bool> hasStoredSession() async {
    await _tokenOperation;
    return (await _tokenStorage.readAccessToken())?.isNotEmpty == true ||
        (await _tokenStorage.readRefreshToken())?.isNotEmpty == true;
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) => _request(
    path,
    (options) =>
        _dio.get(path, queryParameters: queryParameters, options: options),
    options: options,
  );

  Future<Response<dynamic>> post(
    String path, {
    Object? data,
    Options? options,
  }) => _request(
    path,
    (options) => _dio.post(path, data: data, options: options),
    options: options,
  );

  Future<Response<dynamic>> patch(
    String path, {
    Object? data,
    Options? options,
  }) => _request(
    path,
    (options) => _dio.patch(path, data: data, options: options),
    options: options,
  );

  Future<Response<dynamic>> put(
    String path, {
    Object? data,
    Options? options,
  }) => _request(
    path,
    (options) => _dio.put(path, data: data, options: options),
    options: options,
  );

  Future<Response<dynamic>> uploadMultipart(
    String path, {
    required FormData data,
    ProgressCallback? onSendProgress,
  }) => _request(
    path,
    (options) => _dio.post(
      path,
      data: data.clone(),
      options: options,
      onSendProgress: onSendProgress,
    ),
    options: Options(contentType: 'multipart/form-data'),
  );

  Future<Response<dynamic>> uploadExternal(
    String url, {
    required Object data,
    Options? requestOptions,
    ProgressCallback? onSendProgress,
  }) async {
    try {
      return await _dio.post<dynamic>(
        url,
        data: data,
        options: (requestOptions ?? Options()).copyWith(
          extra: {...?requestOptions?.extra, 'skipAuth': true},
        ),
        onSendProgress: onSendProgress,
      );
    } on DioException catch (error) {
      throw _toApiException(error);
    }
  }

  Future<Response<dynamic>> _request(
    String path,
    Future<Response<dynamic>> Function(Options) request, {
    Options? options,
  }) async {
    final generation = _generation;
    final authenticated = options?.extra?['skipAuth'] != true;
    final requestOptions = (options ?? Options()).copyWith(
      extra: {...?options?.extra, 'sessionGeneration': generation},
    );
    try {
      return await request(requestOptions);
    } on DioException catch (error) {
      final failure = _toApiException(error);
      if (!authenticated || generation != _generation) throw failure;
      if (failure.code == 'ACCOUNT_SUSPENDED') {
        await clearSession();
      }
      if (failure.statusCode != 401 || path == '/auth/refresh') throw failure;
      try {
        await _withTokens(() async {
          if (generation != _generation) throw failure;
          final access = await _tokenStorage.readAccessToken();
          final rejected = error.requestOptions.headers['Authorization'];
          if (access != null &&
              access.isNotEmpty &&
              rejected != 'Bearer $access') {
            return;
          }
          await _performRefresh();
        });
        if (generation != _generation) throw failure;
        return await request(requestOptions);
      } on DioException catch (retryError) {
        final retryFailure = _toApiException(retryError);
        if (generation == _generation &&
            (retryFailure.statusCode == 401 ||
                retryFailure.code == 'ACCOUNT_SUSPENDED')) {
          await clearSession();
        }
        throw retryFailure;
      } on ApiException catch (refreshFailure) {
        if (generation == _generation && refreshFailure.statusCode == 401) {
          await clearSession();
        }
        rethrow;
      }
    }
  }

  Future<void> _performRefresh() async {
    final refreshToken = await _tokenStorage.readRefreshToken();
    if (refreshToken == null || refreshToken.isEmpty) {
      throw const ApiException(
        'Your session has expired.',
        401,
        code: 'AUTH_REQUIRED',
      );
    }
    final Response<Map<String, dynamic>> response;
    try {
      response = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
        options: Options(extra: {'skipAuth': true}),
      );
    } on DioException catch (error) {
      // The API rejects malformed stored credentials during schema validation.
      if (error.response?.statusCode == 422) {
        throw const ApiException(
          'Your session has expired.',
          401,
          code: 'AUTH_REQUIRED',
        );
      }
      rethrow;
    }
    final data = response.data;
    if (data == null) {
      throw const ApiException(
        'Your session could not be refreshed.',
        401,
        code: 'AUTH_REQUIRED',
      );
    }
    await _tokenStorage.saveTokens(
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String,
    );
  }

  ApiException _toApiException(DioException exception) {
    final response = exception.response;
    final data = response?.data;
    final payload = data is Map ? data['error'] : null;
    final errorPayload = payload is Map ? payload : null;
    return ApiException(
      errorPayload?['message'] as String? ??
          'The request could not be completed.',
      response?.statusCode,
      code: errorPayload?['code'] as String?,
      details: errorPayload?['details'],
      requestId: errorPayload?['request_id'] as String?,
    );
  }

  Future<void> saveSession({
    required String accessToken,
    required String refreshToken,
  }) async {
    final generation = ++_generation;
    await _withTokens(
      () => _tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      ),
    );
    if (generation == _generation) _sessionChanges.add(true);
  }

  Future<void> clearSession() {
    ++_generation;
    final cleared = _withTokens(_tokenStorage.clear);
    _sessionChanges.add(false);
    return cleared;
  }

  Future<void> logout() async {
    ++_generation;
    final removal = _withTokens(() async {
      try {
        return await _tokenStorage.readRefreshToken();
      } finally {
        await _tokenStorage.clear();
      }
    });
    _sessionChanges.add(false);
    final token = await removal;
    if (token != null && token.isNotEmpty) {
      await post(
        '/auth/logout',
        data: {'refresh_token': token},
        options: Options(extra: {'skipAuth': true}),
      );
    }
  }

  void close() {
    ++_generation;
    _dio.close(force: true);
    _sessionChanges.close();
  }

  Dio get dio => _dio;
}

class ApiException implements Exception {
  const ApiException(
    this.message,
    this.statusCode, {
    this.code,
    this.details,
    this.requestId,
  });

  final String message;
  final int? statusCode;
  final String? code;
  final Object? details;
  final String? requestId;

  @override
  String toString() => message;
}
