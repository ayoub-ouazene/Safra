import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';

class AgencyCoverSelection {
  const AgencyCoverSelection(this.bytes, this.filename, this.mimeType);

  final Uint8List bytes;
  final String filename;
  final String mimeType;

  static Future<AgencyCoverSelection?> pick({bool compress = false}) async {
    final file = await FilePicker.pickFile(
      type: FileType.image,
      compressionQuality: compress ? 85 : 0,
    );
    if (file == null) return null;
    final mime = switch (file.extension?.toLowerCase()) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
    final size = await file.length();
    if (mime == null || size <= 0 || size > 10 * 1024 * 1024) {
      throw const FormatException(
        'Choose a JPEG, PNG or WEBP image up to 10 MB.',
      );
    }
    final bytes = await file.readAsBytes();
    if (compress) {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      try {
        final descriptor = await ui.ImageDescriptor.encoded(buffer);
        descriptor.dispose();
      } catch (_) {
        throw const FormatException('Invalid cover image');
      } finally {
        buffer.dispose();
      }
    }
    return AgencyCoverSelection(bytes, file.name, mime);
  }
}
