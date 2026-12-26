import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/registration_models.dart';
import 'package:mobile/features/booking_form/dynamic_answers.dart';
import 'package:mobile/features/companions/participant_draft.dart';
import 'package:mobile/features/trip_location/location_sharing.dart';
import 'package:mobile/features/trip_location/traveler_map.dart';
import 'package:mobile/providers/api_providers.dart';
import 'package:mobile/l10n/app_localizations.dart';

void main() {
  Widget app(Widget child) => ProviderScope(
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );

  testWidgets('map only shows fresh fixes, and clears when paused', (
    tester,
  ) async {
    final dio = Dio();
    var waiting = false;
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.resolve(
            Response(
              requestOptions: request,
              data: <String, dynamic>{
                'server_now': '2026-01-01T10:00:00Z',
                'ends_at': '2026-01-01T11:00:00Z',
                'items': [
                  for (final fresh in [true, false])
                    {
                      'id': fresh.toString(),
                      'name': fresh ? 'Traveler A' : 'Traveler B',
                      'phone': '0555000000',
                      'awaiting_fix': waiting && fresh,
                      'fix': waiting
                          ? null
                          : {
                              'latitude': 36.75,
                              'longitude': 3.06,
                              'accuracy': 7,
                              'updated_at': fresh
                                  ? '2026-01-01T10:00:00Z'
                                  : '2026-01-01T09:55:00Z',
                            },
                    },
                ],
              },
            ),
          );
        },
      ),
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 900);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [dioProvider.overrideWithValue(dio)],
        child: MaterialApp(
          home: TravelerMap(tripId: 'trip', tileProvider: _Tiles()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers,
      hasLength(1),
    );
    expect(find.text('Traveler A'), findsOneWidget);
    expect(find.text('Traveler B'), findsOneWidget);
    waiting = true;
    await tester.pump(const Duration(seconds: 15));
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsNothing);
    expect(find.text('Waiting for a location'), findsOneWidget);
    waiting = false;
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsOneWidget);
    // Android enters inactive while frames are still enabled, before pausing.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.byType(FlutterMap), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.byType(FlutterMap), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('location is never selected by default and can be unchecked', (
    tester,
  ) async {
    final draft = ParticipantDraft(fullName: 'Test');
    final field = RegistrationFormField.fromJson({
      'id': 'location',
      'field_key': locationOptInKey,
      'label': 'Unknown',
      'form_version_id': 'version',
      'field_type': 'single_choice',
      'options_json': ['yes'],
      'answer_scope': 'booking',
      'is_required': false,
    });
    await tester.pumpWidget(
      app(DynamicAnswers(tripId: 'trip', fields: [field], draft: draft)),
    );
    await tester.pumpAndSettle();
    expect(answerPayload([field], draft), isEmpty);
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(answerPayload([field], draft).single['value'], 'yes');
    await tester.tap(find.byType(Checkbox));
    await tester.pumpAndSettle();
    expect(answerPayload([field], draft), isEmpty);
  });

  testWidgets(
    'permission denial does not start sharing, and the ticket reflects a native stop',
    (tester) async {
      const channel = MethodChannel('com.safra.app/trip_location');
      final messenger = tester.binding.defaultBinaryMessenger;
      String? active;
      bool uploaded = false;
      final calls = <String>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call.method);
        if (call.method == 'prepare') return 'permission';
        if (call.method == 'active') return active;
        if (call.method == 'hasRecentUpload') return uploaded;
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      await tester.pumpWidget(
        app(const LocationSharing(reservationId: 'ticket')),
      );
      await tester.pumpAndSettle();
      expect(calls, ['active']);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      expect(calls, isNot(contains('start')));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      active = 'ticket';
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Stop sharing'), findsOneWidget);
      expect(find.text('Finding a fresh location…'), findsOneWidget);
      uploaded = true;
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Location sharing is on'), findsOneWidget);
      active = null;
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      expect(find.text('Stop sharing'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

class _Tiles extends TileProvider {
  final image = MemoryImage(
    base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
    ),
  );
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      image;
}
