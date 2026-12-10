import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api_client.dart';
import 'connectivity_service.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final connection = ref.watch(connectivityServiceProvider);
  final client = ApiClient(
    onConnectionFailure: connection.reportRequestFailure,
    onConnectionSuccess: connection.reportRequestSuccess,
  );
  ref.onDispose(client.close);
  return client;
});
