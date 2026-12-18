import 'dart:async';

import 'package:dio/dio.dart';

import '../security/token_storage.dart';
import 'api_config.dart';

class ApiClient {
  ApiClient({
    Dio? dio,
    TokenStorage? tokenStorage,
    void Function()? onConnectionFailure,
    void Function()? onConnectionSuccess,
  }) : _tokenStorage = tokenStorage ?? TokenStorage(),
       _dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: ApiConfig.baseUrl,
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
            final generation = options.extra['sessionGeneration'] ??=
                _generation;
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
        onError: (error, handler) {
          if (error.requestOptions.uri.origin ==
                  Uri.parse(_dio.options.baseUrl).origin &&
              (error.type == DioExceptionType.connectionError ||
                  error.type == DioExceptionType.connectionTimeout ||
                  error.type == DioExceptionType.receiveTimeout ||
                  error.type == DioExceptionType.sendTimeout ||
                  (error.response?.statusCode ?? 0) >= 500)) {
            onConnectionFailure?.call();
          }
          _handleAuthError(error, handler);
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
          if (response.requestOptions.uri.origin ==
              Uri.parse(_dio.options.baseUrl).origin) {
            onConnectionSuccess?.call();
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
  int get sessionGeneration => _generation;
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
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) => _request(
    path,
    (options) => _dio.post(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
      cancelToken: cancelToken,
    ),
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

  Future<Response<dynamic>> delete(String path, {Options? options}) => _request(
    path,
    (options) => _dio.delete(path, options: options),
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
    try {
      return await request(
        (options ?? Options()).copyWith(
          extra: {...?options?.extra, 'sessionGeneration': _generation},
        ),
      );
    } on DioException catch (error) {
      throw _toApiException(error);
    }
  }

  Future<void> _handleAuthError(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final request = error.requestOptions;
    final generation = request.extra['sessionGeneration'];
    if (generation != _generation || request.extra['skipAuth'] == true) {
      handler.next(error);
      return;
    }
    final failure = _toApiException(error);
    try {
      if (failure.code == 'ACCOUNT_SUSPENDED') {
        await clearSession();
      } else if (failure.statusCode == 401 && request.path != '/auth/refresh') {
        if (request.extra['authRetried'] == true) {
          await clearSession();
        } else {
          await _withTokens(() async {
            if (_generation != generation) return;
            final access = await _tokenStorage.readAccessToken();
            if (access != null &&
                access.isNotEmpty &&
                request.headers['Authorization'] != 'Bearer $access') {
              return;
            }
            await _performRefresh();
          });
          if (_generation == generation) {
            final data = request.data;
            final retry = request.copyWith(
              extra: {...request.extra, 'authRetried': true},
              data: data is FormData ? data.clone() : data,
            );
            handler.resolve(await _dio.fetch<dynamic>(retry));
            return;
          }
        }
      }
    } on DioException catch (retryError) {
      if (generation == _generation && retryError.response?.statusCode == 401) {
        await clearSession();
      }
      handler.reject(retryError);
      return;
    } on ApiException catch (refreshError) {
      if (generation == _generation && refreshError.statusCode == 401) {
        await clearSession();
      }
    } catch (cause) {
      handler.reject(DioException(requestOptions: request, error: cause));
      return;
    }
    handler.next(error);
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

  /// A sign-in response can arrive after Back, logout, or a newer attempt.
  Future<bool> saveGuardedSession({
    required String accessToken,
    required String refreshToken,
    required int expectedGeneration,
    required bool Function() isCurrent,
    required void Function() onCommitted,
  }) => _withTokens(() async {
    bool valid() => expectedGeneration == _generation && isCurrent();
    if (!valid()) return false;
    final existingAccess = await _tokenStorage.readAccessToken();
    final existingRefresh = await _tokenStorage.readRefreshToken();
    if (!valid() ||
        existingAccess?.isNotEmpty == true ||
        existingRefresh?.isNotEmpty == true) {
      return false;
    }
    try {
      await _tokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    } catch (_) {
      await _tokenStorage.clear();
      rethrow;
    }
    if (!valid()) {
      // Nothing else can write tokens while this operation owns the queue.
      await _tokenStorage.clear();
      return false;
    }
    ++_generation;
    onCommitted();
    _sessionChanges.add(true);
    return true;
  });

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
      try {
        await post(
          '/auth/logout',
          data: {'refresh_token': token},
          options: Options(extra: {'skipAuth': true}),
        );
      } catch (_) {
        // The local session is already gone. Server revocation is best effort,
        // just as it is when the user signs out without a connection.
      }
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

  Map<String, String> get bodyFieldErrors {
    final errors = details;
    if (code != 'REQUEST_VALIDATION_FAILED' || errors is! List) return const {};
    final fields = <String, String>{};
    for (final error in errors.whereType<Map>()) {
      if (error['location'] case ['body', final String field]) {
        final type = error['type'];
        if (type is String) fields[field] = type;
      }
    }
    return fields;
  }

  @override
  String toString() => message;
}
