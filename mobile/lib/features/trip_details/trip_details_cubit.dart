import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/network/api_config.dart';
import '../../data/models/trip_models.dart';
import '../../data/repositories/trips_repository.dart';

enum TripDetailsStatus { loading, loaded, failed }

@immutable
class TripDetailsState {
  const TripDetailsState({
    this.status = TripDetailsStatus.loading,
    this.trip,
    this.error,
  });

  final TripDetailsStatus status;
  final Trip? trip;
  final Object? error;
}

class TripDetailsCubit extends Cubit<TripDetailsState> {
  TripDetailsCubit(this._repository) : super(const TripDetailsState());

  final TripsRepository _repository;

  Future<void> load(String tripId) async {
    emit(const TripDetailsState(status: TripDetailsStatus.loading));
    if (!ApiConfig.useApi) {
      emit(const TripDetailsState(status: TripDetailsStatus.loaded));
      return;
    }
    try {
      final trip = await _repository.getTrip(tripId);
      emit(TripDetailsState(status: TripDetailsStatus.loaded, trip: trip));
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(TripDetailsState(status: TripDetailsStatus.failed, error: error));
    }
  }
}
