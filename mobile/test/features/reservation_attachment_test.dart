import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/registration_models.dart';
import 'package:mobile/data/models/reservation_models.dart';
import 'package:mobile/data/repositories/files_repository.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/features/agency/agency_models.dart';
import 'package:mobile/features/agency/agency_provider.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/features/agency/presentation/attachment_opener.dart';
import 'package:mobile/features/booking_form/dynamic_answers.dart';
import 'package:mobile/features/companions/participant_draft.dart';
import 'package:mobile/providers/api_providers.dart';

void main() {
  test(
    'uploads bytes before completion and submits the resulting file ID',
    () async {
      final calls = <String>[];
      final bytes = Uint8List.fromList('%PDF-test'.codeUnits);
      final api = Dio(BaseOptions(headers: {'Authorization': 'Bearer test'}));
      api.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            calls.add(request.path);
            final body = switch (request.path) {
              '/files/presign-upload' => {
                'upload_url': 'https://storage.example/upload',
                'public_id': 'safra/document.pdf',
                'signature': 'signed',
                'timestamp': 123,
                'api_key': 'public-key',
                'cloud_name': 'fixture',
                'resource_type': 'raw',
                'delivery_type': 'authenticated',
                'folder': 'safra',
                'max_file_size_bytes': 10485760,
              },
              '/files/complete-upload' => {
                'file_id': 'file-id',
                'purpose': 'reservation_upload',
                'visibility': 'private',
              },
              '/files/file-id/access' => {
                'url': 'https://storage.example/download',
              },
              _ => throw StateError('Unexpected API call'),
            };
            if (request.method == 'POST') {
              expect(request.data['trip_id'], 'trip');
              expect(request.data['field_id'], 'field');
              expect(request.data['size_bytes'], bytes.length);
              expect(request.data['prevent_overwrite'], isTrue);
            }
            handler.resolve(Response(requestOptions: request, data: body));
          },
        ),
      );
      var failUpload = false;
      Dio storage() {
        final client = Dio();
        client.interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              calls.add(request.uri.path);
              expect(request.headers.containsKey('Authorization'), isFalse);
              if (request.uri.path == '/upload') {
                final form = request.data as FormData;
                final fields = Map.fromEntries(form.fields);
                expect(fields['type'], 'authenticated');
                expect(fields['overwrite'], 'false');
                expect(form.files.single.value.filename, 'document.pdf');
                expect(form.files.single.value.length, bytes.length);
                if (failUpload) {
                  handler.reject(DioException(requestOptions: request));
                  return;
                }
              }
              handler.resolve(Response(requestOptions: request, data: bytes));
            },
          ),
        );
        return client;
      }

      final repository = FilesRepository(api, storageClient: storage);
      Future<String> upload() async => (await repository.uploadReservationFile(
        filename: 'document.pdf',
        mimeType: 'application/pdf',
        bytes: bytes,
        idempotencyKey: 'key',
        tripId: 'trip',
        fieldId: 'field',
      )).fileId;
      const field = RegistrationFormField(
        id: 'field',
        formVersionId: 'v1',
        label: 'Document',
        fieldType: 'file',
        answerScope: 'booking',
        isRequired: true,
      );
      expect(validateAnswer(field, null, []), isNotNull);
      final draft = ParticipantDraft(
        fullName: '',
        fileIdsByField: {
          'field': [await upload()],
        },
      );
      expect(answerPayload([field], draft).single['file_ids'], ['file-id']);
      expect(await repository.downloadAttachment('file-id'), bytes);
      expect(calls, [
        '/files/presign-upload',
        '/upload',
        '/files/complete-upload',
        '/files/file-id/access',
        '/download',
      ]);
      calls.clear();
      failUpload = true;
      await expectLater(upload(), throwsA(isA<DioException>()));
      expect(calls, ['/files/presign-upload', '/upload']);
      api.close();
    },
  );

  test(
    'refreshes an expired signed link without forwarding the API token',
    () async {
      var accessRequests = 0;
      var storageRequests = 0;
      final api = Dio(BaseOptions(headers: {'Authorization': 'Bearer test'}));
      api.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            accessRequests++;
            expect(request.path, '/files/file-id/access');
            handler.resolve(
              Response(
                requestOptions: request,
                data: {'url': 'https://storage.example/$accessRequests'},
              ),
            );
          },
        ),
      );
      Dio storage() {
        final client = Dio();
        client.interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) {
              storageRequests++;
              expect(request.headers.containsKey('Authorization'), isFalse);
              if (storageRequests == 1) {
                handler.reject(
                  DioException(
                    requestOptions: request,
                    response: Response(
                      requestOptions: request,
                      statusCode: 403,
                    ),
                  ),
                );
              } else {
                handler.resolve(
                  Response(requestOptions: request, data: <int>[1, 2, 3]),
                );
              }
            },
          ),
        );
        return client;
      }

      final bytes = await FilesRepository(
        api,
        storageClient: storage,
      ).downloadAttachment('file-id');
      expect(bytes, [1, 2, 3]);
      expect(accessRequests, 2);
      expect(storageRequests, 2);
      api.close();
    },
  );

  test(
    'native preview uses a safe app cache name and removes failed opens',
    () async {
      final temp = await Directory.systemTemp.createTemp('safra-preview-test-');
      addTearDown(() async => temp.delete(recursive: true));
      String? openedPath;
      final opener = AttachmentOpener(
        temporaryDirectory: () async => temp,
        launch: (path, mimeType) async {
          openedPath = path;
          expect(mimeType, 'application/pdf');
          expect(await File(path).readAsBytes(), [1, 2, 3]);
          return true;
        },
      );
      const attachment = AnswerAttachment(
        'file-id',
        '../unsafe\\name.exe',
        'application/pdf',
        3,
      );
      expect(
        await opener.open(attachment, Uint8List.fromList([1, 2, 3])),
        isTrue,
      );
      expect(openedPath, isNotNull);
      expect(openedPath, endsWith('name.pdf'));
      expect(openedPath, contains('safra-attachment-previews'));

      final failure = AttachmentOpener(
        temporaryDirectory: () async => temp,
        launch: (path, mimeType) async {
          openedPath = path;
          return false;
        },
      );
      expect(await failure.open(attachment, Uint8List.fromList([4])), isFalse);
      expect(await File(openedPath!).exists(), isFalse);
      expect(
        AttachmentOpener.canOpenNatively('application/octet-stream'),
        isFalse,
      );
      expect(AttachmentOpener.canOpenNatively('application/pdf'), isTrue);
    },
  );

  testWidgets('PDF card opens directly while Download stays separate', (
    tester,
  ) async {
    final repository = _StubFilesRepository();
    final opener = _StubAttachmentOpener();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agencyReservationProvider('r')
              .overrideWith((ref) async => _reservation('application/pdf')),
          filesRepositoryProvider.overrideWithValue(repository),
          attachmentOpenerProvider.overrideWithValue(opener),
        ],
        child: const MaterialApp(
          home: AgencyReservationDetailPage(reservationId: 'r'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Download attachment'), findsOneWidget);
    expect(find.text('Tap to open'), findsOneWidget);
    await tester.tap(find.text('travel.pdf'));
    await tester.pumpAndSettle();
    expect(opener.launches, 1);
    expect(repository.downloads, 1);
    expect(find.text('Original document question'), findsOneWidget);
    expect(find.byTooltip('Download attachment'), findsOneWidget);
  });

  testWidgets('image preview zooms and returns to reservation details', (
    tester,
  ) async {
    final repository = _StubFilesRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agencyReservationProvider('r')
              .overrideWith((ref) async => _reservation('image/png')),
          filesRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: AgencyReservationDetailPage(reservationId: 'r'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('travel.png'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Original document question'), findsOneWidget);
  });

  testWidgets('unsupported and missing attachments show useful feedback', (
    tester,
  ) async {
    final repository = _StubFilesRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agencyReservationProvider('r').overrideWith(
            (ref) async => _reservation('application/octet-stream'),
          ),
          filesRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: AgencyReservationDetailPage(reservationId: 'r'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('travel.pdf'));
    await tester.pump();
    expect(find.textContaining('Use Download instead'), findsOneWidget);
    expect(repository.downloads, 0);

    repository.error = const ApiException('Missing', 404);
    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('missing'),
        overrides: [
          agencyReservationProvider('r')
              .overrideWith((ref) async => _reservation('application/pdf')),
          filesRepositoryProvider.overrideWithValue(repository),
        ],
        child: const MaterialApp(
          home: AgencyReservationDetailPage(reservationId: 'r'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('travel.pdf'));
    await tester.pump();
    expect(find.textContaining('no longer available'), findsOneWidget);
    expect(find.byTooltip('Download attachment'), findsOneWidget);
  });

  testWidgets('loading blocks repeated attachment taps', (tester) async {
    final repository = _StubFilesRepository();
    final pending = Completer<Uint8List>();
    repository.pending = pending.future;
    final opener = _StubAttachmentOpener();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agencyReservationProvider('r')
              .overrideWith((ref) async => _reservation('application/pdf')),
          filesRepositoryProvider.overrideWithValue(repository),
          attachmentOpenerProvider.overrideWithValue(opener),
        ],
        child: const MaterialApp(
          home: AgencyReservationDetailPage(reservationId: 'r'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('travel.pdf'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.text('travel.pdf'));
    expect(repository.downloads, 1);
    pending.complete(Uint8List.fromList([1, 2, 3]));
    await tester.pumpAndSettle();
    expect(opener.launches, 1);
  });

  testWidgets('French attachment actions keep the original filename', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agencyReservationProvider('r').overrideWith(
            (ref) async => _reservation('application/pdf'),
          ),
        ],
        child: const MaterialApp(
          locale: Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: AgencyReservationDetailPage(reservationId: 'r'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('travel.pdf'), findsOneWidget);
    expect(find.text('Appuyez pour ouvrir'), findsOneWidget);
    expect(find.byTooltip('Télécharger la pièce jointe'), findsOneWidget);
  });
}

class _StubFilesRepository extends FilesRepository {
  _StubFilesRepository() : super(Dio());

  int downloads = 0;
  Object? error;
  Future<Uint8List>? pending;

  @override
  Future<Uint8List> downloadAttachment(String fileId) async {
    downloads++;
    if (error != null) throw error!;
    if (pending != null) return pending!;
    return Uint8List.fromList([1, 2, 3]);
  }
}

class _StubAttachmentOpener extends AttachmentOpener {
  int launches = 0;

  @override
  Future<bool> open(AnswerAttachment attachment, Uint8List bytes) async {
    launches++;
    return true;
  }
}

AgencyReservation _reservation(String mimeType) =>
    AgencyReservation.fromDetailJson({
      'id': 'r',
      'reference_code': 'REF',
      'status': 'confirmed',
      'seat_count': 1,
      'submitted_at': '2026-12-01T12:00:00Z',
      'trip': {'id': 't', 'title': 'Expedition'},
      'form': {
        'fields': [
          {'id': 'q', 'label': 'Original document question'},
        ],
      },
      'answers': [
        {
          'field_id': 'q',
          'file_ids': ['f'],
          'files': [
            {
              'id': 'f',
              'filename': mimeType == 'image/png' ? 'travel.png' : 'travel.pdf',
              'mime_type': mimeType,
              'size_bytes': 3,
            },
          ],
        },
      ],
    });
