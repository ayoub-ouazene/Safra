import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/agency/agency_models.dart';
import 'package:mobile/features/agency/agency_provider.dart';
import 'package:mobile/features/agency/agency_repository.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';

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

class _Repo extends Fake implements AgencyRepository {
  int calls = 0;
  AgencyTripCover? cover;
  String status = 'cancellation_requested';
  @override
  Future<AgencyTripCover?> fetchCover(String tripId) async => cover;
  @override
  Future<AgencyImageUpload> uploadTripImage(
    String tripId,
    Uint8List bytes,
    String filename,
    String mimeType, {
    bool isCover = false,
    String? replaceCoverId,
    ProgressCallback? onSendProgress,
  }) async {
    expect(replaceCoverId, cover?.fileId);
    calls++;
    cover = AgencyTripCover('file$calls', 'https://example.invalid/$calls');
    return AgencyImageUpload(
      fileId: cover!.fileId,
      url: cover!.url,
      publicId: 'image',
      purpose: 'trip_image',
      mimeType: mimeType,
      sizeBytes: bytes.length,
      visibility: 'public',
    );
  }

  @override
  Future<AgencyReservation> fetchReservation(String id) async =>
      AgencyReservation(
        id: id,
        referenceCode: 'Ref',
        status: status,
        seatCount: 2,
        submittedAt: DateTime(2026),
        tripId: 'trip',
      );
  @override
  Future<AgencyReservation> decideReservation(
    String id,
    String decision, {
    String? reason,
  }) async {
    expect(decision, 'approve_cancellation');
    calls++;
    status = 'cancelled_by_traveler';
    return fetchReservation(id);
  }
}

void main() {
  testWidgets(
    'changing or removing a selection does not upload; success renders one saved cover',
    (tester) async {
      final old = FilePickerPlatform.instance;
      FilePickerPlatform.instance = _Picker();
      addTearDown(() => FilePickerPlatform.instance = old);
      final repo = _Repo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [agencyRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(home: AgencyMediaPage(tripId: 'trip')),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String label) async {
        await tester.ensureVisible(find.text(label));
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await tap('Choose image');
      expect(find.byType(Image), findsOneWidget);
      await tap('Choose a different image');
      expect(find.byType(Image), findsOneWidget);
      await tap('Remove selection');
      expect(find.byType(Image), findsNothing);
      expect(repo.calls, 0);
      await tap('Choose image');
      await tap('Upload cover');
      expect(repo.calls, 1);
      expect(find.byType(Image), findsOneWidget);
      await tap('Choose a different image');
      await tap('Replace cover');
      expect(repo.calls, 2);
      expect(find.byType(Image), findsOneWidget);
    },
  );
  testWidgets(
    'owner can cancel the dialog or approve both seats exactly once',
    (tester) async {
      final repo = _Repo();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [agencyRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: AgencyReservationDetailPage(reservationId: 'r'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve cancellation'));
      await tester.pumpAndSettle();
      expect(find.textContaining('2 reserved seat'), findsOneWidget);
      await tester.tap(find.text('Keep reservation'));
      await tester.pumpAndSettle();
      expect(repo.calls, 0);
      await tester.tap(find.text('Approve cancellation'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Approve'));
      await tester.pumpAndSettle();
      expect(repo.calls, 1);
      expect(find.text('Approve cancellation'), findsNothing);
    },
  );
}
