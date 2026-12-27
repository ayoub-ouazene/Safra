import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';

import '../../core/network/api_client.dart';
import '../../core/storage/offline_cache_service.dart';
import 'agency_models.dart';
import '../../data/cache_snapshot_validation.dart';

class AgencyRepository {
  const AgencyRepository(this._client, {this.cache});

  final ApiClient _client;
  final OfflineCacheService? cache;

  Future<AgencyProfile> fetchProfile() async {
    Future<dynamic> remote() async => (await _client.get('/agency/me')).data;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'agency_profile',
            scopeKey: 'me',
            remote: remote,
            validate: (value) =>
                AgencyProfile.fromJson(value as Map<String, dynamic>),
          );
    return AgencyProfile.fromJson(payload as Map<String, dynamic>);
  }

  Future<AgencyProfile> updateProfile(Map<String, dynamic> changes) async {
    cache?.guardMutation();
    final response = await _client.patch('/agency/me', data: changes);
    await cache?.invalidateCollections(['agency_profile']);
    return AgencyProfile.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> submitVerification(List<Map<String, String>> documents) async {
    cache?.guardMutation();
    await _client.post(
      '/agency/me/verification',
      data: {'documents': documents},
    );
    await cache?.invalidateCollections(['agency_profile']);
  }

  Future<void> dismissVerificationReminder() async {
    cache?.guardMutation();
    await _client.patch(
      '/agency/me/verification/reminder',
      data: {'dismissed': true},
    );
    await cache?.invalidateCollections(['agency_profile']);
  }

  static const tripListScope = 'including_undated';

  Future<List<AgencyTrip>> fetchTrips() async {
    Future<dynamic> remote() async => (await _client.get(
      '/agency/trips',
      queryParameters: {'include_undated': true, 'include_deletion': true},
    )).data;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'agency_trips',
            scopeKey: tripListScope,
            fallbackScopeKey: 'all',
            remote: remote,
            validate: (value) => validateCacheSnapshot('agency_trips', value),
          );
    return (payload as List<dynamic>)
        .map((item) => AgencyTrip.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<AgencyTrip> useTemplate(String tripId, String requestId) async {
    cache?.guardMutation();
    final response = await _client.post(
      '/agency/trips/$tripId/template',
      options: Options(headers: {'Idempotency-Key': requestId}),
    );
    await cache?.invalidateCollections(['agency_trips']);
    return AgencyTrip.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyTrip> createTrip(Map<String, dynamic> payload) async {
    cache?.guardMutation();
    final response = await _client.post('/agency/trips', data: payload);
    await cache?.invalidateCollections(['agency_trips', 'public_trips']);
    return AgencyTrip.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyTrip> updateTrip(
    String tripId,
    Map<String, dynamic> changes,
  ) async {
    cache?.guardMutation();
    final response = await _client.patch(
      '/agency/trips/$tripId',
      data: changes,
    );
    await cache?.invalidateCollections([
      'agency_trips',
      'public_trips',
      'public_trip_detail',
    ]);
    return AgencyTrip.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyPublishedTripDetails> fetchPublishedTripDetails(
    String id,
  ) async {
    cache?.guardMutation();
    final response = await _client.get('/agency/trips/$id/published-details');
    return AgencyPublishedTripDetails.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<AgencyPublishedTripDetails> updatePublishedTripDetails(
    String id,
    String revision,
    Map<String, Object?> changes,
  ) async {
    cache?.guardMutation();
    final response = await _client.patch(
      '/agency/trips/$id/published-details',
      data: {...changes, 'expected_revision': revision},
    );
    await _invalidatePublishedDetails();
    return AgencyPublishedTripDetails.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<AgencyPublishedTripDetails> updatePublishedTripWithCover(
    String id,
    String revision,
    Map<String, Object?> changes, {
    required Uint8List bytes,
    required String filename,
    required String mimeType,
    required String? replaceCoverId,
    ProgressCallback? onSendProgress,
  }) async {
    cache?.guardMutation();
    final response = await _client.uploadMultipart(
      '/agency/trips/$id/published-details/cover',
      data: FormData.fromMap({
        'changes': jsonEncode({...changes, 'expected_revision': revision}),
        'image': MultipartFile.fromBytes(
          bytes,
          filename: filename,
          contentType: DioMediaType.parse(mimeType),
        ),
        'replace_cover_id': ?replaceCoverId,
      }),
      onSendProgress: onSendProgress,
    );
    await _invalidatePublishedDetails(discardSaved: changes.isNotEmpty);
    return AgencyPublishedTripDetails.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<void> _invalidatePublishedDetails({bool discardSaved = true}) async {
    await cache?.invalidateCollections([
      'agency_cover',
      'agency_trips',
      'agency_reservations',
      'agency_reservation_detail',
      'agency_waiting_list',
      'public_trips',
      'public_trip_detail',
      'traveler_reservations',
      'traveler_reservation_detail',
    ], discardSaved: discardSaved);
  }

  Future<AgencyTrip> publishTrip(String tripId) async {
    cache?.guardMutation();
    final response = await _client.post('/agency/trips/$tripId/publish');
    await cache?.invalidateCollections([
      'agency_trips',
      'public_trips',
      'public_trip_detail',
    ]);
    return AgencyTrip.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> deleteTrip(String tripId) async {
    cache?.guardMutation();
    await _client.delete('/agency/trips/$tripId');
    await cache?.invalidateCollections([
      'agency_trips',
      'agency_form',
      'agency_cover',
      'public_trips',
      'public_trip_detail',
      'public_form',
      'public_agency_profile',
    ]);
  }

  Future<AgencyTrip> cancelTrip(String tripId) async {
    cache?.guardMutation();
    final response = await _client.post('/agency/trips/$tripId/cancel');
    await cache?.invalidateCollections([
      'agency_trips',
      'public_trips',
      'public_trip_detail',
      'agency_reservations',
      'agency_waiting_list',
      'agency_reservation_detail',
      'traveler_reservations',
      'traveler_reservation_detail',
      'traveler_announcements',
    ]);
    return AgencyTrip.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyActivity> fetchActivity() async {
    Future<dynamic> remote() async =>
        (await _client.get('/agency/me/reservation-activity')).data;
    AgencyActivity parse(dynamic payload) => (
      pending: payload['pending'] as int,
      confirmedSeats: payload['confirmed_seats'] as int,
      recent: [
        for (final row in payload['recent'] as List)
          AgencyReservation.fromListJson(row as Map<String, dynamic>),
      ],
    );
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'agency_reservations',
            scopeKey: 'dashboard',
            remote: remote,
            validate: parse,
          );
    return parse(payload);
  }

  Future<List<AgencyReservation>> fetchReservationsForTrip(AgencyTrip trip) =>
      fetchReservations(trip.id);

  Future<List<AgencyReservation>> fetchReservations(
    String tripId, {
    String? status,
  }) async {
    Future<dynamic> remote() async => (await _client.get(
      '/agency/trips/$tripId/reservations',
      queryParameters: status == null ? null : {'reservation_status': status},
    )).data;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'agency_reservations',
            scopeKey: '$tripId:${status ?? 'all'}',
            remote: remote,
            validate: (value) {
              for (final item in value as List) {
                AgencyReservation.fromListJson(item as Map<String, dynamic>);
              }
            },
            sanitize: (value) => [
              for (final item in value as List)
                Map<String, dynamic>.from(item as Map)
                  ..remove('booker_user_id'),
            ],
          );
    return (payload as List<dynamic>)
        .map(
          (item) =>
              AgencyReservation.fromListJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<AgencyReservation> fetchReservation(String reservationId) async {
    Future<dynamic> remote() async =>
        (await _client.get('/agency/reservations/$reservationId')).data;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'agency_reservation_detail',
            scopeKey: reservationId,
            remote: remote,
            validate: (value) =>
                AgencyReservation.fromDetailJson(value as Map<String, dynamic>),
            sanitize: (value) => Map<String, dynamic>.from(value as Map)
              ..remove('participants')
              ..remove('answers')
              ..remove('booker_user_id'),
          );
    return AgencyReservation.fromDetailJson(payload as Map<String, dynamic>);
  }

  Future<AgencyReservation> decideReservation(
    String reservationId,
    String decision, {
    String? reason,
  }) async {
    cache?.guardMutation();
    final response = await _client.post(
      '/agency/reservations/$reservationId/decision',
      data: {
        'decision': decision,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    await cache?.invalidateCollections([
      'agency_reservations',
      'agency_waiting_list',
      'agency_reservation_detail',
      'traveler_reservations',
      'public_trips',
      'public_trip_detail',
      'agency_trips',
      'traveler_reservation_detail',
      'traveler_announcements',
    ]);
    return AgencyReservation.fromDetailJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<List<AgencyRosterParticipant>> fetchParticipants(String tripId) async {
    if (cache?.connection.canUseBackend == false) {
      throw const OfflineCacheMiss();
    }
    final response = await _client.get('/agency/trips/$tripId/participants');
    return (response.data as List<dynamic>)
        .map(
          (item) =>
              AgencyRosterParticipant.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<List<AgencyReservation>> fetchWaitingList(String tripId) async {
    Future<Object?> remote() async =>
        (await _client.get('/agency/trips/$tripId/waiting-list')).data;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'agency_waiting_list',
            scopeKey: tripId,
            remote: remote,
            validate: (value) {
              for (final item in value as List) {
                AgencyReservation.fromListJson(item as Map<String, dynamic>);
              }
            },
            sanitize: (value) => [
              for (final item in value as List)
                Map<String, dynamic>.from(item as Map)
                  ..remove('booker_user_id'),
            ],
          );
    return (payload as List<dynamic>)
        .map(
          (item) =>
              AgencyReservation.fromListJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<AgencyForm> fetchForm(String tripId) async {
    Future<dynamic> remote() async =>
        (await _client.get('/agency/trips/$tripId/registration-form')).data;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'agency_form',
            scopeKey: tripId,
            remote: remote,
            validate: (value) =>
                AgencyForm.fromJson(value as Map<String, dynamic>),
          );
    return AgencyForm.fromJson(payload as Map<String, dynamic>);
  }

  Future<AgencyForm> saveFormDraft(
    String tripId,
    Map<String, dynamic> payload,
  ) async {
    cache?.guardMutation();
    final response = await _client.put(
      '/agency/trips/$tripId/registration-form/draft',
      data: payload,
    );
    await cache?.invalidateCollections(['agency_form']);
    return AgencyForm.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyForm> publishForm(String tripId, {String? revision}) async {
    cache?.guardMutation();
    final response = await _client.post(
      Uri(
        path: '/agency/trips/$tripId/registration-form/publish',
        queryParameters: revision == null
            ? null
            : {'expected_revision': revision},
      ).toString(),
    );
    await cache?.invalidateCollections(['agency_form', 'public_form']);
    return AgencyForm.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<AgencyAnnouncement>> fetchAnnouncements(String tripId) async {
    Future<Object?> remote() async =>
        (await _client.get('/agency/trips/$tripId/announcements')).data;
    final payload = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'agency_announcements',
            scopeKey: tripId,
            remote: remote,
            validate: (value) {
              for (final item in value as List) {
                AgencyAnnouncement.fromJson(item as Map<String, dynamic>);
              }
            },
          );
    return (payload as List<dynamic>)
        .map(
          (item) => AgencyAnnouncement.fromJson(item as Map<String, dynamic>),
        )
        .toList();
  }

  Future<AgencyAnnouncement> publishAnnouncement(
    String tripId,
    Map<String, dynamic> payload,
  ) async {
    cache?.guardMutation();
    final response = await _client.post(
      '/agency/trips/$tripId/announcements',
      data: payload,
    );
    await cache?.invalidateCollections([
      'agency_announcements',
      'traveler_announcements',
      'notifications',
    ]);
    return AgencyAnnouncement.fromJson(response.data as Map<String, dynamic>);
  }

  Future<AgencyUploadAuthorization> authorizeTripImageUpload({
    required String tripId,
    required String filename,
    required String mimeType,
    required int sizeBytes,
  }) async {
    cache?.guardMutation();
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
    Future<Object?> remote() async =>
        (await _client.get('/agency/trips/$tripId/cover')).data;
    final data = cache == null
        ? await remote()
        : await cache!.readThrough(
            collection: 'agency_cover',
            scopeKey: tripId,
            remote: remote,
            validate: (value) {
              if (value == null || value == '') return;
              final map = value as Map<String, dynamic>;
              AgencyTripCover(map['file_id'] as String, map['url'] as String);
            },
          );
    if (data == null || data == '') return null;
    final map = data as Map<String, dynamic>;
    return AgencyTripCover(map['file_id'] as String, map['url'] as String);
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
    cache?.guardMutation();
    final response = await _client.uploadMultipart(
      '/files/upload-image',
      data: FormData.fromMap({
        'image': MultipartFile.fromBytes(
          bytes,
          filename: filename,
          contentType: DioMediaType.parse(mimeType),
        ),
        'purpose': 'trip_image',
        'trip_id': tripId,
        'is_cover': isCover,
        'replace_cover_id': ?replaceCoverId,
      }),
      onSendProgress: onSendProgress,
    );
    await cache?.invalidateCollections([
      'agency_trips',
      'public_trips',
      'public_trip_detail',
      'agency_cover',
    ]);
    return AgencyImageUpload.fromJson(response.data as Map<String, dynamic>);
  }
}
