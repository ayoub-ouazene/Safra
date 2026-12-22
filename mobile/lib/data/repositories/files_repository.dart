import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../core/storage/offline_cache_service.dart';
import '../models/file_models.dart';

class FilesRepository {
  const FilesRepository(this._dio, {this.storageClient = Dio.new, this.cache});

  final Dio Function() storageClient;

  final Dio _dio;
  final OfflineCacheService? cache;

  Future<String> uploadAgencyVerificationFile({
    required String filename,
    required String mimeType,
    required Uint8List bytes,
  }) async {
    cache?.guardMutation();
    final idempotencyKey = const Uuid().v4();
    final authorizationResponse = await _dio.post<Map<String, dynamic>>(
      '/files/presign-upload',
      data: {
        'original_filename': filename,
        'mime_type': mimeType,
        'size_bytes': bytes.length,
        'purpose': 'agency_verification',
        'idempotency_key': idempotencyKey,
      },
    );
    final authorization = UploadAuthorization.fromJson(
      authorizationResponse.data!,
    );
    final folderPrefix = authorization.folder.isEmpty
        ? ''
        : '${authorization.folder}/';
    final uploadPublicId = authorization.publicId.startsWith(folderPrefix)
        ? authorization.publicId.substring(folderPrefix.length)
        : authorization.publicId;
    final uploadForm = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename),
      'api_key': authorization.apiKey,
      'timestamp': authorization.timestamp,
      'signature': authorization.signature,
      'public_id': uploadPublicId,
      'folder': authorization.folder,
      'type': authorization.deliveryType,
      'tags': 'safra,agency_verification',
      'overwrite': 'false',
    });
    final storage = storageClient();
    try {
      await storage.post<void>(authorization.uploadUrl, data: uploadForm);
    } finally {
      storage.close();
    }
    final completed = await _dio.post<Map<String, dynamic>>(
      '/files/complete-upload',
      data: {
        'public_id': authorization.publicId,
        'resource_type': authorization.resourceType,
        'original_filename': filename,
        'mime_type': mimeType,
        'size_bytes': bytes.length,
        'purpose': 'agency_verification',
        'signature': authorization.signature,
        'upload_timestamp': authorization.timestamp,
        'idempotency_key': idempotencyKey,
      },
    );
    return completed.data!['file_id'].toString();
  }

  Future<String> uploadProfileImage({
    required Uint8List bytes,
    required bool agency,
  }) async {
    cache?.guardMutation();
    final response = await _dio.post<Map<String, dynamic>>(
      '/files/upload-image',
      data: FormData.fromMap({
        'image': MultipartFile.fromBytes(
          bytes,
          filename: 'profile.jpg',
          contentType: DioMediaType.parse('image/jpeg'),
        ),
        'purpose': agency ? 'agency_logo' : 'traveler_avatar',
      }),
    );
    return response.data!['file_id'] as String;
  }

  Future<Uint8List> downloadAttachment(String fileId) async {
    cache?.guardMutation();
    for (var attempt = 0; attempt < 2; attempt++) {
      final access = await _dio.get<Map<String, dynamic>>(
        '/files/$fileId/access',
      );
      // Send the signed link alone to storage. The Safra token stays on its API.
      final storage = storageClient();
      try {
        final response = await storage.get<List<int>>(
          access.data!['url'] as String,
          options: Options(responseType: ResponseType.bytes),
        );
        return Uint8List.fromList(response.data!);
      } on DioException catch (error) {
        // A link can expire between authorization and transfer. Fetch a new one once.
        if (attempt == 1 ||
            (error.response?.statusCode != 401 &&
                error.response?.statusCode != 403)) {
          rethrow;
        }
      } finally {
        storage.close();
      }
    }
    throw StateError('Attachment retrieval failed');
  }

  Future<CompletedFile> uploadReservationFile({
    required String filename,
    required String mimeType,
    required Uint8List bytes,
    required String idempotencyKey,
    required String tripId,
    required String fieldId,
  }) async {
    cache?.guardMutation();
    final authorizationResponse = await _dio.post<Map<String, dynamic>>(
      '/files/presign-upload',
      data: {
        'original_filename': filename,
        'mime_type': mimeType,
        'size_bytes': bytes.length,
        'purpose': 'reservation_upload',
        'prevent_overwrite': true,
        'trip_id': tripId,
        'field_id': fieldId,
        'idempotency_key': idempotencyKey,
      },
    );
    final authorization = UploadAuthorization.fromJson(
      authorizationResponse.data!,
    );

    final folderPrefix = authorization.folder.isEmpty
        ? ''
        : '${authorization.folder}/';
    final uploadPublicId = authorization.publicId.startsWith(folderPrefix)
        ? authorization.publicId.substring(folderPrefix.length)
        : authorization.publicId;
    final uploadForm = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: filename),
      'api_key': authorization.apiKey,
      'timestamp': authorization.timestamp,
      'signature': authorization.signature,
      'public_id': uploadPublicId,
      'folder': authorization.folder,
      'type': authorization.deliveryType,
      'overwrite': 'false',
      'tags': 'safra,reservation_upload',
      'context': 'trip_id=$tripId|field_id=$fieldId',
    });
    final storage = storageClient();
    try {
      await storage.post<void>(authorization.uploadUrl, data: uploadForm);
    } finally {
      storage.close();
    }

    final completeResponse = await _dio.post<Map<String, dynamic>>(
      '/files/complete-upload',
      data: {
        'public_id': authorization.publicId,
        'resource_type': authorization.resourceType,
        'original_filename': filename,
        'mime_type': mimeType,
        'size_bytes': bytes.length,
        'purpose': 'reservation_upload',
        'prevent_overwrite': true,
        'signature': authorization.signature,
        'upload_timestamp': authorization.timestamp,
        'trip_id': tripId,
        'field_id': fieldId,
        'idempotency_key': idempotencyKey,
      },
    );
    return CompletedFile.fromJson(completeResponse.data!);
  }
}
