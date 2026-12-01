import 'package:dio/dio.dart';

import '../models/profile_models.dart';

class ProfileRepository {
  const ProfileRepository(this._dio);

  final Dio _dio;

  Future<Identity> getIdentity() async {
    final response = await _dio.get<Map<String, dynamic>>('/me');
    return Identity.fromJson(response.data!);
  }

  Future<TravelerProfile> getTravelerProfile() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/me/traveler-profile',
    );
    return TravelerProfile.fromJson(response.data!);
  }

  Future<TravelerProfile> updateTravelerProfile({
    String? fullName,
    String? homeWilayaCode,
    String? homeCity,
    String? phone,
    String? dateOfBirth,
  }) async {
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
    return TravelerProfile.fromJson(response.data!);
  }
}
