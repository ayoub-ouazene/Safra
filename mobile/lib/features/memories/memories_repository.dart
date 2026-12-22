import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/api_providers.dart';

final memoriesRepositoryProvider = Provider<MemoriesRepository>(
  (ref) => MemoriesRepository(ref.watch(dioProvider)),
);

String? memoriesServerErrorCode(DioException error) {
  final data = error.response?.data;
  if (data is! Map) return null;
  final details = data['error'];
  if (details is! Map) return null;
  return details['code'] as String?;
}

class TripMemories {
  const TripMemories({
    required this.tripId,
    required this.tripTitle,
    required this.folderUrl,
    required this.accessStatus,
    required this.publishedAt,
    this.message,
  });

  factory TripMemories.fromJson(Map<String, dynamic> json) => TripMemories(
    tripId: json['trip_id'] as String,
    tripTitle: json['trip_title'] as String,
    folderUrl: json['folder_url'] as String,
    accessStatus: json['access_status'] as String,
    publishedAt: DateTime.parse(json['published_at'] as String),
    message: json['message'] as String?,
  );

  final String tripId;
  final String tripTitle;
  final String folderUrl;
  final String accessStatus;
  final DateTime publishedAt;
  final String? message;
}

class MemoryPhoto {
  const MemoryPhoto({
    required this.id,
    required this.name,
    required this.openUrl,
    this.thumbnailUrl,
  });

  factory MemoryPhoto.fromJson(Map<String, dynamic> json) => MemoryPhoto(
    id: json['id'] as String,
    name: json['name'] as String,
    openUrl: json['open_url'] as String,
    thumbnailUrl: json['thumbnail_url'] as String?,
  );

  final String id;
  final String name;
  final String openUrl;
  final String? thumbnailUrl;
}

class MemoryPhotosPage {
  const MemoryPhotosPage({
    required this.photos,
    required this.galleryAvailable,
    this.nextPageToken,
  });

  factory MemoryPhotosPage.fromJson(Map<String, dynamic> json) =>
      MemoryPhotosPage(
        photos: (json['photos'] as List<dynamic>)
            .map((item) => MemoryPhoto.fromJson(item as Map<String, dynamic>))
            .toList(),
        galleryAvailable: json['gallery_available'] as bool? ?? true,
        nextPageToken: json['next_page_token'] as String?,
      );

  final List<MemoryPhoto> photos;
  final bool galleryAvailable;
  final String? nextPageToken;
}

class MemoriesRepository {
  const MemoriesRepository(this._dio);
  final Dio _dio;

  Future<String> checkLink(String tripId, String folderUrl) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/agency/trips/$tripId/memories/check-link',
      data: {'folder_url': folderUrl.trim()},
    );
    return response.data!['access_status'] as String;
  }

  Future<TripMemories?> getAgency(String tripId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/agency/trips/$tripId/memories',
      );
      return TripMemories.fromJson(response.data!);
    } on DioException catch (error) {
      if (memoriesServerErrorCode(error) == 'MEMORIES_NOT_FOUND') return null;
      rethrow;
    }
  }

  Future<TripMemories?> getTraveler(String tripId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/trips/$tripId/memories',
      );
      return TripMemories.fromJson(response.data!);
    } on DioException catch (error) {
      if (memoriesServerErrorCode(error) == 'MEMORIES_NOT_FOUND') return null;
      rethrow;
    }
  }

  Future<TripMemories> save(
    String tripId,
    String folderUrl,
    String? message,
  ) async {
    final response = await _dio.put<Map<String, dynamic>>(
      '/agency/trips/$tripId/memories',
      data: {'folder_url': folderUrl.trim(), 'message': message?.trim()},
    );
    return TripMemories.fromJson(response.data!);
  }

  Future<void> remove(String tripId) async =>
      _dio.delete<void>('/agency/trips/$tripId/memories');

  Future<MemoryPhotosPage> photos(String tripId, {String? pageToken}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/trips/$tripId/memories/photos',
      queryParameters: pageToken == null ? null : {'page_token': pageToken},
    );
    return MemoryPhotosPage.fromJson(response.data!);
  }

  Future<Uint8List> fullPhoto(String tripId, String photoId) async {
    final response = await _dio.get<List<int>>(
      '/trips/$tripId/memories/photos/$photoId/image',
      options: Options(
        responseType: ResponseType.bytes,
        receiveTimeout: const Duration(seconds: 45),
      ),
    );
    return Uint8List.fromList(response.data!);
  }
}
