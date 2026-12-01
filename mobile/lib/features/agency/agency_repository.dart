import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../core/network/api_client.dart';
import 'agency_models.dart';

class AgencyRepository {
  const AgencyRepository(this._client);

  final ApiClient _client;

  Future<AgencyProfile> fetchProfile() async {
    final response = await _client.get('/agency/me');
    return AgencyProfile.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyProfile> updateProfile(Map<String, dynamic> changes) async {
    final response = await _client.patch('/agency/me', data: changes);
    return AgencyProfile.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<AgencyTrip>> fetchTrips() async {
    final response = await _client.get('/agency/trips');
    return (response.data as List<dynamic>)
        .map((item) => AgencyTrip.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<AgencyTrip> createTrip(Map<String, dynamic> payload) async {
    final response = await _client.post('/agency/trips', data: payload);
    return AgencyTrip.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyTrip> updateTrip(
    String tripId,
    Map<String, dynamic> changes,
  ) async {
    final response = await _client.patch(
      '/agency/trips/$tripId',
      data: changes,
    );
    return AgencyTrip.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyTrip> publishTrip(String tripId) async {
    final response = await _client.post('/agency/trips/$tripId/publish');
    return AgencyTrip.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyTrip> cancelTrip(String tripId) async {
    final response = await _client.post('/agency/trips/$tripId/cancel');
    return AgencyTrip.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<AgencyReservation>> fetchReservationsForTrip(AgencyTrip trip) =>
      fetchReservations(trip.id);

  Future<List<AgencyReservation>> fetchReservations(
    String tripId, {
    String? status,
  }) async {
    final response = await _client.get(
      '/agency/trips/$tripId/reservations',
      queryParameters: status == null ? null : {'reservation_status': status},
    );
    return (response.data as List<dynamic>)
        .map(
          (item) =>
              AgencyReservation.fromListJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<AgencyReservation> fetchReservation(String reservationId) async {
    final response = await _client.get('/agency/reservations/$reservationId');
    return AgencyReservation.fromDetailJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<AgencyReservation> decideReservation(
    String reservationId,
    String decision, {
    String? reason,
  }) async {
    final response = await _client.post(
      '/agency/reservations/$reservationId/decision',
      data: {
        'decision': decision,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    return AgencyReservation.fromDetailJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<List<AgencyRosterParticipant>> fetchParticipants(String tripId) async {
    final response = await _client.get('/agency/trips/$tripId/participants');
    return (response.data as List<dynamic>)
        .map(
          (item) =>
              AgencyRosterParticipant.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<List<AgencyReservation>> fetchWaitingList(String tripId) async {
    final response = await _client.get('/agency/trips/$tripId/waiting-list');
    return (response.data as List<dynamic>)
        .map(
          (item) =>
              AgencyReservation.fromListJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<AgencyForm> fetchForm(String tripId) async {
    final response = await _client.get(
      '/agency/trips/$tripId/registration-form',
    );
    return AgencyForm.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyForm> saveFormDraft(
    String tripId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _client.put(
      '/agency/trips/$tripId/registration-form/draft',
      data: payload,
    );
    return AgencyForm.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyForm> publishForm(String tripId) async {
    final response = await _client.post(
      '/agency/trips/$tripId/registration-form/publish',
    );
    return AgencyForm.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<AgencyAnnouncement>> fetchAnnouncements(String tripId) async {
    final response = await _client.get('/agency/trips/$tripId/announcements');
    return (response.data as List<dynamic>)
        .map(
          (item) => AgencyAnnouncement.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<List<AgencyNotification>> fetchNotifications() async {
    final response = await _client.get('/me/notifications');
    return (response.data as List<dynamic>)
        .map(
          (item) => AgencyNotification.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<AgencyNotification> markNotificationRead(String notificationId) async {
    final response = await _client.patch(
      '/me/notifications/$notificationId/read',
    );
    return AgencyNotification.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyAnnouncement> publishAnnouncement(
    String tripId,
    Map<String, dynamic> payload,
  ) async {
    final response = await _client.post(
      '/agency/trips/$tripId/announcements',
      data: payload,
    );
    return AgencyAnnouncement.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyUploadAuthorization> authorizeTripImageUpload({
    required String tripId,
    required String filename,
    required String mimeType,
    required int sizeBytes,
  }) async {
    final idempotencyKey = const Uuid().v4();
    final response = await _client.post(
      '/files/presign-upload',
      data: {
        'original_filename': filename,
        'mime_type': mimeType,
        'size_bytes': sizeBytes,
        'purpose': 'trip_image',
        'trip_id': tripId,
        'idempotency_key': idempotencyKey,
      },
    );
    return AgencyUploadAuthorization.fromJson(
      response.data as Map<String, dynamic>,
      idempotencyKey: idempotencyKey,
    );
  }

  Future<AgencyTripCover?> fetchCover(String tripId) async {
    final response = await _client.get('/agency/trips/$tripId/cover');
    final data = response.data;
    if (data == null || data == '') return null;
    return AgencyTripCover(data['file_id'] as String, data['url'] as String);
  }

  Future<AgencyImageUpload> uploadTripImage(
    String tripId,
    Uint8List bytes,
    String filename,
    String mimeType, {
    bool isCover = false,
    String? replaceCoverId,
    ProgressCallback? onSendProgress,
  }) async {
    final response = await _client.uploadMultipart(
      '/files/upload-image',
      data: FormData.fromMap({
        'image': MultipartFile.fromBytes(bytes, filename: filename),
        'purpose': 'trip_image',
        'trip_id': tripId,
        'is_cover': isCover,
        'replace_cover_id': ?replaceCoverId,
      }),
      onSendProgress: onSendProgress,
    );
    return AgencyImageUpload.fromJson(response.data as Map<String, dynamic>);
  }
}
