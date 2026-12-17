import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/features/agency/agency_provider.dart';
import 'package:mobile/features/agency/agency_repository.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/providers/notification_providers.dart';

import '../../support/session_backend.dart';

void main() {
  testWidgets('typing a French decimal price sends the exact draft amount', (
    tester,
  ) async {
    final (backend, l10n) = await _openEditor(tester, const Locale('fr'));
    for (final (label, value) in [
      (l10n.uiTripTitle, 'Desert trek'),
      (l10n.uiDescription2, 'Desert trip description'),
      (l10n.uiDepartureCity, 'Algiers'),
      (l10n.uiDepartureLocation, 'Station'),
      (l10n.uiDestinationCity, 'Adrar'),
      (l10n.uiDestinationLocation, 'Centre'),
      (l10n.uiCapacity2, '8'),
    ]) {
      await tester.enterText(_field(label), value);
    }
    for (final (index, code) in [(0, 'sahara'), (1, '16'), (2, '01')]) {
      final dropdown = find.byType(DropdownButtonFormField<String>).at(index);
      tester.state<FormFieldState<String>>(dropdown).didChange(code);
      await tester.pump();
    }
    for (final label in [l10n.uiStarts, l10n.uiEnds]) {
      await tester.tap(find.widgetWithText(OutlinedButton, label));
      await tester.pumpAndSettle();
      final picker = find.byType(DatePickerDialog);
      final material = MaterialLocalizations.of(tester.element(picker));
      await tester.tap(
        find.descendant(
          of: picker,
          matching: find.text(material.okButtonLabel),
        ),
      );
      await tester.pumpAndSettle();
    }

    const input = '1500,50';
    await tester.showKeyboard(_field(l10n.uiPriceDzd));
    for (var length = 1; length <= input.length; length++) {
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: input.substring(0, length),
          selection: TextSelection.collapsed(offset: length),
        ),
      );
      await tester.pump();
    }
    await _submit(tester, l10n.uiCreateDraft);
    final request = backend.requests.single;
    expect(request.method, 'POST');
    expect(request.uri.path, '/api/v1/agency/trips');
    expect(request.data['price_per_person_dzd'], '1500.50');
  });

  for (final (language, input) in [
    ('en', '1,500.50'),
    ('fr', '1500,50'),
    ('ar', '١٬٥٠٠٫٥٠'),
  ]) {
    testWidgets('pasting a $language price sends the exact update amount', (
      tester,
    ) async {
      final (backend, l10n) = await _openEditor(
        tester,
        Locale(language),
        existingPrice: '800.75',
      );
      final priceField = _field(l10n.uiPriceDzd);
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        return call.method == 'Clipboard.getData' ? {'text': input} : null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      await tester.showKeyboard(priceField);
      final editable = tester.state<EditableTextState>(
        find.descendant(of: priceField, matching: find.byType(EditableText)),
      );
      final controller = tester.widget<TextField>(priceField).controller!;
      controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: controller.text.length,
      );
      await editable.pasteText(SelectionChangedCause.toolbar);
      await tester.pumpAndSettle();
      expect(controller.text, input);
      await _submit(tester, l10n.uiSaveChanges);

      final request = backend.requests.singleWhere((r) => r.method == 'PATCH');
      expect(request.uri.path, '/api/v1/agency/trips/draft');
      expect(request.data['price_per_person_dzd'], '1500.50');
    });
  }

  for (final (language, text) in [
    ('en', '9999999999.99'),
    ('fr', '9999999999,99'),
    ('ar', '9999999999.99'),
  ]) {
    testWidgets(
      'editing a $language draft title preserves the existing price',
      (tester) async {
        final (backend, l10n) = await _openEditor(
          tester,
          Locale(language),
          existingPrice: '9999999999.99',
        );
        final field = tester.widget<TextField>(_field(l10n.uiPriceDzd));
        expect(field.controller!.text, text);
        await tester.enterText(_field(l10n.uiTripTitle), 'Updated trek title');
        await _submit(tester, l10n.uiSaveChanges);

        final request = backend.requests.singleWhere(
          (r) => r.method == 'PATCH',
        );
        expect(request.data['title'], 'Updated trek title');
        expect(request.data['price_per_person_dzd'], '9999999999.99');
      },
    );
  }

  testWidgets('invalid price reveals a French field error and keeps edits', (
    tester,
  ) async {
    final (backend, l10n) = await _openEditor(
      tester,
      const Locale('fr'),
      existingPrice: '800.75',
      screenSize: const Size(390, 720),
    );
    final title = _field(l10n.uiTripTitle);
    final price = _field(l10n.uiPriceDzd);
    await tester.enterText(title, 'Updated trek title');
    await tester.ensureVisible(price);
    await tester.enterText(price, '1,500');
    await _submit(tester, l10n.uiSaveChanges);

    expect(backend.requests.where((r) => r.method == 'PATCH'), isEmpty);
    final priceWidget = tester.widget<TextField>(price);
    expect(priceWidget.decoration!.errorText, l10n.tripPriceFormat);
    final viewport = tester.getRect(find.byType(SingleChildScrollView));
    expect(viewport.contains(tester.getCenter(price)), isTrue);
    expect(
      tester.widget<TextField>(title).controller!.text,
      'Updated trek title',
    );
    expect(priceWidget.controller!.text, '1,500');

    await tester.enterText(price, '1 500,50');
    await _submit(tester, l10n.uiSaveChanges);
    final request = backend.requests.singleWhere((r) => r.method == 'PATCH');
    expect(request.data['title'], 'Updated trek title');
    expect(request.data['price_per_person_dzd'], '1500.50');
  });
}

Finder _field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> _submit(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<(SessionBackend, AppLocalizations)> _openEditor(
  WidgetTester tester,
  Locale locale, {
  String? existingPrice,
  Size screenSize = const Size(650, 1900),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = screenSize;
  addTearDown(tester.view.reset);

  const codec = StringCodec();
  final assets = {
    'assets/data/wilayas.json': codec.encodeMessage(
      '{"wilayas":[{"code":"16","name":"Algiers"},{"code":"01","name":"Adrar"}]}',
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

  final draft = {
    'id': 'draft',
    'title': 'Desert trek',
    'description': 'Desert trip description',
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
    'price_per_person_dzd': existingPrice,
    'capacity': 8,
    'allow_companions': false,
    'max_participants_per_reservation': 1,
    'status': 'draft',
  };
  final backend = SessionBackend(
    (request) => switch ((request.method, request.path)) {
      ('GET', '/agency/trips') => (200, [draft]),
      ('POST', '/agency/trips') => (
        201,
        {...draft, ...request.data as Map<String, dynamic>},
      ),
      ('PATCH', '/agency/trips/draft') => (
        200,
        {...draft, ...request.data as Map<String, dynamic>},
      ),
      _ => (404, null),
    },
  );
  final router = GoRouter(
    initialLocation: existingPrice == null
        ? '/agency/trips/new'
        : '/agency/trips/draft/edit',
    routes: [
      GoRoute(
        path: '/agency/trips/new',
        builder: (_, _) => const AgencyTripEditorPage(),
      ),
      GoRoute(
        path: '/agency/trips/draft',
        builder: (_, _) => const SizedBox.shrink(),
      ),
      GoRoute(
        path: '/agency/trips/draft/edit',
        builder: (_, _) => const AgencyTripEditorPage(tripId: 'draft'),
      ),
    ],
  );
  addTearDown(router.dispose);
  addTearDown(backend.client.close);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        notificationsProvider.overrideWith((_) async => []),
        agencyRepositoryProvider.overrideWithValue(
          AgencyRepository(backend.client),
        ),
      ],
      child: MaterialApp.router(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (
    backend,
    AppLocalizations.of(tester.element(find.byType(AgencyTripEditorPage)))!,
  );
}
