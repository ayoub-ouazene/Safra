import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/network/api_config.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../data/models/trip_models.dart';
import '../../data/repositories/trips_repository.dart';

enum TripExploreStatus { loading, loaded, failed }

@immutable
class TripExploreFilters {
  const TripExploreFilters({
    this.query = '',
    this.departureCode,
    this.destinationCode,
    this.categoryCode,
    this.durationDays,
    this.minPrice,
    this.maxPrice,
    this.sortBy = 'starts_soon',
  });

  final String query;
  final String? departureCode;
  final String? destinationCode;
  final String? categoryCode;
  final int? durationDays;
  final String? minPrice;
  final String? maxPrice;
  final String sortBy;
}

@immutable
class TripExploreState {
  const TripExploreState({
    this.status = TripExploreStatus.loading,
    this.items = const [],
    this.total = 0,
    this.offset = 0,
    this.hasMore = false,
    this.loadingMore = false,
    this.errorMessage,
    this.error,
    this.filters = const TripExploreFilters(),
  });

  final TripExploreStatus status;
  final List<TripSearchResult> items;
  final int total;
  final int offset;
  final bool hasMore;
  final bool loadingMore;
  final String? errorMessage;
  final Object? error;
  final TripExploreFilters filters;

  bool get isLoading => status == TripExploreStatus.loading;

  TripExploreState copyWith({TripExploreFilters? filters}) => TripExploreState(
    status: status,
    items: items,
    total: total,
    offset: offset,
    hasMore: hasMore,
    loadingMore: loadingMore,
    errorMessage: errorMessage,
    error: error,
    filters: filters ?? this.filters,
  );
}

class TripExploreCubit extends Cubit<TripExploreState> {
  TripExploreCubit(this._repository) : super(const TripExploreState());

  final TripsRepository _repository;
  int _generation = 0;

  void updateFilters(TripExploreFilters filters) =>
      emit(state.copyWith(filters: filters));

  void cancelPendingLoad() => _generation++;

  Future<void> load({required bool reset, bool keepVisible = false}) async {
    final filters = state.filters;
    if (!ApiConfig.useApi) {
      emit(
        TripExploreState(
          status: TripExploreStatus.failed,
          errorMessage: 'Live trip service is not enabled. Start the backend and enable API mode.',
          filters: filters,
        ),
      );
      return;
    }
    if (!reset && (state.isLoading || state.loadingMore || !state.hasMore)) {
      return;
    }
    final generation = reset ? ++_generation : _generation;
    final offset = reset ? 0 : state.offset;
    emit(
      TripExploreState(
        status: reset ? TripExploreStatus.loading : TripExploreStatus.loaded,
        items: reset && !keepVisible ? const [] : state.items,
        total: reset && !keepVisible ? 0 : state.total,
        offset: reset && !keepVisible ? 0 : state.offset,
        hasMore: state.hasMore,
        loadingMore: !reset,
        filters: filters,
      ),
    );
    try {
      final page = await _repository.listPublicTrips(
        query: filters.query.isEmpty ? null : filters.query,
        departureWilayaCode: filters.departureCode,
        destinationWilayaCode: filters.destinationCode,
        categoryCode: filters.categoryCode,
        durationDays: filters.durationDays,
        minPriceDzd: filters.minPrice,
        maxPriceDzd: filters.maxPrice,
        sortBy: filters.sortBy,
        availableOnly: false,
        limit: 20,
        offset: offset,
      );
      if (isClosed || generation != _generation) return;
      emit(
        TripExploreState(
          status: TripExploreStatus.loaded,
          items: reset ? page.items : [...state.items, ...page.items],
          total: page.total,
          offset: page.offset + page.items.length,
          hasMore: page.hasMore,
          filters: filters,
        ),
      );
    } on OfflineCacheMiss catch (error, stackTrace) {
      if (isClosed || generation != _generation) return;
      addError(error, stackTrace);
      emit(
        TripExploreState(
          status: TripExploreStatus.failed,
          items: state.items,
          total: state.total,
          offset: state.offset,
          errorMessage: state.items.isEmpty ? 'offline_cache_miss' : null,
          error: error,
          filters: filters,
        ),
      );
    } catch (error, stackTrace) {
      if (isClosed || generation != _generation) return;
      addError(error, stackTrace);
      emit(
        TripExploreState(
          status: TripExploreStatus.failed,
          items: state.items,
          total: state.total,
          offset: state.offset,
          errorMessage: state.items.isEmpty
              ? 'Could not load trips. Check your connection and retry.'
              : null,
          error: error,
          filters: filters,
        ),
      );
    }
  }

  void showCatalogError(String message) {
    emit(
      TripExploreState(
        status: TripExploreStatus.failed,
        items: state.items,
        total: state.total,
        offset: state.offset,
        hasMore: state.hasMore,
        errorMessage: message,
        filters: state.filters,
      ),
    );
  }
}
