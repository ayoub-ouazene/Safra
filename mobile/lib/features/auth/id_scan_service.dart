import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
// idlens 0.4.6 exposes only Sudan-specific high-level extraction. Safra uses
// its bundled OCR, crop and country-neutral MRZ parser directly for Algeria.
// Keep the dependency pinned until these APIs are exported upstream.
// ignore: implementation_imports
import 'package:idlens/src/data/image/image_ops.dart';
// ignore: implementation_imports
import 'package:idlens/src/data/mrz/mrz_reader.dart';
// ignore: implementation_imports
import 'package:idlens/src/data/ocr/ocr_engine.dart';
// ignore: implementation_imports
import 'package:idlens/src/data/ocr/paddle/paddle_ocr_engine.dart';
// ignore: implementation_imports
import 'package:idlens/src/domain/document_kind.dart';
// ignore: implementation_imports
import 'package:idlens/src/domain/mrz_data.dart';

import 'id_scan_result.dart';

class IdScanFailure implements Exception {
  const IdScanFailure(this.reason);
  final IdScanFailureReason reason;
}

enum IdScanFailureReason {
  unreadable,
  notAlgerianId,
  expired,
  invalidBirthDate,
}

/// The OCR models are bundled with the app. Only the selected registration
/// fields are returned; neither a photo nor an identification number is sent
/// to Safra's API. The caller owns and deletes the temporary camera files.
class IdScanService {
  // Paddle's model sessions have no public close method. Reusing one engine
  // avoids loading a fresh pair of native sessions on every scan screen.
  static final PaddleOcrEngine _sharedArabic = PaddleOcrEngine();

  IdScanService()
    : _arabic = _sharedArabic,
      _latin = OcrEngine(),
      _images = ImageOps();

  final PaddleOcrEngine _arabic;
  final OcrEngine _latin;
  final ImageOps _images;

  Future<IdScanResult> read({
    required String frontPath,
    required String backPath,
    required double previewAspect,
  }) async {
    // The guide shows an 86%-width ID-1 card. Map that rectangle from the
    // preview to each photo before OCR so background text cannot be mistaken
    // for card text and the MRZ has more usable pixels.
    final top = (1 - 0.86 * previewAspect / 1.586) / 2;
    String? frontCrop;
    String? backCrop;
    try {
      frontCrop = await _images.crop(
        frontPath,
        left: 0.07,
        right: 0.93,
        top: top,
        bottom: 1 - top,
        portrait: true,
        viewAspect: previewAspect,
        minWidth: 1600,
        label: 'safra_id_front',
      );
      backCrop = await _images.crop(
        backPath,
        left: 0.07,
        right: 0.93,
        top: top,
        bottom: 1 - top,
        portrait: true,
        viewAspect: previewAspect,
        minWidth: 1600,
        label: 'safra_id_back',
      );
      return await _readCrops(frontCrop, backCrop);
    } finally {
      for (final path in [frontCrop, backCrop]) {
        if (path != null) {
          try {
            await File(path).delete();
          } catch (_) {
            /* Temporary cache. */
          }
        }
      }
    }
  }

  Future<IdScanResult> _readCrops(String frontPath, String backPath) async {
    final front = await _arabic.recognize(frontPath);
    final mrz = (await MrzReader(_latin, _images).read(
      backPath,
      DocumentKind
          .sudanId, // TD1-sized card; the parser itself is country neutral.
    )).data;
    if (mrz == null || mrz.format != MrzFormat.td1 || !mrz.isVerified) {
      throw const IdScanFailure(IdScanFailureReason.unreadable);
    }
    if (mrz.issuingCountry != 'DZA' || !mrz.documentCode.startsWith('I')) {
      throw const IdScanFailure(IdScanFailureReason.notAlgerianId);
    }
    final birth = DateTime.tryParse(mrz.dateOfBirth);
    final expiry = DateTime.tryParse(mrz.expiryDate);
    if (birth == null ||
        expiry == null ||
        !_isExactDate(mrz.dateOfBirth, birth) ||
        !_isExactDate(mrz.expiryDate, expiry) ||
        birth.isAfter(DateTime.now())) {
      throw const IdScanFailure(IdScanFailureReason.invalidBirthDate);
    }
    final today = DateTime.now();
    if (DateTime(
      expiry.year,
      expiry.month,
      expiry.day,
    ).isBefore(DateTime(today.year, today.month, today.day))) {
      throw const IdScanFailure(IdScanFailureReason.expired);
    }
    final firstLatin = _cleanLatin(mrz.givenNames);
    final lastLatin = _cleanLatin(mrz.surname);
    final firstArabic = _arabicName(front.text, surname: false);
    final lastArabic = _arabicName(front.text, surname: true);
    if (firstLatin.isEmpty ||
        lastLatin.isEmpty ||
        firstArabic == null ||
        lastArabic == null) {
      throw const IdScanFailure(IdScanFailureReason.unreadable);
    }

    return IdScanResult(
      firstNameLatin: firstLatin,
      lastNameLatin: lastLatin,
      firstNameArabic: firstArabic,
      lastNameArabic: lastArabic,
      dateOfBirth: birth,
      expiryDate: expiry,
      residenceWilayaCode: await _residenceWilaya(front.text),
    );
  }

  Future<void> dispose() => _latin.dispose();

  static String _cleanLatin(String value) =>
      value.replaceAll('<', ' ').replaceAll(RegExp(r'\s+'), ' ').trim();

  static bool _isExactDate(String source, DateTime date) =>
      source ==
      '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';

  static final _arabicLetters = RegExp(r'[\u0621-\u064A]');
  static final _surnameLabel = RegExp(r'(?:اللقب|اسم العائلة|إسم العائلة)');
  static final _givenLabel = RegExp(r'(?:الاسم|الإسم|الأسماء)');
  static final _otherLabel = RegExp(
    r'(?:تاريخ|الميلاد|الولادة|الجنس|الجنسية|العنوان|الإقامة|الرقم|الصلاحية)',
  );

  static String? _arabicName(String text, {required bool surname}) {
    final lines = text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    final label = surname ? _surnameLabel : _givenLabel;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final match = label.firstMatch(line);
      if (match == null) continue;
      for (final candidate in [
        line.substring(match.end).trim(),
        line.substring(0, match.start).trim(),
        if (i + 1 < lines.length) lines[i + 1],
      ]) {
        final cleaned = candidate
            .replaceAll(RegExp(r'[^\u0621-\u064A\s-]'), ' ')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (cleaned.isNotEmpty &&
            _arabicLetters.hasMatch(cleaned) &&
            !_surnameLabel.hasMatch(cleaned) &&
            !_givenLabel.hasMatch(cleaned) &&
            !_otherLabel.hasMatch(cleaned)) {
          return cleaned;
        }
      }
    }
    return null;
  }

  /// Birthplace and issuing authority must never be mistaken for residence.
  /// A wilaya is used only when the card explicitly labels a current address.
  static Future<String?> _residenceWilaya(String text) async {
    final address = RegExp(
      r'^\s*(?:العنوان|محل الإقامة|الإقامة)\s*[:：]?\s*([^\n]+)',
      multiLine: true,
    ).firstMatch(text)?.group(1);
    if (address == null) return null;
    final data = jsonDecode(
      await rootBundle.loadString('assets/data/wilayas.json'),
    ) as Map<String, dynamic>;
    for (final item in data['wilayas'] as List<dynamic>) {
      final wilaya = item as Map<String, dynamic>;
      final name = (wilaya['nameAr'] as String?)?.trim();
      if (name != null && name.isNotEmpty && address.contains(name)) {
        return wilaya['code'] as String;
      }
    }
    return null;
  }
}
