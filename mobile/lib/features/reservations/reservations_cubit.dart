import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/reservation_models.dart';
import '../../data/repositories/reservations_repository.dart';

enum ReservationsStatus { initial, loading, loaded, failed }

@immutable
class ReservationsState {
  const ReservationsState({
    this.status = ReservationsStatus.initial,
    this.reservations,
    this.selectedStatus,
    this.error,
  });

  final ReservationsStatus status;
  final List<ReservationListItem>? reservations;
  final String? selectedStatus;
  final Object? error;
}

class ReservationsCubit extends Cubit<ReservationsState> {
  ReservationsCubit(this._repository) : super(const ReservationsState());

  final ReservationsRepository _repository;
  int _requestId = 0;

  Future<void> load() async {
    final requestId = ++_requestId;
    emit(
      ReservationsState(
        status: ReservationsStatus.loading,
        reservations: state.reservations,
        selectedStatus: state.selectedStatus,
      ),
    );
    try {
      final reservations = await _repository.listMine();
      if (isClosed || requestId != _requestId) return;
      emit(
        ReservationsState(
          status: ReservationsStatus.loaded,
          reservations: reservations,
          selectedStatus: state.selectedStatus,
        ),
      );
    } catch (error, stackTrace) {
      if (isClosed || requestId != _requestId) return;
      addError(error, stackTrace);
      emit(
        ReservationsState(
          status: ReservationsStatus.failed,
          reservations: state.reservations,
          selectedStatus: state.selectedStatus,
          error: error,
        ),
      );
    }
  }

  void selectStatus(String? status) {
    emit(
      ReservationsState(
        status: state.status,
        reservations: state.reservations,
        selectedStatus: status,
        error: state.error,
      ),
    );
  }

  void reset() {
    _requestId++;
    emit(const ReservationsState());
  }
}
