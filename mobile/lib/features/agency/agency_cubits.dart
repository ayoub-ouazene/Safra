import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/storage/cache_changes.dart';
import 'agency_models.dart';
import 'agency_repository.dart';

typedef AgencyActionState = ({bool submitting, Object? error});

class AgencyActionsCubit extends Cubit<AgencyActionState> {
  AgencyActionsCubit(this._repository, this._changes)
    : super((submitting: false, error: null)) {
    _changes.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (!_changes.accountChanged) return;
    ++_sequence;
    emit((submitting: false, error: null));
  }

  @override
  Future<void> close() {
    _changes.removeListener(_sessionChanged);
    return super.close();
  }

  final AgencyRepository Function() _repository;
  final CacheChanges _changes;
  int _sequence = 0;

  Future<T> _run<T>(
    Future<T> Function(AgencyRepository) action,
    String collection,
  ) async {
    final request = ++_sequence;
    emit((submitting: true, error: null));
    try {
      final repository = _repository();
      final result = await _changes.write({
        collection,
      }, () => action(repository));
      if (!isClosed && request == _sequence) {
        emit((submitting: false, error: null));
      }
      return result;
    } catch (error) {
      if (!isClosed && request == _sequence) {
        emit((submitting: false, error: error));
      }
      rethrow;
    }
  }

  Future<AgencyForm> saveFormDraft(String id, Map<String, dynamic> data) =>
      _run((repo) => repo.saveFormDraft(id, data), 'agency_form');
  Future<AgencyForm> publishForm(String id, {String? revision}) =>
      _run((repo) => repo.publishForm(id, revision: revision), 'agency_form');
  Future<AgencyAnnouncement> publishAnnouncement(
    String id,
    Map<String, dynamic> data,
  ) => _run(
    (repo) => repo.publishAnnouncement(id, data),
    'agency_announcements',
  );
  Future<AgencyImageUpload> uploadCover(
    String id,
    Uint8List bytes,
    String filename,
    String mimeType, {
    String? replaceCoverId,
    required void Function(int, int) onSendProgress,
  }) => _run(
    (repo) => repo.uploadTripImage(
      id,
      bytes,
      filename,
      mimeType,
      isCover: true,
      replaceCoverId: replaceCoverId,
      onSendProgress: onSendProgress,
    ),
    'agency_cover',
  );

  Future<AgencyProfile> updateProfile(Map<String, dynamic> changes) =>
      _run((repo) => repo.updateProfile(changes), 'agency_profile');
  Future<AgencyTrip> saveTrip(String? id, Map<String, dynamic> data) => _run(
    (repo) => id == null ? repo.createTrip(data) : repo.updateTrip(id, data),
    'agency_trips',
  );
  Future<AgencyTrip> publishTrip(String id) =>
      _run((repo) => repo.publishTrip(id), 'agency_trips');
  Future<AgencyTrip> cancelTrip(String id) =>
      _run((repo) => repo.cancelTrip(id), 'agency_trips');
}

class AgencyDecisionsCubit extends Cubit<Set<String>> {
  AgencyDecisionsCubit(this._repository, this._changes) : super(const {}) {
    _changes.addListener(_sessionChanged);
  }
  int _account = 0;
  void _sessionChanged() {
    if (!_changes.accountChanged) return;
    ++_account;
    emit(const {});
  }

  @override
  Future<void> close() {
    _changes.removeListener(_sessionChanged);
    return super.close();
  }

  final AgencyRepository Function() _repository;
  final CacheChanges _changes;

  Future<void> decide(
    String reservationId,
    String decision, {
    String? reason,
  }) async {
    if (isClosed || state.contains(reservationId)) return;
    final account = _account;
    emit(Set.unmodifiable({...state, reservationId}));
    try {
      await _changes.write(
        {
          'agency_reservation_detail',
          'agency_reservations',
          'agency_waiting_list',
          'agency_participants',
          'agency_trips',
          'notifications',
          'public_trip_detail',
          'public_trips',
        },
        () => _repository().decideReservation(
          reservationId,
          decision,
          reason: reason,
        ),
      );
    } finally {
      if (!isClosed && account == _account) {
        emit(Set.unmodifiable({...state}..remove(reservationId)));
      }
    }
  }
}
