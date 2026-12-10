import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'agency_catalogs.dart';

enum AgencyCatalogStatus { loading, loaded, failed }

typedef AgencyCatalogLoader = Future<List<AgencyCatalogOption>> Function();

@immutable
class AgencyCatalogState {
  const AgencyCatalogState({
    this.status = AgencyCatalogStatus.loading,
    this.wilayas = const [],
    this.categories = const [],
    this.errorMessage,
  });

  final AgencyCatalogStatus status;
  final List<AgencyCatalogOption> wilayas;
  final List<AgencyCatalogOption> categories;
  final String? errorMessage;
}

class AgencyCatalogCubit extends Cubit<AgencyCatalogState> {
  AgencyCatalogCubit({
    this.wilayaLoader = loadWilayas,
    this.categoryLoader = loadTripCategories,
  }) : super(const AgencyCatalogState());

  final AgencyCatalogLoader wilayaLoader;
  final AgencyCatalogLoader categoryLoader;

  Future<void> load() async {
    emit(const AgencyCatalogState(status: AgencyCatalogStatus.loading));
    try {
      final catalogs = await Future.wait([wilayaLoader(), categoryLoader()]);
      emit(
        AgencyCatalogState(
          status: AgencyCatalogStatus.loaded,
          wilayas: catalogs[0],
          categories: catalogs[1],
        ),
      );
    } catch (error, stackTrace) {
      addError(error, stackTrace);
      emit(
        const AgencyCatalogState(
          status: AgencyCatalogStatus.failed,
          errorMessage: 'The local travel catalogs could not be loaded.',
        ),
      );
    }
  }
}
