import 'package:dio/dio.dart';

import '../../core/storage/offline_cache_service.dart';
import '../models/registration_models.dart';

class FormsRepository {
  const FormsRepository(this._dio, {this.cache});

  final Dio _dio;
  final OfflineCacheService? cache;

  Future<RegistrationForm> getPublicForm(String tripId) async {
    Future<dynamic> remote() async => (await _dio.get<Map<String, dynamic>>(
      '/trips/$tripId/registration-form',
    )).data!;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'public_form',
            scopeKey: tripId,
            isPublic: true,
            remote: remote,
            validate: (value) => RegistrationForm.fromJson(value as Map<String, dynamic>),
          ) as Map<String, dynamic>;
    return RegistrationForm.fromJson(payload);
  }
}
