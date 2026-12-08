import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:mobile/core/network/api_client.dart';

typedef TestReply = (int, Object?);

class SessionBackend implements HttpClientAdapter {
  SessionBackend(
    this.reply, {
    Map<String, String> stored = const {},
    void Function()? onConnectionFailure,
    void Function()? onConnectionSuccess,
  }) {
    FlutterSecureStorage.setMockInitialValues(Map.of(stored));
    final dio = Dio(BaseOptions(baseUrl: 'https://safra.example/api/v1'));
    dio.httpClientAdapter = this;
    client = ApiClient(
      dio: dio,
      onConnectionFailure: onConnectionFailure,
      onConnectionSuccess: onConnectionSuccess,
    );
  }

  final FutureOr<TestReply> Function(RequestOptions) reply;
  late final ApiClient client;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    requests.add(options);
    final (status, data) = await reply(options);
    return ResponseBody.fromString(
      status == 204 && data == null ? '' : jsonEncode(data),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
