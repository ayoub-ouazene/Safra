import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../network/api_config.dart';
import 'trip_cover_store.dart';

const _maxPixels = 24 * 1000 * 1000;

/// Accepts only unsigned public image deliveries from trip-cover metadata.
Uri? publicTripCoverUri(String? value) {
  final uri = value == null ? null : Uri.tryParse(value);
  if (uri == null ||
      uri.userInfo.isNotEmpty ||
      uri.hasQuery ||
      uri.hasFragment) {
    return null;
  }

  final segments = uri.pathSegments;
  if (uri.scheme == 'https' &&
      uri.host == 'res.cloudinary.com' &&
      uri.port == 443 &&
      segments.length >= 4 &&
      segments[1] == 'image' &&
      segments[2] == 'upload' &&
      !segments.any(
        (segment) =>
            segment.startsWith('s--') ||
            const {
              'reservation_upload',
              'traveler_avatar',
              'agency_logo',
            }.contains(segment),
      )) {
    return uri;
  }

  // Physical Android fixtures can use public covers on the same loopback origin.
  final api = Uri.parse(ApiConfig.baseUrl);
  if (uri.scheme == 'http' &&
      const {'127.0.0.1', 'localhost', '::1'}.contains(uri.host) &&
      uri.host == api.host &&
      uri.port == api.port &&
      segments.length == 2 &&
      segments.first == 'issue-67-covers' &&
      RegExp(r'^[a-z0-9-]+\.(png|jpg)$').hasMatch(segments.last)) {
    return uri;
  }
  return null;
}

class TripCoverCache {
  TripCoverCache({
    required Dio client,
    required TripCoverStore? store,
    int maxImageBytes = tripCoverMaxImageBytes,
  }) : _client = client,
       _store = store,
       _maxImageBytes = maxImageBytes;

  final Dio _client;
  final TripCoverStore? _store;
  final int _maxImageBytes;
  final _pending = <String, (CancelToken, Future<Uint8List?>)>{};
  final _tripLoads = <String, Object>{};
  static final _coverKeyPattern = RegExp(r'^[0-9a-f]{64}$');

  String _key(String value) => sha256.convert(utf8.encode(value)).toString();

  Future<Uint8List?> previous(String tripId) async {
    try {
      final marker = await _store?.read(
        _key('trip:$tripId'),
        validate: (bytes) => Future.value(
          bytes.length == 64 &&
              _coverKeyPattern.hasMatch(String.fromCharCodes(bytes)),
        ),
      );
      if (marker != null) return await _read(String.fromCharCodes(marker));
    } catch (_) {
      // The URL-based cache still works if the trip marker is unavailable.
    }
    return null;
  }

  Future<Uint8List?> load(
    Uri uri, {
    required bool Function() canDownload,
    String? tripId,
  }) async {
    if (publicTripCoverUri(uri.toString()) == null) return null;
    final key = _key(uri.toString());
    if (tripId == null) return _loadUrl(key, uri, canDownload);
    final request = Object();
    _tripLoads[tripId] = request;
    try {
      final bytes = await _loadUrl(key, uri, canDownload);
      if (bytes == null) return await previous(tripId);
      if (await _read(key) != null && _tripLoads[tripId] == request) {
        try {
          await _store?.write(
            _key('trip:$tripId'),
            Uint8List.fromList(key.codeUnits),
            replace: true,
          );
        } catch (_) {
          // A failed marker update leaves the preceding fallback available.
        }
      }
      return bytes;
    } finally {
      if (_tripLoads[tripId] == request) _tripLoads.remove(tripId);
    }
  }

  Future<Uint8List?> _loadUrl(
    String key,
    Uri uri,
    bool Function() canDownload,
  ) async {
    if (!canDownload()) return _read(key);

    final pending = _pending[key];
    if (pending != null) return pending.$2;
    final token = CancelToken();
    final future = _load(key, uri, token, canDownload).whenComplete(() {
      if (_pending[key]?.$1 == token) _pending.remove(key);
    });
    _pending[key] = (token, future);
    return future;
  }

  void interruptDownloads() {
    for (final (token, _) in _pending.values) {
      token.cancel('Device is offline');
    }
    _pending.clear();
  }

  Future<Uint8List?> _read(String key) async {
    try {
      return await _store?.read(
        key,
        validate: (bytes) async =>
            bytes.length <= _maxImageBytes && await _validImage(bytes),
      );
    } catch (_) {
      // Storage or decoding failures are misses. Live covers can still load.
      return null;
    }
  }

  Future<Uint8List?> _load(
    String key,
    Uri uri,
    CancelToken token,
    bool Function() canDownload,
  ) async {
    final cached = await _read(key);
    if (cached != null || !canDownload() || token.isCancelled) return cached;

    Uint8List? bytes;
    try {
      bytes = await _download(uri, token).timeout(
        const Duration(seconds: 20),
        onTimeout: () {
          token.cancel('Cover download timed out');
          return null;
        },
      );
    } catch (_) {
      return null;
    }
    if (bytes == null || token.isCancelled || !await _validImage(bytes)) {
      return null;
    }

    try {
      await _store?.write(key, bytes);
    } catch (_) {
      // A full or unavailable cache must not hide a valid online cover.
    }
    return bytes;
  }

  Future<Uint8List?> _download(Uri uri, CancelToken token) async {
    final response = await _client.getUri<ResponseBody>(
      uri,
      cancelToken: token,
      options: Options(
        responseType: ResponseType.stream,
        followRedirects: false,
      ),
    );
    final body = response.data;
    final type = response.headers.value(Headers.contentTypeHeader) ?? '';
    final cacheControl =
        response.headers['cache-control']?.join(',').toLowerCase() ?? '';
    final length = int.tryParse(
      response.headers.value(Headers.contentLengthHeader) ?? '',
    );
    if (response.statusCode != 200 ||
        body == null ||
        !type.toLowerCase().startsWith('image/') ||
        cacheControl
            .split(',')
            .any(
              (value) =>
                  value.trim() == 'no-store' ||
                  value.trim().startsWith('private'),
            ) ||
        (length != null && length > _maxImageBytes)) {
      token.cancel('Unsupported cover response');
      return null;
    }

    final data = BytesBuilder(copy: false);
    await for (final chunk in body.stream) {
      if (chunk.length > _maxImageBytes - data.length) {
        token.cancel('Cover exceeds the byte limit');
        return null;
      }
      data.add(chunk);
    }
    return data.takeBytes();
  }

  Future<bool> _validImage(Uint8List bytes) async {
    if (bytes.isEmpty) return false;
    ui.ImmutableBuffer? buffer;
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width * descriptor.height > _maxPixels) return false;
      codec = await descriptor.instantiateCodec(
        targetWidth: 1,
        targetHeight: 1,
      );
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      return true;
    } catch (_) {
      return false;
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer?.dispose();
    }
  }
}
