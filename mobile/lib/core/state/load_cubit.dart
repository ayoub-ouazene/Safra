import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../network/api_client.dart';
import '../storage/cache_changes.dart';

@immutable
class LoadState<T> {
  LoadState.loading([LoadState<T>? previous, this.generation = 0])
    : value = previous?.value,
      hasValue = previous?.hasValue ?? false,
      isLoading = true,
      error = null,
      stackTrace = null;
  const LoadState.loaded(this.value, [this.generation = 0])
    : hasValue = true,
      isLoading = false,
      error = null,
      stackTrace = null;
  LoadState.failed(
    this.error,
    this.stackTrace, [
    LoadState<T>? previous,
    this.generation = 0,
  ]) : value = previous?.value,
       hasValue = previous?.hasValue ?? false,
       isLoading = false;

  final int generation;
  final T? value;
  final bool hasValue;
  final bool isLoading;
  final Object? error;
  final StackTrace? stackTrace;
  bool get hasError => error != null;

  @override
  bool operator ==(Object other) =>
      other is LoadState<T> &&
      other.runtimeType == runtimeType &&
      (generation, value, hasValue, isLoading, error, stackTrace) ==
          (
            other.generation,
            other.value,
            other.hasValue,
            other.isLoading,
            other.error,
            other.stackTrace,
          );
  @override
  int get hashCode =>
      Object.hash(generation, value, hasValue, isLoading, error, stackTrace);

  R when<R>({
    required R Function() loading,
    required R Function(T) data,
    required R Function(Object, StackTrace) error,
    bool keepVisible = true,
  }) {
    if (isLoading && (!hasValue || !keepVisible)) return loading();
    if (hasError) return error(this.error!, stackTrace!);
    return data(value as T);
  }

  LoadState<R> map<R>(R Function(T) convert) {
    try {
      final result = hasValue ? LoadState<R>.loaded(convert(value as T)) : null;
      if (isLoading) return LoadState<R>.loading(result);
      if (hasError) return LoadState<R>.failed(error, stackTrace, result);
      return result!;
    } catch (e, stack) {
      return LoadState<R>.failed(e, stack);
    }
  }
}

/// One request at a time per generation. A changed account always drops
/// previous data, including results still in flight.
class LoadCubit<T> extends Cubit<LoadState<T>> {
  LoadCubit(
    this._fetch,
    this._changes,
    this.collection, {
    this.accountScoped = true,
    this.related = const {},
  }) : super(LoadState<T>.loading()) {
    _changes.addListener(_changed);
  }

  final Future<T> Function() _fetch;
  final CacheChanges _changes;
  final String collection;
  final bool accountScoped;
  final Set<String> related;
  int _generation = 0;
  Future<void>? _pending;

  void _changed() {
    if (_changes.accountChanged && accountScoped) {
      ++_generation;
      _pending = null;
      emit(LoadState<T>.loading(null, _generation));
    } else if ((_changes.collection == collection ||
            related.contains(_changes.collection)) &&
        _pending != null) {
      refresh();
    }
  }

  Future<R> write<R>(
    Future<R> Function() action, {
    Set<String> also = const {},
  }) => _changes.write({collection, ...also}, action);

  LoadState<T> get current {
    ensureLoaded();
    return state;
  }

  Future<void> ensureLoaded() => _pending ?? refresh();

  Future<void> refresh() {
    if (isClosed) return Future.value();
    return _pending = _load(++_generation);
  }

  Future<void> _load(int generation) async {
    emit(LoadState<T>.loading(state, generation));
    try {
      final result = await _fetch();
      if (!isClosed && generation == _generation) {
        emit(LoadState<T>.loaded(result, generation));
      }
    } catch (error, stack) {
      if (isClosed || generation != _generation) return;
      final status = switch (error) {
        ApiException e => e.statusCode,
        DioException e => e.response?.statusCode,
        _ => null,
      };
      final denied = const {401, 403, 404, 410}.contains(status);
      emit(
        LoadState<T>.failed(error, stack, denied ? null : state, generation),
      );
    }
  }

  @override
  Future<void> close() {
    _changes.removeListener(_changed);
    return super.close();
  }
}

/// Keyed screens own their request, so navigating away releases the
/// subscription and switching ids cannot reuse another record's state.
class LoadView<T> extends StatelessWidget {
  const LoadView({
    super.key,
    required this.collection,
    required this.fetch,
    required this.builder,
    this.accountScoped = true,
  });
  final String collection;
  final Future<T> Function() fetch;
  final bool accountScoped;
  final Widget Function(BuildContext, LoadState<T>) builder;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => LoadCubit<T>(
      fetch,
      context.read<CacheChanges>(),
      collection,
      accountScoped: accountScoped,
    ),
    child: BlocBuilder<LoadCubit<T>, LoadState<T>>(
      builder: (context, state) {
        context.read<LoadCubit<T>>().ensureLoaded();
        return builder(context, state);
      },
    ),
  );
}
