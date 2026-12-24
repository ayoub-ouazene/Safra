import 'dart:typed_data';

const tripCoverMaxImageBytes = 10 * 1024 * 1024;

abstract interface class TripCoverStore {
  Future<Uint8List?> read(
    String key, {
    Future<bool> Function(Uint8List bytes)? validate,
  });
  Future<void> write(String key, Uint8List bytes, {bool replace = false});
}
