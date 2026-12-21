import 'package:dio/dio.dart';

import '../../core/storage/offline_cache_service.dart';
import '../models/profile_models.dart';

class ProfileRepository {
  const ProfileRepository(this._dio, {this.cache});

  final Dio _dio;
  final OfflineCacheService? cache;

  Future<Identity> getIdentity() async {
    Future<dynamic> remote() async =>
        (await _dio.get<Map<String, dynamic>>('/me')).data!;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'identity',
            scopeKey: 'me',
            remote: remote,
            validate: (value) =>
                Identity.fromJson(value as Map<String, dynamic>),
          ) as Map<String, dynamic>;
    return Identity.fromJson(payload);
  }

  Future<TravelerProfile> getTravelerProfile() async {
    Future<dynamic> remote() async =>
        (await _dio.get<Map<String, dynamic>>('/me/traveler-profile')).data!;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'traveler_profile',
            scopeKey: 'me',
            remote: remote,
            validate: (value) =>
                TravelerProfile.fromJson(value as Map<String, dynamic>),
          ) as Map<String, dynamic>;
    return TravelerProfile.fromJson(payload);
  }

  Future<TravelerProfile> updateTravelerProfile({
    String? fullName,
    String? homeWilayaCode,
    String? homeCity,
    String? phone,
    String? dateOfBirth,
  }) async {
    cache?.guardMutation();
    final response = await _dio.patch<Map<String, dynamic>>(
      '/me/traveler-profile',
      data: {
        'full_name': ?fullName,
        'home_wilaya_code': ?homeWilayaCode,
        'home_city': ?homeCity,
        'phone_e164': ?phone,
        'date_of_birth': ?dateOfBirth,
      },
    );
    await cache?.invalidateCollections(['traveler_profile', 'identity']);
    return TravelerProfile.fromJson(response.data!);
  }

  Future<TravelerProfile> updateAvatarAsset(String? assetId) async {
    cache?.guardMutation();
    final response = await _dio.patch<Map<String, dynamic>>(
      '/me/traveler-profile',
      data: {'avatar_asset_id': assetId},
    );
    await cache?.invalidateCollections(['traveler_profile']);
    return TravelerProfile.fromJson(response.data!);
  }
}
