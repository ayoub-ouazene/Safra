import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../models/file_models.dart';

class FilesRepository {
  const FilesRepository(this._dio);

  final Dio _dio;

  Future<CompletedFile> uploadReservationFile({
    required String filename,
    required String mimeType,
    required Uint8List bytes,
    required String idempotencyKey,
    required String tripId,
    required String fieldId,
  }) async {
    final authorizationResponse = await _dio.post<Map<String, dynamic>>(
      '/files/presign-upload',
      data: {
        'original_filename': filename,
        'mime_type': mimeType,
        'size_bytes': bytes.length,
        'purpose': 'reservation_upload',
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
      'tags': 'safra,reservation_upload',
      'context': 'trip_id=$tripId|field_id=$fieldId',
    });
    await Dio().post<void>(authorization.uploadUrl, data: uploadForm);

    final completeResponse = await _dio.post<Map<String, dynamic>>(
      '/files/complete-upload',
      data: {
        'public_id': authorization.publicId,
        'resource_type': authorization.resourceType,
        'original_filename': filename,
        'mime_type': mimeType,
        'size_bytes': bytes.length,
        'purpose': 'reservation_upload',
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
