import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/core/theme/safra_theme.dart';
import 'package:mobile/core/theme/safra_typography.dart';
import 'package:mobile/core/widgets/safra_surface_card.dart';
import 'package:mobile/features/agency/agency_models.dart';
import 'package:mobile/features/agency/agency_provider.dart';
import 'package:mobile/features/agency/agency_repository.dart';
import 'package:mobile/features/agency/presentation/agency_pages.dart';
import 'package:mobile/features/booking_form/registration_question_control.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/providers/notification_providers.dart';

import '../../support/session_backend.dart';

const _tripId = 'trip';
const _builderPath = '/agency/trips/$_tripId/form';
const _captureDir = String.fromEnvironment('SAFRA65_CAPTURE_DIR');

const _similarQuestion = <String, dynamic>{
  'field_key': 'alternate_phone',
  'label': 'Phone number',
  'field_type': 'phone',
  'answer_scope': 'booking',
  'is_required': false,
  'options_json': <String>[],
  'validation_json': {'max_length': 10},
  'help_text': 'Day-of-travel contact',
  'placeholder': '0555 00 00 00',
  'allowed_mime_types': <String>[],
  'max_file_count': null,
  'is_active': true,
  'sort_order': 0,
};

final _document = <String, dynamic>{
  ..._similarQuestion,
  'field_key': 'proof',
  'label': 'Travel document',
  'field_type': 'file',
  'answer_scope': 'participant',
  'is_required': true,
  'validation_json': {'max_size_bytes': 5000},
  'help_text': 'PDF only',
  'placeholder': null,
  'allowed_mime_types': ['application/pdf'],
  'max_file_count': 2,
  'sort_order': 1,
};

final _meal = <String, dynamic>{
  ..._similarQuestion,
  'field_key': 'meal',
  'label': 'Meal preference',
  'field_type': 'multiple_choice',
  'answer_scope': 'participant',
  'is_required': true,
  'options_json': {
    'options': [
      {'value': 'veg', 'label': 'Vegetarian'},
      'Standard',
    ],
  },
  'validation_json': <String, dynamic>{},
  'help_text': null,
  'placeholder': null,
  'sort_order': 0,
};

final _meeting = <String, dynamic>{
  ..._similarQuestion,
  'field_key': 'meeting_point',
  'label': 'Meeting point',
  'field_type': 'single_choice',
  'options_json': ['Station', 'Town center'],
  'validation_json': <String, dynamic>{},
  'help_text': 'Select one pickup point.',
  'placeholder': 'Choose a location',
  'sort_order': 1,
};

final _inactive = <String, dynamic>{
  ..._similarQuestion,
  'field_key': 'hidden',
  'label': 'Old phone number',
  'is_active': false,
  'sort_order': 3,
};

Map<String, dynamic> _formJson(List<Map<String, dynamic>> fields) => {
  'id': 'v1',
  'trip_id': _tripId,
  'title': 'Traveler information',
  'instructions': 'Tell the agency about your group.',
  'version_number': 1,
  'version_status': 'published',
  'is_current': true,
  'revision': 'r1',
  'fields': fields,
};

AgencyTrip _trip({int limit = 3, bool allowCompanions = true}) => AgencyTrip(
  id: _tripId,
  title: 'Djanet and the Tassili',
  description: '',
  categoryCode: 'sahara',
  departureWilayaCode: '16',
  departureCity: 'Algiers',
  departureLocation: 'Station',
  destinationWilayaCode: '56',
  destinationCity: 'Djanet',
  destinationLocation: 'Camp',
  startsAt: DateTime(2027),
  endsAt: DateTime(2027, 1, 2),
  durationDays: 2,
  capacity: 10,
  allowCompanions: allowCompanions,
  maxParticipantsPerReservation: limit,
  includedServices: const [],
  excludedServices: const [],
  status: 'published',
  price: '8000',
);

void main() {
  for (final plan in ['simple', 'pro', 'expired']) {
    testWidgets('location sharing gate for a $plan plan', (tester) async {
      await _mount(
        tester,
        form: _formJson([_similarQuestion]),
        size: const Size(420, 1600),
        plan: plan,
      );
      final offer = find.text('Offer location sharing');
      expect(offer, plan == 'pro' ? findsOneWidget : findsNothing);
      if (plan == 'pro') {
        await tester.tap(offer);
        await tester.pumpAndSettle();
        expect(
          tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
          isTrue,
        );
      }
    });
  }
  for (final (
        locale,
        title,
        guidance,
        name,
        required,
        phone,
        optional,
        companion,
        companionRequired,
      )
      in [
        (
          'en',
          'Default Questions',
          'Safra automatically includes these read-only questions. You don’t need to add them again.',
          'Primary participant full name',
          'Required',
          'Primary participant phone number',
          'Optional',
          'Companion full name',
          'Required for companions',
        ),
        (
          'fr',
          'Questions par défaut',
          'Safra inclut automatiquement ces questions non modifiables. Vous n’avez pas besoin de les ajouter à nouveau.',
          'Nom complet du participant principal',
          'Obligatoire',
          'Numéro de téléphone du participant principal',
          'Facultatif',
          'Nom complet de l’accompagnant',
          'Obligatoire pour les accompagnants',
        ),
        (
          'ar',
          'الأسئلة الافتراضية',
          'تضيف سفرة هذه الأسئلة تلقائيًا، ولا يمكن تعديلها. لا حاجة إلى إضافتها مرة أخرى.',
          'الاسم الكامل للمشارك الرئيسي',
          'مطلوب',
          'رقم هاتف المشارك الرئيسي',
          'اختياري',
          'الاسم الكامل للمرافق',
          'إلزامي للمرافقين',
        ),
      ]) {
    testWidgets('builder defaults are localized and read-only in $locale', (
      tester,
    ) async {
      final boundary = await _mount(
        tester,
        locale: locale,
        form: _formJson([_similarQuestion]),
        size: const Size(420, 900),
      );
      final section = find.ancestor(
        of: find.text(title),
        matching: find.byType(SafraSurfaceCard),
      );
      Finder within(Finder target) =>
          find.descendant(of: section, matching: target);
      expect(section, findsOneWidget);
      for (final label in [
        guidance,
        name,
        required,
        phone,
        optional,
        companion,
        companionRequired,
      ]) {
        expect(within(find.text(label)), findsOneWidget);
      }
      expect(
        Directionality.of(tester.element(find.text(title))),
        locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      expect(within(find.byType(TextField)), findsNothing);
      expect(within(find.byType(PopupMenuButton<VoidCallback>)), findsNothing);
      expect(within(find.byType(SwitchListTile)), findsNothing);
      expect(within(find.byType(InkWell)), findsNothing);
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(within(find.text(name)), findsOneWidget);
      await _capture(tester, boundary, 'builder-$locale');

      final l10n = AppLocalizations.of(tester.element(section))!;
      expect(find.text(l10n.uiPreview), findsNothing);
      await _openPreviewFixture(tester);
      expect(find.text(l10n.uiPrimaryParticipantFullName), findsOneWidget);
      final phoneInputs = find.descendant(
        of: find.widgetWithText(TextFormField, l10n.uiPhoneNumber),
        matching: find.byType(EditableText),
      );
      expect(
        tester
            .widgetList<EditableText>(phoneInputs)
            .where((input) => input.readOnly),
        hasLength(1),
      );
      final companionStep = find.text(l10n.registrationCompanionPreview);
      await _show(tester, companionStep);
      expect(
        Directionality.of(tester.element(companionStep)),
        locale == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
      expect(find.text(l10n.uiFullName2), findsOneWidget);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('preview groups active custom controls in traveler order', (
    tester,
  ) async {
    final boundary = await _mount(
      tester,
      form: _formJson([_meal, _meeting, _document, _inactive]),
      size: const Size(430, 1040),
    );
    await _openPreviewFixture(tester);
    expect(find.text('Traveler information'), findsOneWidget);
    expect(find.text('Tell the agency about your group.'), findsOneWidget);
    final name = find.widgetWithText(
      TextFormField,
      'Primary participant full name *',
    );
    final phone = find.widgetWithText(TextFormField, 'Phone number');
    final booking = find.text('Booking questions');
    final primary = find.text('Primary participant questions');
    expect(tester.widget<TextFormField>(name).controller, isNull);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: name, matching: find.byType(EditableText)),
          )
          .readOnly,
      isTrue,
    );
    expect(tester.getTopLeft(name).dy, lessThan(tester.getTopLeft(phone).dy));
    expect(
      tester.getTopLeft(phone).dy,
      lessThan(tester.getTopLeft(booking).dy),
    );
    expect(
      tester.getTopLeft(booking).dy,
      lessThan(tester.getTopLeft(primary).dy),
    );
    final meeting = find.byType(DropdownButtonFormField<String>);
    expect(find.text('Select one pickup point.'), findsOneWidget);
    await _capture(tester, boundary, 'preview-primary');
    await tester.tap(
      find.descendant(
        of: meeting,
        matching: find.byType(DropdownButton<String>),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Station'), findsWidgets);
    await tester.tap(find.text('Town center').last);
    await tester.pumpAndSettle();
    expect(find.text('Town center'), findsOneWidget);
    expect(find.text('Vegetarian'), findsWidgets);
    final fileButton = find.widgetWithText(OutlinedButton, 'Choose file');
    expect(tester.widget<OutlinedButton>(fileButton.first).onPressed, isNull);
    expect(find.text('PDF only'), findsWidgets);

    await _show(tester, find.text('Edit form questions'));
    final companion = find.ancestor(
      of: find.text('Companion step'),
      matching: find.byType(SafraSurfaceCard),
    );
    expect(companion, findsOneWidget);
    expect(
      find.descendant(of: companion, matching: find.text('Full name *')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: companion, matching: find.text('Vegetarian')),
      findsOneWidget,
    );
    expect(
      tester
          .widgetList<RegistrationQuestionControl>(
            find.descendant(
              of: companion,
              matching: find.byType(RegistrationQuestionControl),
            ),
          )
          .map((control) => control.label),
      ['Meal preference', 'Travel document'],
    );
    expect(find.text('Old phone number'), findsNothing);
    await _capture(tester, boundary, 'preview-companion');
    await _tapText(tester, 'Edit form questions');
    expect(find.byType(AgencyFormBuilderPage), findsOneWidget);
  });

  testWidgets(
    'empty custom draft still previews and requires a custom question to save',
    (tester) async {
      final backend = SessionBackend((_) => (200, _formJson([])));
      await _mount(
        tester,
        backend: backend,
        trip: _trip(allowCompanions: true, limit: 1),
      );
      await _openPreviewFixture(tester);
      expect(find.text('Primary participant full name *'), findsOneWidget);
      expect(find.text('Phone number'), findsOneWidget);
      expect(find.text('Companion step'), findsNothing);
      expect(find.text('Full name *'), findsNothing);
      expect(find.byType(RegistrationQuestionControl), findsNothing);
      await _tapText(tester, 'Edit form questions');
      final title = find.widgetWithText(TextField, 'Form title');
      await _show(tester, title);
      await tester.enterText(title, 'Updated title');
      await tester.pump();
      await _tapText(tester, 'Save draft');
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        find.text(
          'Add at least one custom question to save or publish the form.',
        ),
        findsWidgets,
      );
      expect(find.text('Publish registration form'), findsNothing);
      expect(backend.requests.map((request) => request.method).toSet(), {
        'GET',
      });
    },
  );

  testWidgets(
    'editing and publishing sends only custom payloads and preserves similar questions',
    (tester) async {
      var response = _formJson([_similarQuestion, _document]);
      Map<String, dynamic>? saved;
      String? publishedRevision;
      final backend = SessionBackend((request) {
        if (request.method == 'PUT') {
          saved = Map<String, dynamic>.from(request.data as Map);
          response = {
            ...response,
            'fields': saved!['fields'],
            'id': 'v2',
            'revision': 'r2',
            'version_status': 'draft',
          };
        } else if (request.method == 'POST') {
          publishedRevision = request.uri.queryParameters['expected_revision'];
          response = {
            ...response,
            'revision': 'r3',
            'version_status': 'published',
          };
        }
        return (200, response);
      });
      await _mount(tester, backend: backend);
      await _tapText(tester, 'Add question field');
      await _tapText(tester, 'New question');
      final label = find.widgetWithText(TextField, 'Question label');
      await tester.enterText(label, 'Room preference');
      final requiredSwitch = find.byType(SwitchListTile);
      await _show(tester, requiredSwitch);
      await tester.tap(requiredSwitch);
      await tester.pumpAndSettle();
      await _tapText(tester, 'Save question');
      await _menu(tester, 'Room preference', 'Move up');
      await _menu(tester, 'Room preference', 'Move up');
      await _tapText(tester, 'Add question field');
      await _menu(tester, 'New question', 'Remove from this version');
      await _tapText(tester, 'Publish registration form');

      final fields = saved!['fields'] as List;
      expect(fields, hasLength(3));
      final key = fields.first['field_key'] as String;
      expect(key, startsWith('question_'));
      expect(saved, {
        'expected_revision': 'r1',
        'title': 'Traveler information',
        'instructions': 'Tell the agency about your group.',
        'fields': [
          {
            'field_key': key,
            'label': 'Room preference',
            'field_type': 'text',
            'answer_scope': 'participant',
            'is_required': true,
            'options_json': <String>[],
            'validation_json': <String, dynamic>{},
            'help_text': null,
            'placeholder': null,
            'allowed_mime_types': <String>[],
            'max_file_count': null,
            'is_active': true,
            'sort_order': 0,
          },
          {..._similarQuestion, 'sort_order': 1},
          {..._document, 'sort_order': 2},
        ],
      });
      expect(publishedRevision, 'r2');
      expect(
        backend.requests.where((request) => request.method == 'PUT'),
        hasLength(1),
      );
      expect(
        backend.requests.where((request) => request.method == 'POST'),
        hasLength(1),
      );
      expect(response['version_status'], 'published');
    },
  );
}

// Exercise the standalone preview without adding a launcher to the builder.
Future<void> _openPreviewFixture(WidgetTester tester) async {
  final context = tester.element(find.byType(AgencyFormBuilderPage));
  final form = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(agencyFormProvider(_tripId)).requireValue;
  context.push<void>(
    '$_builderPath/preview',
    extra: AgencyFormPreviewData(
      title: form.title,
      instructions: form.instructions ?? '',
      fields: form.fields.map(AgencyFormFieldDraft.fromModel).toList(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<GlobalKey> _mount(
  WidgetTester tester, {
  String locale = 'en',
  String plan = 'simple',
  Map<String, dynamic>? form,
  SessionBackend? backend,
  AgencyTrip? trip,
  Size size = const Size(390, 780),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
  final boundary = GlobalKey();
  final router = GoRouter(
    initialLocation: _builderPath,
    routes: [
      GoRoute(
        path: _builderPath,
        builder: (_, _) => const AgencyFormBuilderPage(tripId: _tripId),
      ),
      GoRoute(
        path: '$_builderPath/preview',
        builder: (_, state) => AgencyFormPreviewPage(
          tripId: _tripId,
          data: state.extra! as AgencyFormPreviewData,
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  if (backend != null) addTearDown(backend.client.close);
  var theme = buildSafraTheme();
  if (_captureDir.isNotEmpty) {
    await tester.runAsync(() => _loadFonts(locale));
    final fontFamily = 'Issue65$locale';
    final buttonText = WidgetStatePropertyAll(
      SafraTypography.button.copyWith(fontFamily: fontFamily),
    );
    theme = theme.copyWith(
      textTheme: theme.textTheme.apply(fontFamily: fontFamily),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: theme.outlinedButtonTheme.style!.copyWith(textStyle: buttonText),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: theme.filledButtonTheme.style!.copyWith(textStyle: buttonText),
      ),
    );
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        agencyProfileProvider.overrideWith(
          (_) async => AgencyProfile(
            id: 'agency',
            name: 'Agency',
            phone: '',
            verificationStatus: 'verified',
            planTier: plan == 'simple' ? 'simple' : 'pro',
            planExpiresAt: plan == 'expired' ? DateTime(2020) : DateTime(2099),
          ),
        ),
        notificationsProvider.overrideWith((_) async => const []),
        if (backend != null)
          agencyRepositoryProvider.overrideWithValue(
            AgencyRepository(backend.client),
          )
        else
          agencyFormProvider(_tripId)
              .overrideWith((_) async => AgencyForm.fromJson(form!)),
        agencyTripProvider(_tripId).overrideWith((_) async => trip ?? _trip()),
      ],
      child: RepaintBoundary(
        key: boundary,
        child: MaterialApp.router(
          routerConfig: router,
          locale: Locale(locale),
          theme: theme,
          debugShowCheckedModeBanner: false,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return boundary;
}

Future<void> _show(WidgetTester tester, Finder target) async {
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      target,
      240,
      scrollable: find.byType(Scrollable).first,
    );
  } else {
    await tester.ensureVisible(target);
  }
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final target = find.text(text);
  await _show(tester, target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _menu(WidgetTester tester, String question, String action) async {
  final title = find.text(question);
  await _show(tester, title);
  final card = find.ancestor(of: title, matching: find.byType(ListTile));
  await tester.tap(
    find.descendant(
      of: card,
      matching: find.byType(PopupMenuButton<VoidCallback>),
    ),
  );
  await tester.pumpAndSettle();
  await _tapText(tester, action);
}

Future<void> _loadFonts(String locale) async {
  final text = FontLoader('Issue65$locale');
  if (locale == 'ar' && Platform.isWindows) {
    final windows = Platform.environment['SystemRoot'] ?? r'C:\Windows';
    for (final font in ['arial.ttf', 'arialbd.ttf']) {
      text.addFont(
        File('$windows/Fonts/$font').readAsBytes().then(ByteData.sublistView),
      );
    }
  } else {
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      text.addFont(rootBundle.load('assets/fonts/Inter-$weight.ttf'));
    }
  }
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await Future.wait([text.load(), icons.load()]);
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  if (_captureDir.isEmpty) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    try {
      final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!;
      await Directory(_captureDir).create(recursive: true);
      await File('$_captureDir/$name.png')
          .writeAsBytes(bytes.buffer.asUint8List());
    } finally {
      image.dispose();
    }
  });
}
