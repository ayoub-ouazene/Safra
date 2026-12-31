import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart' show FormData;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/network/api_config.dart';
import 'package:mobile/core/network/connectivity_service.dart';
import 'package:mobile/core/storage/local_cache_database.dart';
import 'package:mobile/core/storage/offline_cache_service.dart';
import 'package:mobile/core/theme/safra_theme.dart';
import 'package:mobile/core/widgets/public_trip_cover.dart';
import 'package:mobile/features/agency/agency_provider.dart';
import 'package:mobile/features/agency/agency_repository.dart';
import 'package:mobile/features/agency/presentation/agency_design.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/features/agency/presentation/agency_published_trip_page.dart';
import 'package:mobile/features/trip_details/location_picker.dart';
import 'package:mobile/data/repositories/geocoding_repository.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/providers/notification_providers.dart';

import '../../support/session_backend.dart';
import '../../support/test_cover_picker.dart';

void main() {
  testWidgets('deleting a draft requires confirmation and refreshes the list', (tester) async {
    final api = _ExpeditionApi();
    final router = await _open(tester, api);
    await _tap(tester, 'Delete trip');
    await _tap(tester, 'Keep trip');
    expect(api.count('DELETE', '/agency/trips/draft'), 0);
    await _tap(tester, 'Delete trip');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete trip'));
    await tester.pumpAndSettle();
    expect(api.count('DELETE', '/agency/trips/draft'), 1);
    expect(router.routeInformationProvider.value.uri.path, '/agency/trips');
    expect(find.text('Desert circuit'), findsNothing);
  });

  testWidgets('past trip opens an independent draft with unset dates', (
    tester,
  ) async {
    final api = _ExpeditionApi(status: 'completed', publicationReady: true);
    api.trip!.addAll({
      'starts_at': '2020-01-01T08:00:00Z',
      'ends_at': '2020-01-02T08:00:00Z',
    });
    await _open(tester, api);
    await _tap(tester, 'Use as template');
    expect(tester.widget<AgencyTripManagementPage>(find.byType(AgencyTripManagementPage)).tripId, 'copy');
    expect(find.text('Dates not set'), findsOneWidget);
    expect(_publishButton(tester).onPressed, isNull);
    expect(api.trip!['status'], 'completed');
    expect(api.count('POST', '/agency/trips/draft/template'), 1);
  });

  testWidgets('published editor clears departure and keeps destination', (
    tester,
  ) async {
    final api = _ExpeditionApi(status: 'published');
    api.trip!.addAll({
      'departure_latitude': 36.75,
      'departure_longitude': 3.06,
      'destination_latitude': 27.87,
      'destination_longitude': -0.29,
    });
    await _open(
      tester,
      api,
      initialLocation: '/agency/trips/draft/published-details',
    );
    final departure = find.byKey(const ValueKey('departure-pin'));
    final destination = find.byKey(const ValueKey('destination-pin'));
    await tester.ensureVisible(departure);
    expect(
      tester.widget<TripLocationPinField>(destination).point!.longitude,
      -.29,
    );
    final edit = find.descendant(
      of: departure,
      matching: find.text('Edit pin'),
    );
    await tester.tap(edit);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final picker = tester.widget<LocationPicker>(find.byType(LocationPicker));
    expect(picker.point!.latitude, 36.75);
    Navigator.of(tester.element(find.byType(LocationPicker))).pop();
    await tester.pumpAndSettle();
    expect(
      tester.widget<TripLocationPinField>(departure).point!.latitude,
      36.75,
    );
    await tester.tap(
      find.descendant(of: departure, matching: find.text('Remove pin')),
    );
    await _tap(tester, 'Review changes');
    expect(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.textContaining('No pin'),
      ),
      findsOneWidget,
    );
    await _tapDialogSave(tester);
    expect(api.publishedPatches, [
      {
        'departure_latitude': null,
        'departure_longitude': null,
        'expected_revision': 'revision-1',
      },
    ]);
  });

  testWidgets('published route updates remain independent after a manual edit', (tester) async {
    final api = _ExpeditionApi(status: 'published');
    api.trip!.addAll({'departure_latitude': 36.75, 'departure_longitude': 3.06,
      'destination_latitude': 27.87, 'destination_longitude': -.29});
    await _open(tester, api, initialLocation: '/agency/trips/draft/published-details');
    final departure = find.byKey(const ValueKey('departure-pin'));
    final destination = find.byKey(const ValueKey('destination-pin'));
    final destCity = find.byKey(const ValueKey('destination_city'));
    await tester.enterText(destCity, 'Reggane');
    await tester.pump();
    expect(tester.widget<TripLocationPinField>(destination).needsReview, isTrue);
    expect(tester.widget<TripLocationPinField>(destination).point, isNull);
    expect(tester.widget<TripLocationPinField>(departure).point!.longitude, 3.06);
    final edit = find.descendant(of: departure, matching: find.text('Edit pin'));
    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(LocationPicker))).pop(
      const MapPlace((latitude: 35.37, longitude: 1.32), 'Gare de Tiaret', city: 'Tiaret', wilayaCode: '14'));
    await tester.pumpAndSettle();
    expect(find.text('Tiaret'), findsWidgets);
    expect(find.text('Gare de Tiaret'), findsOneWidget);
    await _tap(tester, 'Review changes');
    expect(api.publishedPatches, isEmpty);
    await _tapDialogSave(tester);
    expect(api.publishedPatches.single, {
      'departure_latitude': 35.37, 'departure_longitude': 1.32,
      'departure_wilaya_code':'14', 'departure_city':'Tiaret', 'departure_location':'Gare de Tiaret',
      'destination_city':'Reggane', 'destination_latitude':null, 'destination_longitude':null,
      'expected_revision':'revision-1',
    });
  });

  testWidgets(
    'public listing preview shows actions only for a pinned endpoint',
    (tester) async {
      final api = _ExpeditionApi();
      api.trip!.addAll({
        'destination_latitude': 27.87,
        'destination_longitude': -.29,
      });
      await _open(tester, api, initialLocation: '/agency/trips/draft/preview');
      expect(find.text('View on map'), findsOneWidget);
      expect(find.text('Get directions'), findsOneWidget);
      expect(find.textContaining('Station'), findsOneWidget);
      expect(api.count('GET', '/trips/draft'), 0);
    },
  );

  testWidgets(
    'published details are prefilled and confirmed once using a partial patch',
    (tester) async {
      final api = _ExpeditionApi(
        status: 'published',
        verificationStatus: 'verified',
      );
      final router = await _open(tester, api);
      await _tap(tester, 'Edit trip details');
      expect(find.byType(AgencyPublishedTripPage), findsOneWidget);
      expect(find.text('Desert circuit'), findsOneWidget);
      expect(find.byType(TextFormField), findsNWidgets(6));
      expect(find.byType(DropdownButtonFormField<String>), findsNWidgets(2));
      expect(find.text('Price (DZD)'), findsNothing);
      expect(find.text('Capacity'), findsNothing);
      await _tap(tester, 'Review changes');
      expect(find.text('There are no changes to save.'), findsOneWidget);
      final meeting = find.byKey(const ValueKey('departure_location'));
      await tester.enterText(meeting, ' ');
      await _tap(tester, 'Review changes');
      expect(find.text('Enter a value.'), findsOneWidget);
      await tester.enterText(meeting, ' Gate 4 ');
      await _tap(tester, 'Review changes');
      expect(find.textContaining('After: Gate 4'), findsOneWidget);
      expect(find.textContaining('notify affected travelers'), findsOneWidget);
      expect(api.publishedPatches, isEmpty);
      await _tap(tester, 'Cancel');
      expect(api.publishedPatches, isEmpty);
      await _tap(tester, 'Review changes');
      final pending = Completer<void>();
      api.publishedPatchGate = pending.future;
      await tester.tap(find.text('Save changes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(api.publishedPatches, [
        {'departure_location': 'Gate 4', 'expected_revision': 'revision-1'},
      ]);
      expect(
        tester
            .widget<FilledButton>(
              find.descendant(
                of: find.byType(Form),
                matching: find.byType(FilledButton),
              ),
            )
            .onPressed,
        isNull,
      );
      pending.complete();
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/agency/trips/draft',
      );
      expect(find.textContaining('Gate 4'), findsNothing);
      expect(find.text('Participant management'), findsOneWidget);
      expect(api.trip!['departure_location'], 'Gate 4');
      expect(api.publishedPatches, hasLength(1));
      expect(api.count('PATCH', '/agency/trips/draft'), 0);
    },
  );

  testWidgets(
    'server failure retains input and a revision conflict requires reload',
    (tester) async {
      final api = _ExpeditionApi(status: 'published');
      await _open(
        tester,
        api,
        initialLocation: '/agency/trips/draft/published-details',
      );
      await tester.enterText(
        find.byKey(const ValueKey('title')),
        'My unsaved title',
      );
      api.publishedError = (503, _error('UNAVAILABLE'));
      await _tap(tester, 'Review changes');
      await _tapDialogSave(tester);
      expect(
        find.text('Could not save the trip update. Try again.'),
        findsOneWidget,
      );
      expect(find.text('My unsaved title'), findsOneWidget);
      api.publishedError = (409, _error('TRIP_REVISION_CONFLICT'));
      await _tap(tester, 'Review changes');
      await _tapDialogSave(tester);
      expect(
        find.textContaining('This trip changed while you were editing.'),
        findsOneWidget,
      );
      expect(find.text('Review changes'), findsNothing);
      api.trip!['title'] = 'The current title';
      api.operationsLocked = true;
      await _tap(tester, 'Reload trip');
      expect(find.text('The current title'), findsOneWidget);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('departure_location')),
            )
            .enabled,
        isTrue,
      );
      expect(
        tester.widget<TextField>(_field('Departure meeting point')).readOnly,
        isTrue,
      );
      expect(
        tester
            .widget<OutlinedButton>(find.byKey(const ValueKey('starts_at')))
            .onPressed,
        isNull,
      );
      expect(tester.widget<TextField>(_field('Trip title')).readOnly, isFalse);
    },
  );

  testWidgets('rejects return before departure in the editor', (tester) async {
    final tomorrow = DateTime.now().add(const Duration(days: 2));
    final api = _ExpeditionApi(status: 'published');
    api.trip!['starts_at'] = tomorrow
        .add(const Duration(days: 1))
        .toUtc()
        .toIso8601String();
    api.trip!['ends_at'] = tomorrow.toUtc().toIso8601String();
    await _open(
      tester,
      api,
      initialLocation: '/agency/trips/draft/published-details',
    );
    await tester.enterText(find.byKey(const ValueKey('title')), 'New name');
    await _tap(tester, 'Review changes');
    expect(find.textContaining('Choose a future departure'), findsOneWidget);
    expect(api.publishedPatches, isEmpty);
  });

  for (final status in [
    'draft',
    'cancelled',
    'completed',
    'archived',
    'started',
  ]) {
    testWidgets('has no published editor action for $status', (tester) async {
      final api = _ExpeditionApi(status: status);
      if (status == 'started') {
        api.trip!['status'] = 'published';
        api.trip!['starts_at'] = '2000-01-01T00:00:00Z';
      }
      await _open(tester, api);
      expect(find.text('Edit trip details'), findsNothing);
      expect(api.publishedPatches, isEmpty);
    });
  }

  testWidgets('offline published management disables editing', (tester) async {
    final api = _ExpeditionApi(status: 'published');
    await _open(tester, api, connection: SafraConnection.offline);
    expect(
      tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Edit trip details'),
          )
          .onPressed,
      isNull,
    );
    expect(
      find.text('Connect to the internet to edit this trip.'),
      findsOneWidget,
    );
    expect(api.count('GET', '/agency/trips/draft/published-details'), 0);
    await _tap(tester, 'Delete trip');
    expect(find.text('Connect to the internet to delete a trip.'), findsOneWidget);
    expect(api.count('DELETE', '/agency/trips/draft'), 0);
  });

  for (final language in ['en', 'fr', 'ar']) {
    testWidgets(
      '$language published editor and confirmation fit a compact layout',
      (tester) async {
        final api = _ExpeditionApi(status: 'published');
        await _open(
          tester,
          api,
          locale: Locale(language),
          size: const Size(340, 640),
          initialLocation: '/agency/trips/draft/published-details',
        );
        final context = tester.element(find.byType(AgencyPublishedTripPage));
        final l10n = AppLocalizations.of(context)!;
        expect(
          Directionality.of(tester.element(find.byType(Form))),
          language == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        await tester.enterText(
          find.byKey(const ValueKey('title')),
          'New itinerary',
        );
        expect(find.text(l10n.publishedTripEdit), findsOneWidget);
        expect(find.text(l10n.publishedCoverChoose), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text(l10n.publishedTripReview),
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await _tap(tester, l10n.publishedTripReview);
        expect(find.text(l10n.publishedTripNotify), findsOneWidget);
        expect(tester.takeException(), isNull);
        await _tap(tester, l10n.uiCancel);
      },
    );
  }

  testWidgets(
    'readiness waits for a cover response and can recover after an error',
    (tester) async {
      final api = _ExpeditionApi(publicationReady: true);
      final firstCover = Completer<TestReply>();
      api.coverReply = firstCover.future;
      await _open(tester, api, settle: false);
      for (
        var attempt = 0;
        attempt < 10 && api.count('GET', '/agency/trips/draft/cover') == 0;
        attempt++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.text('Prepare Expedition'), findsOneWidget);
      expect(find.text('Checking…'), findsWidgets);
      expect(_publishButton(tester).onPressed, isNull);

      firstCover.complete((503, _error('TEMPORARY_UNAVAILABLE')));
      api.coverReply = null;
      await tester.pumpAndSettle();
      expect(
        find.text('Could not check publication requirements. Try again.'),
        findsOneWidget,
      );
      expect(_publishButton(tester).onPressed, isNull);
      await _tap(tester, 'Try again');
      expect(_publishButton(tester).onPressed, isNotNull);
    },
  );

  testWidgets(
    'a valid new draft opens preparation and Back returns to the trip list',
    (tester) async {
      final api = _ExpeditionApi(hasTrip: false);
      final router = await _open(tester, api, initialLocation: '/agency/trips');
      await _tap(tester, 'Create New Expedition');
      expect(find.text('New Expedition'), findsOneWidget);
      expect(find.textContaining('(1/3)'), findsNothing);
      await _tap(tester, 'Create draft');
      expect(api.count('POST', '/agency/trips'), 0);

      for (final (label, value) in [
        ('Trip title', 'Desert circuit'),
        ('Description', 'Two days in the desert'),
        ('Departure city', 'Algiers'),
        ('Departure location', 'Station'),
        ('Destination city', 'Adrar'),
        ('Destination location', 'Centre'),
        ('Capacity', '8'),
        ('Price (DZD)', '1500.50'),
      ]) {
        final field = _field(label);
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
      }
      for (final (index, code) in [(0, 'sahara'), (1, '16'), (2, '01')]) {
        tester
            .state<FormFieldState<String>>(
              find.byType(DropdownButtonFormField<String>).at(index),
            )
            .didChange(code);
        await tester.pump();
      }
      for (final label in ['Starts', 'Ends']) {
        await _tap(tester, label);
        await _tap(tester, 'OK');
      }
      for (final (endpoint, latitude, longitude) in [
        ('departure', 35.37, 1.32),
        ('destination', 27.87, -.29),
      ]) {
        final field = find.byKey(ValueKey('$endpoint-pin'));
        final select = find.descendant(
          of: field,
          matching: find.text('Select pin on map'),
        );
        await tester.ensureVisible(select);
        await tester.tap(select);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        final map = find.byType(LocationPicker);
        expect(tester.widget<LocationPicker>(map).point, isNull);
        Navigator.of(tester.element(map))
             .pop(MapPlace((latitude: latitude, longitude: longitude),
              endpoint == 'departure' ? 'Gare de Tiaret' : 'Centre',
              city: endpoint == 'departure' ? 'Tiaret' : 'Adrar',
              wilayaCode: endpoint == 'departure' ? '14' : '01'));
        await tester.pumpAndSettle();
      }
      await _tap(tester, 'Create draft');
      expect(api.count('POST', '/agency/trips'), 1);
      expect(api.trip!['departure_latitude'], 35.37);
      expect(api.trip!['destination_longitude'], -.29);
      expect(api.trip!['departure_location'], 'Gare de Tiaret');
      expect(api.trip!['departure_city'], 'Tiaret');
      expect(api.trip!['departure_wilaya_code'], '14');
      expect(api.trip!['destination_location'], 'Centre');
      expect(router.canPop(), isTrue);
      expect(find.text('Prepare Expedition'), findsOneWidget);
      expect(
        tester
            .widgetList<AgencyActionRow>(find.byType(AgencyActionRow))
            .map((w) => w.title),
        _preparationActions,
      );
      expect(find.text('Upload a public cover image'), findsOneWidget);
      expect(find.text('Publish a registration form'), findsOneWidget);
      expect(find.textContaining('Occupancy'), findsNothing);
      expect(find.textContaining('seats confirmed'), findsNothing);
      expect(api.count('GET', '/agency/trips/draft/reservations'), 0);
      expect(_publishButton(tester).onPressed, isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(AgencyTripsPage), findsOneWidget);
      expect(
        find.byType(AgencyTripEditorPage, skipOffstage: false),
        findsNothing,
      );
    },
  );

  testWidgets(
    'a cover upload returns to the same draft and enables publishing',
    (tester) async {
      installTestCoverPicker();
      final api = _ExpeditionApi()..hasPublishedForm = true;
      final router = await _open(tester, api);
      expect(_publishButton(tester).onPressed, isNull);

      await _tap(tester, 'Cover Image');
      expect(find.byType(AgencyMediaPage), findsOneWidget);
      final media = tester.widget<AgencyMediaPage>(
        find.byType(AgencyMediaPage),
      );
      expect(media.tripId, 'draft');
      expect(media.returnToPreparation, isTrue);
      await _tap(tester, 'Choose image');
      expect(find.byType(Image), findsOneWidget);
      expect(
        tester.widget<Image>(find.byType(Image)).image,
        isA<MemoryImage>(),
      );
      await _tap(tester, 'Upload cover');

      expect(
        router.routeInformationProvider.value.uri.path,
        '/agency/trips/draft',
      );
      expect(find.text('Prepare Expedition'), findsOneWidget);
      expect(_publishButton(tester).onPressed, isNotNull);
      expect(api.coverUploadFields, [
        {'purpose': 'trip_image', 'trip_id': 'draft', 'is_cover': 'true'},
      ]);
      expect(api.count('GET', '/agency/trips/draft/cover'), greaterThan(1));
      expect(api.count('POST', '/agency/trips'), 0);
      expect(
        tester
            .widgetList<AgencyActionRow>(find.byType(AgencyActionRow))
            .map((row) => row.title),
        _preparationActions,
      );
    },
  );

  testWidgets(
    'a failed replacement leaves the saved cover and supports retry',
    (tester) async {
      installTestCoverPicker();
      final api = _ExpeditionApi(publicationReady: true)..rejectCover = true;
      final original = api.cover!;
      final router = await _open(tester, api);
      await _tap(tester, 'Cover Image');
      expect(find.byType(Image), findsOneWidget);
      expect(
        tester.widget<Image>(find.byType(Image)).image,
        NetworkImage(original['url']!),
      );

      await _tap(tester, 'Choose a different image');
      await _tap(tester, 'Replace cover');
      expect(find.text('Test request failed'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(api.cover, original);
      expect(find.byType(AgencyMediaPage), findsOneWidget);
      expect(
        api.coverUploadFields.single['replace_cover_id'],
        original['file_id'],
      );
      await _tap(tester, 'Remove selection');
      expect(find.byType(Image), findsOneWidget);
      expect(
        tester.widget<Image>(find.byType(Image)).image,
        NetworkImage(original['url']!),
      );

      api.rejectCover = false;
      await _tap(tester, 'Choose a different image');
      await _tap(tester, 'Replace cover');
      expect(
        api.coverUploadFields.last['replace_cover_id'],
        original['file_id'],
      );
      expect(api.cover!['file_id'], isNot(original['file_id']));
      expect(
        router.routeInformationProvider.value.uri.path,
        '/agency/trips/draft',
      );
      expect(_publishButton(tester).onPressed, isNotNull);
      expect(api.count('POST', '/agency/trips'), 0);
    },
  );

  testWidgets(
    'progress shortcuts open all four editors and return to this draft',
    (tester) async {
      final api = _ExpeditionApi(publicationReady: true);
      final router = await _open(tester, api);
      for (final (label, childPath, screen) in [
        ('Trip information', 'edit', AgencyTripEditorPage),
        ('Cover image', 'media', AgencyMediaPage),
        ('Registration form', 'form', AgencyFormBuilderPage),
        ('Preview public listing', 'preview', AgencyExpeditionPreviewPage),
      ]) {
        final row = _progressRow(label);
        expect(row, findsOneWidget);
        expect(tester.widget<ListTile>(row).trailing, isA<Icon>());
        await tester.ensureVisible(row);
        await tester.tap(row);
        await tester.pumpAndSettle();
        expect(find.byType(screen), findsOneWidget);
        if (childPath == 'edit') {
          expect(_field('Price (DZD)'), findsOneWidget);
          expect(find.text('Manage cover image'), findsNothing);
        }
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(
          router.routeInformationProvider.value.uri.path,
          '/agency/trips/draft',
        );
      }
      expect(find.text('Reviewed'), findsOneWidget);
      expect(api.count('POST', '/agency/trips'), 0);
    },
  );

  testWidgets(
    'draft preview uses saved listing details and returns to preparation',
    (tester) async {
      final api = _ExpeditionApi();
      await _open(tester, api);
      await _tap(tester, 'Preview public listing');
      expect(
        find.text(
          'Unpublished expedition preview. Travelers cannot reserve a place yet.',
        ),
        findsOneWidget,
      );
      expect(find.text('Desert circuit'), findsOneWidget);
      expect(find.text('Guided walk'), findsOneWidget);
      expect(find.text('Request a place'), findsNothing);
      expect(api.count('GET', '/trips/draft'), 0);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Prepare Expedition'), findsOneWidget);
      expect(find.text('Reviewed'), findsOneWidget);
    },
  );

  testWidgets(
    'publishes once without preview and shows server-confirmed management',
    (tester) async {
      final api = _ExpeditionApi(publicationReady: true);
      final response = Completer<TestReply>();
      api.publishReply = response.future;
      final router = await _open(tester, api);
      final getCount = api.count('GET', '/agency/trips');
      expect(find.text('Recommended, optional'), findsOneWidget);
      expect(_publishButton(tester).onPressed, isNotNull);
      final publish = find.text('Publish trip');
      await tester.ensureVisible(publish);
      await tester.tap(publish);
      await tester.tap(publish);
      for (
        var attempt = 0;
        attempt < 10 && api.count('POST', '/agency/trips/draft/publish') == 0;
        attempt++
      ) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(api.count('POST', '/agency/trips/draft/publish'), 1);
      expect(find.text('Prepare Expedition'), findsOneWidget);
      expect(find.text('Publishing…'), findsOneWidget);

      final published = {
        ...api.trip!,
        'status': 'published',
        'published_at': '2030-01-01T08:00:00Z',
      };
      api.trip = published;
      // The first post-publication list read still has the former status.
      api.nextTrips = [
        {...published, 'status': 'draft', 'published_at': null},
      ];
      response.complete((200, published));
      await tester.pumpAndSettle();
      expect(api.count('GET', '/agency/trips'), greaterThan(getCount));
      expect(
        router.routeInformationProvider.value.uri.path,
        '/agency/trips/draft',
      );
      expect(find.text('Manage Expedition'), findsOneWidget);
      expect(find.text('Participant management'), findsOneWidget);
      expect(find.text('Expedition management'), findsOneWidget);
      expect(find.text('Participants roster'), findsOneWidget);
      expect(find.text('Broadcast Trip Announcement'), findsOneWidget);
      expect(find.text('Use as template'), findsNothing);
      expect(find.text('3 of 8 seats confirmed'), findsOneWidget);
      expect(find.text('Occupancy 38%'), findsOneWidget);
      expect(find.text('Desert circuit'), findsNothing);
      expect(
        tester.getTopLeft(find.text('3 of 8 seats confirmed')).dy,
        lessThan(tester.getTopLeft(find.text('Participant management')).dy),
      );
      expect(find.text('Cancel trip'), findsOneWidget);
    },
  );

  testWidgets('failed publication keeps the draft and lets the agency retry', (
    tester,
  ) async {
    final api = _ExpeditionApi(publicationReady: true);
    api.publishReply = Future.value((
      409,
      _error('TRIP_PUBLICATION_INCOMPLETE'),
    ));
    await _open(tester, api);
    await _tap(tester, 'Publish trip');
    expect(find.text('Prepare Expedition'), findsOneWidget);
    expect(find.text('Manage Expedition'), findsNothing);
    expect(
      find.text(
        'Check the cover image and published registration form, then try again.',
      ),
      findsOneWidget,
    );
    expect(api.count('GET', '/agency/trips/draft/cover'), 2);
    expect(api.count('GET', '/agency/trips/draft/registration-form'), 2);
    expect(_publishButton(tester).onPressed, isNotNull);
  });

  testWidgets(
    'editor exit keeps unsaved data after failure and saves the same draft',
    (tester) async {
      final api = _ExpeditionApi();
      await _open(tester, api);
      await _tap(tester, 'Trip Logistics & Inclusions');
      final title = _field('Trip title');
      await tester.enterText(title, 'Revised desert circuit');
      final services = _field('Included services');
      await tester.ensureVisible(services);
      await tester.enterText(services, 'Guided walk\nWater');
      await _tap(tester, 'Back');
      await _tap(tester, 'Continue editing');
      expect(
        tester.widget<TextField>(title).controller!.text,
        'Revised desert circuit',
      );

      api.rejectSave = true;
      await _tap(tester, 'Back');
      await _tapDialogSave(tester);
      expect(find.text('Unsaved changes'), findsNothing);
      expect(find.text('Draft saved'), findsNothing);
      expect(
        tester.widget<TextField>(title).controller!.text,
        'Revised desert circuit',
      );
      expect(api.trip!['title'], 'Desert circuit');

      api.rejectSave = false;
      await _tap(tester, 'Back');
      await _tapDialogSave(tester);
      expect(find.text('Prepare Expedition'), findsOneWidget);
      expect(api.trip!['included_services'], ['Guided walk', 'Water']);
      expect(api.trip!['price_per_person_dzd'], '1500.50');
      await _tap(tester, 'Save & exit');

      // A new provider scope loads the persisted draft from the same backend.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await _open(tester, api, initialLocation: '/agency/trips');
      await _tap(tester, 'Revised desert circuit');
      expect(find.text('Prepare Expedition'), findsOneWidget);
      expect(api.count('POST', '/agency/trips'), 0);
      expect(api.count('PATCH', '/agency/trips/draft'), 2);
    },
  );

  testWidgets(
    'form edits are guarded and publishing the form updates readiness',
    (tester) async {
      final api = _ExpeditionApi(coverReady: true);
      await _open(tester, api);
      await _tap(tester, 'Registration Form Builder');
      await _tap(tester, 'Add question field');
      await _tap(tester, 'New question');
      await tester.enterText(_field('Question label'), 'Traveler contact name');
      await _tap(tester, 'Cancel');
      expect(find.text('Unsaved changes'), findsOneWidget);
      await _tapDialogSave(tester);
      expect(find.text('Traveler contact name'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Unsaved changes'), findsOneWidget);
      await _tapDialogSave(tester);
      expect(find.text('Prepare Expedition'), findsOneWidget);
      expect(_publishButton(tester).onPressed, isNull);
      expect(
        api.count('PUT', '/agency/trips/draft/registration-form/draft'),
        1,
      );

      await _tap(tester, 'Registration Form Builder');
      expect(find.text('Traveler contact name'), findsOneWidget);
      await _tap(tester, 'Publish registration form');
      await _tap(tester, 'Back');
      expect(find.text('Prepare Expedition'), findsOneWidget);
      expect(_publishButton(tester).onPressed, isNotNull);
      expect(api.count('POST', '/agency/trips'), 0);
    },
  );

  testWidgets(
    'published management has one editor and cancellation keeps its confirmation',
    (tester) async {
      final api = _ExpeditionApi(
        status: 'published',
        publicationReady: true,
        verificationStatus: 'verified',
      );
      await _open(tester, api, initialLocation: '/agency/trips');
      await _tap(tester, 'Desert circuit');
      expect(find.text('Manage Expedition'), findsOneWidget);
      expect(find.text('Edit Trip Logistics & Inclusions'), findsNothing);
      expect(find.text('Edit trip details'), findsOneWidget);
      await _tap(tester, 'Edit trip details');
      expect(find.byType(AgencyPublishedTripPage), findsOneWidget);
      expect(find.byType(AgencyMediaPage), findsNothing);
      await _tap(tester, 'Back');
      await _tap(tester, 'Cancel trip');
      expect(find.text('Cancel trip?'), findsOneWidget);
      await _tap(tester, 'Keep trip');
      expect(api.count('POST', '/agency/trips/draft/cancel'), 0);
      await _tap(tester, 'Cancel trip');
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Cancel trip'),
        ),
      );
      await tester.pumpAndSettle();
      expect(api.count('POST', '/agency/trips/draft/cancel'), 1);
      expect(find.text('Participants roster'), findsOneWidget);
      expect(find.text('Broadcast Trip Announcement'), findsNothing);
      expect(find.text('Review participant requests'), findsNothing);
      expect(find.text('Waiting List'), findsNothing);
      expect(find.text('Registration Form Builder'), findsNothing);
      expect(find.text('Cancel trip'), findsNothing);
    },
  );

  testWidgets(
    'published cover previews, discards, retries and sends one save',
    (tester) async {
      installTestCoverPicker();
      final api = _ExpeditionApi(
        publicationReady: true,
        status: 'published',
        verificationStatus: 'verified',
      )..operationsLocked = true;
      await _open(
        tester,
        api,
        initialLocation: '/agency/trips/draft/published-details',
      );
      expect(
        tester.widget<PublicTripCover>(find.byType(PublicTripCover)).url,
        api.cover!['url'],
      );
      await _tap(tester, 'Choose cover picture');
      expect(
        find.bySemanticsLabel('Replacement cover preview'),
        findsOneWidget,
      );
      await _tap(tester, 'Discard replacement');
      expect(find.byType(PublicTripCover), findsOneWidget);
      expect(api.coverUploadFields, isEmpty);

      await _tap(tester, 'Choose cover picture');
      await _tap(tester, 'Review changes');
      expect(find.text('Replace the published cover picture.'), findsOneWidget);
      expect(find.textContaining('notify affected travelers'), findsNothing);
      await _tap(tester, 'Cancel');
      expect(api.coverUploadFields, isEmpty);
      await _tap(tester, 'Review changes');
      api.publishedCoverGate = Future.value((
        502,
        _error('FILE_UPLOAD_FAILED'),
      ));
      await _tapDialogSave(tester);
      expect(
        find.textContaining('Could not save the cover picture'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('Replacement cover preview'),
        findsOneWidget,
      );
      expect(api.cover!['file_id'], 'cover');

      final pending = Completer<TestReply?>();
      api.publishedCoverGate = pending.future;
      await _tap(tester, 'Review changes');
      await tester.tap(find.text('Save changes').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(api.coverUploadFields, hasLength(2));
      expect(find.text('Uploading cover picture…'), findsOneWidget);
      final rejectedPresses = find.widgetWithText(
        OutlinedButton,
        'Choose cover picture',
      );
      expect(tester.widget<OutlinedButton>(rejectedPresses).onPressed, isNull);
      final sent = api.coverUploadFields.last;
      expect(sent['replace_cover_id'], 'cover');
      expect(jsonDecode(sent['changes']!), {'expected_revision': 'revision-1'});
      pending.complete(null);
      await tester.pumpAndSettle();
      expect(api.coverUploadFields, hasLength(2));
      expect(api.cover!['file_id'], 'new-cover');
      expect(find.text('Manage Expedition'), findsOneWidget);
    },
  );

  for (final language in ['en', 'fr', 'ar']) {
    testWidgets(
      '$language preparation fits phone width and keeps both bottom actions accessible offline',
      (tester) async {
        final api = _ExpeditionApi(publicationReady: true);
        await _open(
          tester,
          api,
          locale: Locale(language),
          connection: SafraConnection.offline,
          size: const Size(390, 720),
        );
        final page = find.byType(AgencyTripManagementPage);
        final context = tester.element(page);
        final l10n = AppLocalizations.of(context)!;
        final rtl = language == 'ar';
        expect(
          Directionality.of(context),
          rtl ? TextDirection.rtl : TextDirection.ltr,
        );
        expect(find.text(l10n.expeditionPrepareTitle), findsOneWidget);
        final row = tester.widget<ListTile>(
          _progressRow(l10n.expeditionTripInformation),
        );
        expect(
          (row.trailing! as Icon).icon,
          rtl ? Icons.chevron_left : Icons.chevron_right,
        );
        await tester.scrollUntilVisible(
          find.text(l10n.uiPublishTrip),
          280,
          scrollable: find.byType(Scrollable).first,
        );
        expect(_publishButton(tester, l10n.uiPublishTrip).onPressed, isNull);
        expect(find.text(l10n.expeditionConnectToPublish), findsOneWidget);
        final bottomBar = tester.getRect(find.byType(AgencyBottomBar));
        final publish = find.ancestor(
          of: find.text(l10n.uiPublishTrip),
          matching: find.byWidgetPredicate((widget) => widget is FilledButton),
        );
        await tester.ensureVisible(publish);
        await tester.pumpAndSettle();
        expect(
          tester.getRect(publish).bottom,
          lessThanOrEqualTo(bottomBar.top),
        );
        final exit = find.widgetWithText(
          TextButton,
          l10n.expeditionSaveAndExit,
        );
        await tester.scrollUntilVisible(
          exit,
          120,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tester.getRect(exit).bottom, lessThanOrEqualTo(bottomBar.top));
        expect(exit.hitTestable(), findsOneWidget);
        await tester.tap(exit);
        await tester.pumpAndSettle();
        expect(find.byType(AgencyTripsPage), findsOneWidget);
        expect(api.count('POST', '/agency/trips/draft/publish'), 0);
        expect(api.backend.requests, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }
}

const _preparationActions = [
  'Cover Image',
  'Registration Form Builder',
  'Trip Logistics & Inclusions',
  'Preview public listing',
];

Finder _progressRow(String title) => find.widgetWithText(ListTile, title);

Finder _field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> _tap(WidgetTester tester, String label) async {
  final target = find.text(label).last;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _tapDialogSave(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Save changes'),
    ),
  );
  await tester.pumpAndSettle();
}

FilledButton _publishButton(
  WidgetTester tester, [
  String label = 'Publish trip',
]) => tester.widget<FilledButton>(
  find.ancestor(
    of: find.text(label),
    matching: find.byWidgetPredicate((widget) => widget is FilledButton),
  ),
);

Future<GoRouter> _open(
  WidgetTester tester,
  _ExpeditionApi api, {
  String initialLocation = '/agency/trips/draft',
  Locale locale = const Locale('en'),
  Size size = const Size(650, 2000),
  SafraConnection connection = SafraConnection.online,
  bool settle = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  const codec = StringCodec();
  final assets = {
    'assets/data/wilayas.json': codec.encodeMessage(
      '{"wilayas":[{"code":"16","name":"Algiers"},{"code":"01","name":"Adrar"},{"code":"14","name":"Tiaret"}]}',
    ),
    'assets/data/trip_categories.json': codec.encodeMessage(
      '{"categories":[{"code":"sahara"}]}',
    ),
  };
  for (final key in assets.keys) {
    rootBundle.evict(key);
  }
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMessageHandler('flutter/assets', (message) async {
    return assets[codec.decodeMessage(message)];
  });
  addTearDown(() => messenger.setMockMessageHandler('flutter/assets', null));

  final network = ConnectivityService(initialStatus: connection);
  addTearDown(network.dispose);
  OfflineCacheService? cache;
  if (connection == SafraConnection.offline) {
    final database = LocalCacheDatabase(NativeDatabase.memory());
    addTearDown(database.close);
    const account = OfflineAccount('agency-test', 'agency');
    cache = OfflineCacheService(
      database: database,
      connection: network,
      currentAccount: () => account,
      onUpdated: () {},
      onUnauthorized: () {},
    );
    addTearDown(cache.dispose);
    await tester.runAsync(() async {
      for (final (collection, scope, value) in [
        ('agency_trips', 'all', [api.trip!]),
        ('agency_form', 'draft', {...api.form, 'has_published_version': true}),
        (
          'agency_cover',
          'draft',
          {'file_id': 'cover', 'url': 'https://safra.example/cover.png'},
        ),
      ]) {
        await database.replaceScope(
          environment: ApiConfig.baseUrl,
          accountId: account.userId,
          role: account.role,
          collection: collection,
          scopeKey: scope,
          items: [
            {'value': value},
          ],
          itemId: (_) => 'snapshot',
        );
      }
    });
  }
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: '/agency/trips',
        builder: (_, _) => const AgencyTripsPage(),
      ),
      GoRoute(
        path: '/agency/trips/new',
        builder: (_, _) => const AgencyTripEditorPage(),
      ),
      GoRoute(
        path: '/agency/trips/:id',
        builder: (_, state) =>
            AgencyTripManagementPage(tripId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/agency/trips/draft/edit',
        builder: (_, _) => const AgencyTripEditorPage(tripId: 'draft'),
      ),
      GoRoute(
        path: '/agency/trips/draft/published-details',
        builder: (_, _) => const AgencyPublishedTripPage(tripId: 'draft'),
      ),
      GoRoute(
        path: '/agency/trips/draft/form',
        builder: (_, _) => const AgencyFormBuilderPage(tripId: 'draft'),
      ),
      GoRoute(
        path: '/agency/trips/draft/preview',
        builder: (_, _) => const AgencyExpeditionPreviewPage(tripId: 'draft'),
      ),
      GoRoute(
        path: '/agency/trips/draft/media',
        builder: (_, state) => AgencyMediaPage(
          tripId: 'draft',
          returnToPreparation:
              state.uri.queryParameters['from'] == 'preparation',
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        geocodingRepositoryProvider.overrideWithValue(GeocodingRepository(api.backend.client.dio)),
        connectivityServiceProvider.overrideWithValue(network),
        agencyRepositoryProvider.overrideWithValue(
          AgencyRepository(api.backend.client, cache: cache),
        ),
        notificationsProvider.overrideWith((_) async => []),
      ],
      child: MaterialApp.router(
        theme: buildSafraTheme(),
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: router,
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
  return router;
}

Map<String, dynamic> _error(String code) => {
  'error': {'code': code, 'message': 'Test request failed'},
};

class _ExpeditionApi {
  _ExpeditionApi({
    bool hasTrip = true,
    bool publicationReady = false,
    bool coverReady = false,
    String status = 'draft',
    this.verificationStatus = 'unverified',
  }) : cover = coverReady || publicationReady
           ? {'file_id': 'cover', 'url': 'https://safra.example/cover.png'}
           : null,
       hasPublishedForm = publicationReady,
       trip = hasTrip ? {..._draft, 'status': status} : null;

  Map<String, String>? cover;
  final String verificationStatus;
  bool rejectCover = false;
  final coverUploadFields = <Map<String, String>>[];
  bool hasPublishedForm;
  Map<String, dynamic>? trip;
  Map<String, dynamic>? copy;
  List<Map<String, dynamic>>? nextTrips;
  bool rejectSave = false;
  Future<TestReply>? publishReply;
  Future<TestReply>? coverReply;
  final publishedPatches = <Map<String, dynamic>>[];
  Future<void>? publishedPatchGate;
  Future<TestReply?>? publishedCoverGate;
  TestReply? publishedError;
  bool operationsLocked = false;
  Map<String, dynamic> form = {
    'id': null,
    'trip_id': 'draft',
    'revision': '0',
    'title': 'Registration form',
    'version_number': 0,
    'version_status': 'draft',
    'is_current': false,
    'fields': [],
  };

  Map<String, dynamic> get publishedDetails => {
    'trip': trip,
    'revision': 'revision-${publishedPatches.length + 1}',
    'operations_locked': operationsLocked,
    'cover': cover,
  };

  Future<TestReply> applyPublishedPatch(Map<String, dynamic> data) async {
    publishedPatches.add(Map.of(data));
    await publishedPatchGate;
    final failure = publishedError;
    if (failure != null) return failure;
    trip = {...trip!, ...data}..remove('expected_revision');
    return (200, publishedDetails);
  }

  Future<TestReply> applyPublishedCover(FormData data) async {
    final fields = Map<String, String>.fromEntries(data.fields);
    coverUploadFields.add(fields);
    final failure = await publishedCoverGate;
    if (failure != null) return failure;
    cover = {
      'file_id': 'new-cover',
      'url': 'https://safra.example/new-cover.png',
    };
    return (200, publishedDetails);
  }

  late final backend = SessionBackend((request) {
    final method = request.method;
    final data = request.data;
    switch ((method, request.uri.path.replaceFirst('/api/v1', ''))) {
      case ('POST', '/locations/search'):
        return (200, []);
      case ('POST', '/locations/reverse'):
        return (503, _error('TEMPORARY_UNAVAILABLE'));
      case ('GET', '/agency/trips'):
        final stale = nextTrips;
        nextTrips = null;
        return (200, stale ?? [?trip, ?copy]);
      case ('POST', '/agency/trips/draft/template'):
        copy = {
          ...trip!,
          'id': 'copy',
          'status': 'draft',
          'starts_at': null,
          'ends_at': null,
          'published_at': null,
        };
        return (201, copy);
      case ('GET', '/agency/trips/copy/cover'):
        return (200, cover);
      case ('GET', '/agency/trips/copy/registration-form'):
        return (
          200,
          {...form, 'trip_id': 'copy', 'has_published_version': true},
        );
      case ('GET', '/agency/me'):
        return (
          200,
          {
            'agency_id': 'owner',
            'agency_name': 'Safra agency',
            'contact_phone_e164': '',
            'verification_status': verificationStatus,
          },
        );
      case ('POST', '/agency/trips'):
        trip = {..._draft, ...data as Map<String, dynamic>};
        return (201, trip);
      case ('DELETE', '/agency/trips/draft'):
        trip = null;
        return (204, null);
      case ('PATCH', '/agency/trips/draft'):
        if (rejectSave) return (422, _error('TEST_FAILURE'));
        trip = {...trip!, ...data as Map<String, dynamic>};
        return (200, trip);
      case ('GET', '/agency/trips/draft/published-details'):
        return (200, publishedDetails);
      case ('PATCH', '/agency/trips/draft/published-details'):
        return applyPublishedPatch(data as Map<String, dynamic>);
      case ('POST', '/agency/trips/draft/published-details/cover'):
        return applyPublishedCover(data as FormData);
      case ('POST', '/agency/trips/draft/publish'):
        return publishReply ?? (409, _error('TRIP_PUBLICATION_INCOMPLETE'));
      case ('POST', '/agency/trips/draft/cancel'):
        trip = {
          ...trip!,
          'status': 'cancelled',
          'published_at': '2030-01-01T08:00:00Z',
        };
        return (200, trip);
      case ('GET', '/agency/trips/draft/cover'):
        return coverReply ?? (200, cover);
      case ('POST', '/files/upload-image'):
        coverUploadFields.add(Map.fromEntries((data as FormData).fields));
        if (rejectCover) return (422, _error('FILE_TYPE_NOT_ALLOWED'));
        cover = {
          'file_id': 'new-cover',
          'url': 'https://safra.example/new-cover.png',
        };
        return (
          200,
          {
            ...cover!,
            'public_id': 'new-cover',
            'purpose': 'trip_image',
            'mime_type': 'image/png',
            'size_bytes': 64,
            'visibility': 'public',
          },
        );
      case ('GET', '/agency/trips/draft/registration-form'):
        return (200, {...form, 'has_published_version': hasPublishedForm});
      case ('PUT', '/agency/trips/draft/registration-form/draft'):
        form = {
          ...form,
          ...data as Map<String, dynamic>,
          'id': 'form',
          'revision': '1',
          'version_number': 1,
        };
        return (200, {...form, 'has_published_version': hasPublishedForm});
      case ('POST', '/agency/trips/draft/registration-form/publish'):
        hasPublishedForm = true;
        form = {...form, 'version_status': 'published', 'is_current': true};
        return (200, {...form, 'has_published_version': true});
      case ('GET', '/agency/trips/draft/reservations'):
        return (
          200,
          [
            for (final (status, seats) in [
              ('confirmed', 2),
              ('cancellation_requested', 1),
              ('pending_review', 3),
            ])
              {
                'id': status,
                'reference_code': status,
                'status': status,
                'seat_count': seats,
                'trip_id': 'draft',
                'submitted_at': '2030-01-01T08:00:00Z',
              },
          ],
        );
      default:
        return (404, null);
    }
  });

  int count(String method, String path) => backend.requests
      .where(
        (request) =>
            request.method == method && request.uri.path == '/api/v1$path',
      )
      .length;
}

const _draft = {
  'can_delete': true,
  'id': 'draft',
  'title': 'Desert circuit',
  'description': 'Two days in the desert',
  'category_code': 'sahara',
  'departure_wilaya_code': '16',
  'departure_city': 'Algiers',
  'departure_location': 'Station',
  'destination_wilaya_code': '01',
  'destination_city': 'Adrar',
  'destination_location': 'Centre',
  'starts_at': '2030-01-10T08:00:00Z',
  'ends_at': '2030-01-11T08:00:00Z',
  'duration_days': 2,
  'price_per_person_dzd': '1500.50',
  'capacity': 8,
  'allow_companions': false,
  'max_participants_per_reservation': 1,
  'included_services': ['Guided walk'],
  'status': 'draft',
};
