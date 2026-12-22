import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/connectivity_service.dart';
import '../storage/trip_cover_cache.dart';
import '../storage/trip_cover_store_stub.dart'
    if (dart.library.io) '../storage/trip_cover_store_io.dart';

bool _canDownload(SafraConnection status) =>
    status == SafraConnection.online || status == SafraConnection.syncing;

final tripCoverCacheProvider = Provider<TripCoverCache>((ref) {
  // Public media never uses the authenticated Safra API client.
  final client = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
    ),
  );
  final cache = TripCoverCache(client: client, store: createTripCoverStore());
  ref.listen(connectionStatusProvider, (_, next) {
    if (next == SafraConnection.offline) cache.interruptDownloads();
  });
  ref.onDispose(() => client.close(force: true));
  return cache;
});

final _tripCoverBytes = FutureProvider.autoDispose.family<Uint8List?, Uri>((
  ref,
  uri,
) {
  final networkAvailable = ref.watch(
    connectionStatusProvider.select(_canDownload),
  );
  final connection = ref.read(connectivityServiceProvider);
  return ref
      .watch(tripCoverCacheProvider)
      .load(
        uri,
        canDownload: () => networkAvailable && _canDownload(connection.status),
      );
});

/// The cover URL must come from public listing or reservation trip metadata.
class PublicTripCover extends ConsumerWidget {
  const PublicTripCover({
    super.key,
    required this.url,
    required this.placeholder,
    this.height,
    this.width,
  });

  final String? url;
  final Widget placeholder;
  final double? height;
  final double? width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uri = publicTripCoverUri(url);
    if (uri == null) return placeholder;
    if (kIsWeb) {
      final online = ref.watch(connectionStatusProvider.select(_canDownload));
      if (!online) return placeholder;
      return Image.network(
        uri.toString(),
        height: height,
        width: width,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    }
    final bytes = ref.watch(_tripCoverBytes(uri)).valueOrNull;
    if (bytes == null) return placeholder;
    return Image.memory(
      bytes,
      height: height,
      width: width,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}
