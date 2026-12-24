import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import 'trip_cover_store.dart';

TripCoverStore createTripCoverStore() => TripCoverDiskStore(() async {
  final cache = await getApplicationCacheDirectory();
  return Directory('${cache.path}/public-trip-covers-v1');
});

class TripCoverDiskStore implements TripCoverStore {
  TripCoverDiskStore(
    this._directory, {
    int maxBytes = 48 * 1024 * 1024,
    int maxEntries = 200,
    Duration maxIdle = const Duration(days: 30),
    DateTime Function()? now,
  }) : _maxBytes = maxBytes,
       _maxEntries = maxEntries,
       _maxIdle = maxIdle,
       _now = now ?? DateTime.now;

  final Future<Directory> Function() _directory;
  final int _maxBytes;
  final int _maxEntries;
  final Duration _maxIdle;
  final DateTime Function() _now;
  static final _entryName = RegExp(r'^([a-f0-9]{64})\.(img|part)$');

  Directory? _root;
  Future<void> _tail = Future.value();

  // Serialize reads, touches, pruning and atomic installs within the app.
  Future<T> _serialized<T>(Future<T> Function() run) {
    final result = _tail.then((_) => run());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }

  Future<Directory> _open() async {
    if (_root case final root?) return root;
    final root = await (await _directory()).create(recursive: true);
    await _prune(root, reservedBytes: 0, reservedEntries: 0);
    return _root = root;
  }

  bool _expired(FileStat stat) => _now().difference(stat.modified) > _maxIdle;

  @override
  Future<Uint8List?> read(
    String key, {
    Future<bool> Function(Uint8List bytes)? validate,
  }) => _serialized(() async {
    final root = await _open();
    final file = File('${root.path}/$key.img');
    final stat = await file.stat();
    if (stat.type != FileSystemEntityType.file) return null;
    if (_expired(stat) ||
        stat.size <= 0 ||
        stat.size > _maxBytes ||
        stat.size > tripCoverMaxImageBytes) {
      await file.delete();
      return null;
    }
    final bytes = await file.readAsBytes();
    if (validate != null && !await validate(bytes)) {
      await file.delete();
      return null;
    }
    try {
      await file.setLastModified(_now());
    } on FileSystemException {
      // A failed access-time update does not invalidate the image bytes.
    }
    return bytes;
  });

  @override
  Future<void> write(String key, Uint8List bytes, {bool replace = false}) =>
      _serialized(() async {
        if (bytes.isEmpty ||
            bytes.length > _maxBytes ||
            bytes.length > tripCoverMaxImageBytes) {
          return;
        }
        final root = await (await _open()).create(recursive: true);
        final file = File('${root.path}/$key.img');
        if (!replace && await file.exists()) return;
        await _prune(root, reservedBytes: bytes.length, reservedEntries: 1);
        final staged = File('${root.path}/$key.part');
        try {
          await staged.writeAsBytes(bytes, flush: true);
          await staged.setLastModified(_now());
          await staged.rename(file.path);
        } finally {
          if (await staged.exists()) await staged.delete();
        }
      });

  Future<void> _prune(
    Directory root, {
    required int reservedBytes,
    required int reservedEntries,
  }) async {
    final entries = <(File, FileStat)>[];
    var bytes = reservedBytes;
    await for (final file in root.list(followLinks: false)) {
      if (file is! File) continue;
      final name = file.uri.pathSegments.last;
      final kind = _entryName.firstMatch(name)?.group(2);
      if (kind == null) continue;
      final stat = await file.stat();
      if (kind == 'part' || _expired(stat) || stat.size <= 0) {
        await file.delete();
      } else {
        bytes += stat.size;
        entries.add((file, stat));
      }
    }

    entries.sort((a, b) => a.$2.modified.compareTo(b.$2.modified));
    var count = entries.length + reservedEntries;
    for (final (file, stat) in entries) {
      if (bytes <= _maxBytes && count <= _maxEntries) break;
      await file.delete();
      bytes -= stat.size;
      count--;
    }
  }
}
