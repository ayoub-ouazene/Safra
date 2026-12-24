import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/storage/trip_cover_cache.dart';
import 'package:mobile/core/storage/trip_cover_store_io.dart';

import '../../support/trip_cover_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory directory;
  late Uint8List red;
  late Uint8List green;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('safra-trip-cover-');
    red = coverPng(225, 60, 10);
    green = coverPng(20, 140, 64);
  });

  tearDown(() async => directory.delete(recursive: true));

  TripCoverCache cache(
    CoverAdapter adapter, {
    TripCoverDiskStore? store,
    int maxImageBytes = 1024 * 1024,
  }) {
    final client = Dio()..httpClientAdapter = adapter;
    addTearDown(() => client.close(force: true));
    return TripCoverCache(
      client: client,
      store: store ?? TripCoverDiskStore(() async => directory),
      maxImageBytes: maxImageBytes,
    );
  }

  test(
    'persists a valid public cover and reuses it after a cold offline read',
    () async {
      final url = coverUri('djanet');
      final first = CoverAdapter((_) => coverResponse(red));
      expect(await cache(first).load(url, canDownload: () => true), red);
      final request = first.requests.single;
      expect(
        request.headers.keys.map((key) => key.toLowerCase()),
        isNot(contains('authorization')),
      );
      expect(request.followRedirects, isFalse);
      final offline = CoverAdapter(
        (_) => throw StateError('No network expected'),
      );
      expect(await cache(offline).load(url, canDownload: () => false), red);
      expect(offline.requests, isEmpty);
    },
  );

  test('coalesces concurrent reads across cover surfaces', () async {
    final url = coverUri('tikjda');
    final started = Completer<void>();
    final reply = Completer<ResponseBody>();
    final adapter = CoverAdapter((_) {
      started.complete();
      return reply.future;
    });
    final service = cache(adapter);
    final first = service.load(url, canDownload: () => true);
    await started.future;
    final second = service.load(url, canDownload: () => true);
    expect(await service.load(url, canDownload: () => false), isNull);
    reply.complete(coverResponse(green));
    expect(await Future.wait([first, second]), [green, green]);
    expect(adapter.requests, hasLength(1));
  });

  test(
    'discards corrupt files and abandoned writes, then downloads on reconnect',
    () async {
      final uri = coverUri('corrupt');
      final adapter = CoverAdapter((_) => coverResponse(green));
      await cache(adapter).load(uri, canDownload: () => true);
      final entry = directory.listSync().whereType<File>().single;
      await entry.writeAsBytes([0, 1, 2, 3]);
      final partial = File(entry.path.replaceAll('.img', '.part'));
      await partial.writeAsBytes(red);

      final restarted = cache(adapter);
      expect(await restarted.load(uri, canDownload: () => false), isNull);
      expect(await partial.exists(), isFalse);
      expect(await entry.exists(), isFalse);
      expect(adapter.requests, hasLength(1));
      expect(await restarted.load(uri, canDownload: () => true), green);
      expect(adapter.requests, hasLength(2));
    },
  );

  test('a replacement URL cannot pick up the previous image', () async {
    final previous = coverUri('djanet');
    final replacement = Uri.parse(
      previous.toString().replaceFirst('/v1/', '/v2/'),
    );
    final adapter = CoverAdapter(
      (request) => coverResponse(request.uri == previous ? red : green),
    );
    final service = cache(adapter);
    expect(await service.load(previous, canDownload: () => true), red);
    expect(await service.load(replacement, canDownload: () => false), isNull);
    expect(await service.load(replacement, canDownload: () => true), green);
    final restarted = cache(adapter);
    expect(await restarted.load(replacement, canDownload: () => false), green);
    expect(adapter.requests, hasLength(2));
  });

  test(
    'keeps the trip’s last good cover until replacement bytes are saved',
    () async {
      final original = coverUri('original');
      final replacement = coverUri('replacement');
      var available = false;
      final adapter = CoverAdapter((request) {
        if (request.uri == original) return coverResponse(red);
        if (available) return coverResponse(green);
        return ResponseBody.fromString('missing', 503);
      });
      expect(
        await cache(adapter)
            .load(original, tripId: 'trip-a', canDownload: () => true),
        red,
      );
      final reopened = cache(adapter);
      expect(
        await reopened.load(
          replacement,
          tripId: 'trip-a',
          canDownload: () => false,
        ),
        red,
      );
      expect(
        await reopened.load(
          replacement,
          tripId: 'trip-b',
          canDownload: () => false,
        ),
        isNull,
      );
      expect(
        await reopened.load(
          replacement,
          tripId: 'trip-a',
          canDownload: () => true,
        ),
        red,
      );
      available = true;
      expect(
        await reopened.load(
          replacement,
          tripId: 'trip-a',
          canDownload: () => true,
        ),
        green,
      );
      expect(await cache(adapter).previous('trip-a'), green);
    },
  );

  test(
    'failed, oversized, private and malformed responses leave no cache entry',
    () async {
      final adapter = CoverAdapter(
        (request) => switch (request.uri.pathSegments.last) {
          'not-found.png' => ResponseBody.fromString('missing', 404),
          'private.png' => ResponseBody.fromBytes(
            red,
            200,
            headers: {
              'content-type': ['image/png'],
              'cache-control': ['private, max-age=60'],
            },
          ),
          'broken.png' => coverResponse(Uint8List.fromList([1, 2, 3])),
          'text.png' => coverResponse(red, mime: 'text/plain'),
          'advertised.png' => coverResponse(Uint8List(1025)),
          'streamed.png' => ResponseBody(
            Stream.value(Uint8List(1025)),
            200,
            headers: {
              'content-type': ['image/png'],
            },
          ),
          _ => throw StateError('Unexpected URL'),
        },
      );
      final service = cache(adapter, maxImageBytes: 1024);
      for (final name in [
        'not-found',
        'private',
        'broken',
        'text',
        'advertised',
        'streamed',
      ]) {
        expect(
          await service.load(coverUri(name), canDownload: () => true),
          isNull,
          reason: name,
        );
      }
      expect(directory.listSync(), isEmpty);
    },
  );

  test(
    'signed, private and unrelated origins never reach the downloader',
    () async {
      final adapter = CoverAdapter(
        (_) => throw StateError('Unexpected request'),
      );
      final service = cache(adapter);
      for (final url in [
        'https://res.cloudinary.com/test/image/authenticated/reservation_upload/file.jpg',
        'https://res.cloudinary.com/test/image/upload/s--secret--/file.jpg',
        'https://res.cloudinary.com/test/image/upload/file.jpg?token=secret',
        'https://res.cloudinary.com/test/image/upload/reservation_upload/file.jpg',
        'https://safra.example/api/v1/files/private',
        'https://res.cloudinary.com.evil.example/test/image/upload/file.jpg',
      ]) {
        expect(
          await service.load(Uri.parse(url), canDownload: () => true),
          isNull,
        );
      }
      expect(adapter.requests, isEmpty);
    },
  );

  test('evicts the least recently read entry and expires old files', () async {
    var now = DateTime.utc(2026, 12, 21);
    final store = TripCoverDiskStore(
      () async => directory,
      now: () => now,
      maxBytes: 8,
      maxEntries: 2,
      maxIdle: const Duration(days: 1),
    );
    final bytes = Uint8List.fromList([1, 2, 3, 4]);
    final first = List.filled(64, 'a').join();
    final second = List.filled(64, 'b').join();
    final third = List.filled(64, 'c').join();
    await store.write(first, bytes);
    now = now.add(const Duration(minutes: 1));
    await store.write(second, bytes);
    now = now.add(const Duration(minutes: 1));
    expect(await store.read(first), bytes);
    now = now.add(const Duration(minutes: 1));
    await store.write(third, bytes);
    expect(await store.read(second), isNull);
    expect(await store.read(first), bytes);
    final files = directory.listSync().whereType<File>().toList();
    expect(files, hasLength(2));
    expect(files.fold<int>(0, (sum, file) => sum + file.lengthSync()), 8);
    now = now.add(const Duration(days: 2));
    expect(await store.read(first), isNull);
    expect(await store.read(third), isNull);
  });

  test('failed disk writes still allow the image to display online', () async {
    final store = TripCoverDiskStore(
      () async => throw const FileSystemException('cache unavailable'),
    );
    final adapter = CoverAdapter((_) => coverResponse(red));
    final service = cache(adapter, store: store);
    expect(
      await service.load(coverUri('unwritable'), canDownload: () => true),
      red,
    );
    expect(
      await service.load(coverUri('unwritable'), canDownload: () => false),
      isNull,
    );
  });
}
