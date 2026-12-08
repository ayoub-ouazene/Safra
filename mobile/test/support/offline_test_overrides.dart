import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/providers/offline_cache_providers.dart';

List<Override> offlineTestOverrides({
  SafraConnection initialStatus = SafraConnection.online,
}) {
  final database = LocalCacheDatabase(NativeDatabase.memory());
  final connection = ConnectivityService(initialStatus: initialStatus);
  addTearDown(database.close);
  addTearDown(connection.dispose);
  return [
    localCacheDatabaseProvider.overrideWithValue(database),
    connectivityServiceProvider.overrideWithValue(connection),
  ];
}
