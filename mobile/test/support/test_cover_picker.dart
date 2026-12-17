import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';

void installTestCoverPicker() {
  final original = FilePickerPlatform.instance;
  FilePickerPlatform.instance = _Picker();
  addTearDown(() => FilePickerPlatform.instance = original);
}

final class _Picture extends PlatformFile {
  @override
  String get name => 'cover.png';
  @override
  Uri get uri => Uri.file(name);
  @override
  Never get xFile => throw UnsupportedError('The test cover is in memory');
  @override
  int? lengthSync() => null;
  @override
  Future<Uint8List> readAsBytes() async => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGPgi7L5DwACwgGkteCNRAAAAABJRU5ErkJggg==',
  );
  @override
  Future<int> length() async => (await readAsBytes()).length;
  @override
  Stream<Uint8List> readAsByteStream() async* {
    yield await readAsBytes();
  }
}

class _Picker extends FilePickerPlatform {
  @override
  Future<PlatformFile?> pickFile({
    String? dialogTitle,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Function(FilePickerStatus)? onFileLoading,
    int compressionQuality = 0,
    AndroidOptions androidOptions = const AndroidOptions(),
    DarwinOptions darwinOptions = const DarwinOptions(),
    WindowsOptions windowsOptions = const WindowsOptions(),
    LinuxOptions linuxOptions = const LinuxOptions(),
    WebOptions webOptions = const WebOptions(),
  }) async => _Picture();
}
