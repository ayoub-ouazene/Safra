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

final _tripCoverBytes = FutureProvider.autoDispose
    .family<Uint8List?, (Uri, String?)>((ref, cover) {
      final networkAvailable = ref.watch(
        connectionStatusProvider.select(_canDownload),
      );
      final connection = ref.read(connectivityServiceProvider);
      return ref
          .watch(tripCoverCacheProvider)
          .load(
            cover.$1,
            tripId: cover.$2,
            canDownload: () =>
                networkAvailable && _canDownload(connection.status),
          );
    });

final _lastCoverBytes = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, tripId) => ref.watch(tripCoverCacheProvider).previous(tripId),
);

/// The cover URL must come from public listing or reservation trip metadata.
class PublicTripCover extends ConsumerStatefulWidget {
  const PublicTripCover({
    super.key,
    required this.url,
    required this.placeholder,
    this.height,
    this.width,
    this.tripId,
  });

  final String? url;
  final Widget placeholder;
  final double? height;
  final double? width;
  final String? tripId;

  @override
  ConsumerState<PublicTripCover> createState() => _PublicTripCoverState();
}

class _PublicTripCoverState extends ConsumerState<PublicTripCover> {
  Uint8List? _displayedCover;

  @override
  void didUpdateWidget(PublicTripCover oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tripId != widget.tripId) _displayedCover = null;
  }

  @override
  Widget build(BuildContext context) {
    final uri = publicTripCoverUri(widget.url);
    final tripId = widget.tripId;
    final placeholder = widget.placeholder;
    if (uri == null) {
      _displayedCover = null;
      return placeholder;
    }
    if (kIsWeb) {
      final online = ref.watch(connectionStatusProvider.select(_canDownload));
      if (!online) return placeholder;
      return Image.network(
        uri.toString(),
        height: widget.height,
        width: widget.width,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    }
    final current = ref.watch(_tripCoverBytes((uri, tripId))).valueOrNull;
    final bytes =
        current ??
        (tripId == null
            ? null
            : _displayedCover ??
                  ref.watch(_lastCoverBytes(tripId)).valueOrNull);
    if (bytes == null) return placeholder;
    _displayedCover = bytes;
    return Image.memory(
      bytes,
      height: widget.height,
      width: widget.width,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}
