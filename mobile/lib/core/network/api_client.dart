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
        onRequest: (options, handler) {
          if (_accessToken != null && options.extra['skipAuth'] != true) {
            options.headers['Authorization'] = 'Bearer $_accessToken';
          }
          handler.next(options);
        },
      ),
    );
  }

  final Dio _dio;
  final TokenStorage _tokenStorage;
  String? _accessToken;
  Future<void>? _restoreFuture;
  Future<void>? _refreshFuture;

  Future<void> restoreAccessToken() async {
    _accessToken = await _tokenStorage.readAccessToken();
  }

  Future<void> _ensureAccessToken() async {
    _restoreFuture ??= restoreAccessToken();
    await _restoreFuture;
  }

  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) => _request(
    path,
    () => _dio.get(path, queryParameters: queryParameters, options: options),
    options: options,
  );

  Future<Response<dynamic>> post(
    String path, {
    Object? data,
    Options? options,
  }) => _request(
    path,
    () => _dio.post(path, data: data, options: options),
    options: options,
  );

  Future<Response<dynamic>> patch(
    String path, {
    Object? data,
    Options? options,
  }) => _request(
    path,
    () => _dio.patch(path, data: data, options: options),
    options: options,
  );

  Future<Response<dynamic>> put(
    String path, {
    Object? data,
    Options? options,
  }) => _request(
    path,
    () => _dio.put(path, data: data, options: options),
    options: options,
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
        options: requestOptions,
        onSendProgress: onSendProgress,
      );
    } on DioException catch (error) {
      throw _toApiException(error);
    }
  }

  Future<Response<dynamic>> _request(
    String path,
    Future<Response<dynamic>> Function() request, {
    Options? options,
  }) async {
    await _ensureAccessToken();
    try {
      return await request();
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 &&
          (options?.extra ?? const <String, dynamic>{})['skipAuth'] != true &&
          path != '/auth/refresh') {
        try {
          await _refreshSession();
          return await request();
        } catch (_) {
          await clearSession();
        }
      }
      throw _toApiException(error);
    }
  }

  Future<void> _refreshSession() async {
    final pending = _refreshFuture ??= _performRefresh();
    try {
      await pending;
    } finally {
      if (identical(_refreshFuture, pending)) {
        _refreshFuture = null;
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
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refresh_token': refreshToken},
      options: Options(extra: {'skipAuth': true}),
    );
    final data = response.data;
    if (data == null) {
      throw const ApiException(
        'Your session could not be refreshed.',
        401,
        code: 'AUTH_REQUIRED',
      );
    }
    await saveSession(
      accessToken: data['access_token'] as String,
      refreshToken: data['refresh_token'] as String,
    );
  }

  ApiException _toApiException(DioException exception) {
    final response = exception.response;
    final data = response?.data;
    final errorPayload = data is Map<String, dynamic>
        ? data['error'] as Map<String, dynamic>?
        : null;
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
    _accessToken = accessToken;
    await _tokenStorage.saveTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
  }

  Future<void> clearSession() async {
    _accessToken = null;
    await _tokenStorage.clear();
  }

  void close() {
    _dio.close(force: true);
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
