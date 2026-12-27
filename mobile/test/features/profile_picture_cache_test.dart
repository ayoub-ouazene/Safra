import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/core/storage/offline_cache_service.dart';
import 'package:mobile/data/repositories/files_repository.dart';
import 'package:mobile/features/profile/profile_avatar.dart';
import 'package:mobile/providers/api_providers.dart';
import 'package:mobile/providers/offline_cache_providers.dart';

class _Files extends FilesRepository {
  _Files() : super(Dio());
  final pixel = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGOYOXMmAAOaAcwPZWQaAAAAAElFTkSuQmCC',
  );
  int downloads = 0;
  @override
  Future<Uint8List> downloadAttachment(String id) async {
    downloads++;
    return id == 'broken' ? Uint8List(0) : pixel;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final role in ['traveler', 'agency']) {
    test(
      '$role picture survives database reopen only for its account and asset',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'safra-picture-',
        );
        final file = File('${directory.path}/cache.sqlite');
        final files = _Files();
        Future<void> visit(
          String user,
          SafraConnection status,
          Future<void> Function(
            Future<Uint8List?> Function(String),
            OfflineCacheService,
          )
          check,
        ) async {
          final account = OfflineAccount(user, role);
          final connection = ConnectivityService(initialStatus: status);
          final db = LocalCacheDatabase(NativeDatabase(file));
          final cache = OfflineCacheService(
            database: db,
            connection: connection,
            currentAccount: () => account,
            onUpdated: () {},
            onUnauthorized: () {},
          );
          final container = ProviderContainer(
            overrides: [
              connectivityServiceProvider.overrideWithValue(connection),
              offlineCacheProvider.overrideWithValue(cache),
              offlineAccountProvider.overrideWithValue(account),
              filesRepositoryProvider.overrideWithValue(files),
            ],
          );
          try {
            await check(
              (asset) => container.read(
                profilePictureProvider((
                  user: user,
                  asset: asset,
                  url: null,
                  own: true,
                )).future,
              ),
              cache,
            );
          } finally {
            container.dispose();
            cache.dispose();
            connection.dispose();
            await db.close();
          }
        }

        try {
          await visit('owner', SafraConnection.online, (read, _) async {
            expect(await read('old'), files.pixel);
            await expectLater(read('broken'), throwsFormatException);
          });
          await visit('owner', SafraConnection.offline, (read, _) async {
            expect(await read('old'), files.pixel);
            await expectLater(read('new'), throwsA(isA<OfflineCacheMiss>()));
            await expectLater(read('broken'), throwsA(isA<OfflineCacheMiss>()));
          });
          await visit('other', SafraConnection.offline, (read, _) async {
            await expectLater(read('old'), throwsA(isA<OfflineCacheMiss>()));
          });
          await visit('owner', SafraConnection.online, (read, cache) async {
            await cache.invalidateCollections(['profile_picture']);
            expect(await read('new'), files.pixel);
          });
          await visit('owner', SafraConnection.offline, (read, cache) async {
            await expectLater(read('old'), throwsA(isA<OfflineCacheMiss>()));
            expect(await read('new'), files.pixel);
            await cache.clearAccount('owner');
          });
          await visit('owner', SafraConnection.offline, (read, _) async {
            await expectLater(read('new'), throwsA(isA<OfflineCacheMiss>()));
          });
          expect(files.downloads, 3);
        } finally {
          await directory.delete(recursive: true);
        }
      },
    );
  }
}
