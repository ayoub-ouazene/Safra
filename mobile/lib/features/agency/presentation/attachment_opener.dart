import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../data/models/reservation_models.dart';

typedef NativeAttachmentLaunch = Future<bool> Function(
  String path,
  String mimeType,
);

final attachmentOpenerProvider = Provider<AttachmentOpener>(
  (ref) => AttachmentOpener(),
);

class AttachmentOpener {
  AttachmentOpener({
    Future<Directory> Function()? temporaryDirectory,
    NativeAttachmentLaunch? launch,
  }) : _temporaryDirectory = temporaryDirectory ?? getTemporaryDirectory,
       _launch = launch ?? _openWithNativeApp;

  final Future<Directory> Function() _temporaryDirectory;
  final NativeAttachmentLaunch _launch;

  static const _nativeTypes = {
    'application/pdf': '.pdf',
    'application/msword': '.doc',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document':
        '.docx',
    'application/vnd.ms-excel': '.xls',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet':
        '.xlsx',
    'text/plain': '.txt',
  };

  static bool canOpenNatively(String mimeType) =>
      _nativeTypes.containsKey(mimeType.toLowerCase());

  Future<bool> open(AnswerAttachment attachment, Uint8List bytes) async {
    final mimeType = attachment.mimeType.toLowerCase();
    final extension = _nativeTypes[mimeType];
    if (extension == null) return false;

    final root = Directory(
      '${(await _temporaryDirectory()).path}${Platform.pathSeparator}safra-attachment-previews',
    );
    await root.create(recursive: true);
    await _removeOldPreviews(root);

    final directory = await Directory(
      '${root.path}${Platform.pathSeparator}${const Uuid().v4()}',
    ).create();
    final filename = _safeFilename(attachment.filename, extension);
    final path = '${directory.path}${Platform.pathSeparator}$filename';
    try {
      await File(path).writeAsBytes(bytes, flush: true);
      final opened = await _launch(path, mimeType);
      if (!opened) await directory.delete(recursive: true);
      // A native viewer may keep reading after its launch call returns.
      // Successful previews remain in app cache until the next stale cleanup.
      return opened;
    } catch (_) {
      if (await directory.exists()) await directory.delete(recursive: true);
      rethrow;
    }
  }

  static String _safeFilename(String name, String extension) {
    final leaf = name.split(RegExp(r'[/\\]')).last;
    final stem = leaf.replaceFirst(RegExp(r'\.[^.]*$'), '');
    final safe = stem.replaceAll(RegExp(r'[^a-zA-Z0-9 _-]'), '_').trim();
    final short = safe.isEmpty
        ? 'attachment'
        : safe.substring(0, safe.length > 72 ? 72 : safe.length);
    return '$short$extension';
  }

  static Future<void> _removeOldPreviews(Directory root) async {
    final cutoff = DateTime.now().subtract(const Duration(days: 1));
    await for (final entry in root.list(followLinks: false)) {
      if (entry is! Directory) continue;
      final modified = await entry.stat();
      if (modified.modified.isBefore(cutoff)) {
        try {
          await entry.delete(recursive: true);
        } on FileSystemException {
          // A viewer may still hold the file. Retry on a later preview.
        }
      }
    }
  }

  static Future<bool> _openWithNativeApp(String path, String mimeType) async {
    final result = await OpenFilex.open(path, type: mimeType);
    return result.type == ResultType.done;
  }
}
