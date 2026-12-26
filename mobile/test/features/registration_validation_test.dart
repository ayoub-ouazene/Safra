import 'package:mobile/features/auth/id_scan_page.dart';
import 'package:mobile/features/auth/id_scan_result.dart';
import 'package:mobile/features/auth/registration_id_scan_panel.dart';
import '../support/auth_animation.dart';

import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/app.dart';
import 'package:mobile/app/locale_controller.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/features/agency/agency_catalogs.dart';
import 'package:mobile/features/auth/pending_registration_controller.dart';
import 'package:mobile/features/auth/registration_validation.dart';
import 'package:mobile/features/auth/verify_email_page.dart';
import 'package:mobile/features/profile/traveler_contact_fields.dart';
import 'package:mobile/l10n/l10n.dart';

import '../support/offline_test_overrides.dart';
import '../support/registration_responses.dart';
import '../support/session_backend.dart';

Future<void> _open(
  WidgetTester tester,
  SessionBackend backend, {
  required String role,
  String locale = 'en',
  GlobalKey? captureBoundary,
  DateTime? registrationNow,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 760);
  addTearDown(tester.view.reset);
  final container = ProviderContainer(
    overrides: [
      apiClientProvider.overrideWithValue(backend.client),
      ...offlineTestOverrides(),
      if (registrationNow != null)
        registrationClockProvider.overrideWithValue(() => registrationNow),
      residenceWilayasProvider.overrideWith(
        (_) async => [
          const AgencyCatalogOption(
            code: '16',
            label: 'Algiers',
            labelFr: 'Alger',
            labelAr: 'الجزائر',
          ),
        ],
      ),
    ],
  );
  addTearDown(() {
    container.dispose();
    backend.client.close();
  });
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: RepaintBoundary(key: captureBoundary, child: const SafraApp()),
    ),
  );
  await advanceAuthAnimations(tester);
  await container.read(localeControllerProvider.notifier).setLanguage(locale);
  container.read(appRouterProvider).go('/register/$role');
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.byWidgetPredicate(
  (widget) => widget is TextField && widget.decoration?.labelText == label,
);

Future<void> _enter(WidgetTester tester, String label, String value) async {
  final field = _field(label);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

Future<void> _openBirthDatePicker(WidgetTester tester) async {
  final context = tester.element(find.byType(Form));
  final label = context.l10n.uiDateOfBirth;
  final field = find.byWidgetPredicate(
    (widget) =>
        widget is InputDecorator && widget.decoration.labelText == label,
  );
  await tester.ensureVisible(field);
  await tester.pump();
  await tester.tap(field);
  await tester.pumpAndSettle();
}

Future<MaterialLocalizations> _typeBirthDate(
  WidgetTester tester,
  DateTime? date,
) async {
  final dialog = find.byType(DatePickerDialog);
  final localizations = MaterialLocalizations.of(tester.element(dialog));
  await tester.tap(find.byTooltip(localizations.inputDateModeButtonLabel));
  await tester.pumpAndSettle();
  final input = find.descendant(of: dialog, matching: find.byType(TextField));
  await tester.enterText(
    input,
    date == null ? '02/30/2008' : localizations.formatCompactDate(date),
  );
  await tester.tap(find.text(localizations.okButtonLabel));
  await tester.pumpAndSettle();
  return localizations;
}

void main() {
  test(
    'registration email handles whitespace, plus tags and malformed domains',
    () {
      for (final valid in [
        '  Name+Travel@Example.COM  ',
        'name@example.travel',
        'أنيس@مثال.الجزائر',
      ]) {
        expect(isRegistrationEmail(valid), isTrue);
      }
      for (final invalid in [
        '',
        'name@example',
        '.name@example.com',
        'name..tag@example.com',
        'name@example..com',
        'name@-example.com',
        'name@exa_mple.com',
        'name @example.com',
        '${'abc.' * 62}abc@example.com',
      ]) {
        expect(isRegistrationEmail(invalid), isFalse, reason: invalid);
      }
    },
  );

  for (final (reference, cutoff, dates) in [
    (
      DateTime.utc(2026, 12, 17, 23, 15),
      DateTime(2014, 12, 18),
      <(DateTime?, bool)>[
        (DateTime(2026, 12, 18), false),
        (DateTime(2015, 5, 10), false),
        (DateTime(2014, 12, 19), false),
        (DateTime(2026, 12, 19), false),
        (null, false),
        (DateTime(2014, 12, 18), true),
        (DateTime(2014, 12, 17), true),
        (DateTime(1900, 1, 1), true),
      ],
    ),
    (
      DateTime.utc(2024, 2, 28, 11),
      DateTime(2012, 2, 28),
      [(DateTime(2012, 2, 29), false)],
    ),
    (
      DateTime.utc(2024, 2, 29, 11),
      DateTime(2012, 2, 29),
      [(DateTime(2012, 2, 29), true)],
    ),
    (
      DateTime.utc(2028, 2, 29, 11),
      DateTime(2016, 2, 29),
      [(DateTime(2016, 3, 1), false), (DateTime(2016, 2, 29), true)],
    ),
  ]) {
    testWidgets(
      'Traveler picker and manual input enforce the age cutoff on $reference',
      (tester) async {
        final backend = SessionBackend((_) => (500, null));
        await _open(
          tester,
          backend,
          role: 'traveler',
          registrationNow: reference,
        );
        final dialog = find.byType(DatePickerDialog);
        final strings = tester.element(find.byType(Form)).l10n;
        for (final (date, valid) in dates) {
          await _openBirthDatePicker(tester);
          final picker = tester.widget<DatePickerDialog>(dialog);
          expect(picker.lastDate, cutoff);
          expect(picker.initialDate!.isAfter(cutoff), isFalse);
          final localizations = await _typeBirthDate(tester, date);
          if (valid) {
            expect(dialog, findsNothing);
            expect(
              find.text(localizations.formatMediumDate(date!)),
              findsOneWidget,
            );
          } else {
            expect(dialog, findsOneWidget);
            final error = date == null
                ? localizations.invalidDateFormatLabel
                : strings.registrationTravelerMinimumAge;
            expect(
              find.descendant(of: dialog, matching: find.text(error)),
              findsOneWidget,
            );
            await tester.tap(find.text(localizations.cancelButtonLabel));
            await tester.pumpAndSettle();
          }
        }
        expect(backend.requests, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final locale in ['fr', 'ar']) {
    testWidgets('Traveler picker localizes the minimum age error in $locale', (
      tester,
    ) async {
      final backend = SessionBackend((_) => (500, null));
      await _open(
        tester,
        backend,
        role: 'traveler',
        locale: locale,
        registrationNow: DateTime.utc(2026, 12, 17, 23, 15),
      );
      final strings = tester.element(find.byType(Form)).l10n;
      await _openBirthDatePicker(tester);
      await _typeBirthDate(tester, DateTime(2014, 12, 19));
      expect(find.text(strings.registrationTravelerMinimumAge), findsOneWidget);
      expect(backend.requests, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (locale, role, direction) in [
    ('en', 'traveler', TextDirection.ltr),
    ('fr', 'traveler', TextDirection.ltr),
    ('ar', 'agency', TextDirection.rtl),
  ]) {
    testWidgets('$role validation in $locale keeps entries and skips the API', (
      tester,
    ) async {
      const captureDir = String.fromEnvironment(
        'SAFRA_REGISTRATION_VISUAL_DIR',
      );
      final boundary = captureDir.isEmpty ? null : GlobalKey();
      if (boundary != null) {
        await tester.runAsync(() => _loadScreenshotFonts(locale));
      }
      final backend = SessionBackend((_) => (500, null));
      await _open(
        tester,
        backend,
        role: role,
        locale: locale,
        captureBoundary: boundary,
      );
      final context = tester.element(find.byType(Form));
      final strings = context.l10n;
      expect(Directionality.of(context), direction);
      final agency = role == 'agency';
      final name = agency ? strings.uiAgencyName : strings.uiFirstName;
      final email = strings.uiEmailAddress;
      final phone = agency ? strings.uiContactPhone : strings.uiPhoneNumber;
      expect(
        tester.widget<TextField>(_field(email)).textDirection,
        TextDirection.ltr,
      );
      final nameValue = agency ? '  ${'رحلات الأطلس ' * 15}  ' : '  Ania  ';
      await _enter(tester, name, nameValue);
      await _enter(tester, email, 'bad..mail@x.com');
      await _enter(tester, phone, '+33555123456');
      final longPassword = '🔑' * 129;
      await _enter(tester, strings.uiCreatePassword, longPassword);
      await _enter(tester, strings.uiConfirmPassword, 'different');
      if (agency) await _enter(tester, strings.uiCity2, 'س' * 121);
      final submit = find.widgetWithText(
        ElevatedButton,
        agency
            ? strings.idScanContinue
            : strings.uiCreateTravelerAccount,
      );
      await tester.ensureVisible(submit);
      await tester.pump();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      for (final message in [
        strings.uiEnterAValidEmailAddress,
        strings.uiEnterAValidAlgerianPhoneNumber,
        strings.uiUseAtMost128Characters,
        strings.uiPasswordsMustMatch,
        if (agency) ...[
          strings.registrationAgencyNameTooLong,
          strings.registrationCityTooLong,
        ] else ...[
          strings.enterLastName,
          strings.uiChooseYourDateOfBirth,
          strings.uiChooseYourWilaya,
        ],
      ]) {
        expect(find.text(message), findsOneWidget);
      }
      expect(
        tester.widget<TextField>(_field(name)).controller!.text,
        nameValue,
      );
      expect(
        tester
            .widget<TextField>(_field(strings.uiCreatePassword))
            .controller!
            .text,
        longPassword,
      );
      expect(backend.requests, isEmpty);
      expect(tester.takeException(), isNull);
      if (boundary != null) {
        final anchor = _field(agency ? name : strings.uiLastName);
        await tester.ensureVisible(anchor);
        final position = Scrollable.of(tester.element(anchor)).position;
        position.jumpTo(
          (position.pixels - 220).clamp(0.0, position.maxScrollExtent),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          final render =
              boundary.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await render.toImage(pixelRatio: 2);
          try {
            final png = (await image.toByteData(
              format: ui.ImageByteFormat.png,
            ))!;
            await File('$captureDir/$role-$locale.png')
                .writeAsBytes(png.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        });
      }
      tester.platformDispatcher.textScaleFactorTestValue = 1.4;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      await tester.ensureVisible(_field(email));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'backend validation appears under fields and correction can start OTP once',
    (tester) async {
      final reply = Completer<TestReply>();
      var attempts = 0;
      final backend = SessionBackend((request) {
        expect(request.path, '/auth/register/agency');
        return switch (++attempts) {
          1 => (
            422,
            {
              'error': {
                'code': 'REQUEST_VALIDATION_FAILED',
                'message': 'Raw backend error',
                'details': [
                  {
                    'location': ['body', 'city'],
                    'type': 'string_too_long',
                    'message': 'Raw city error',
                  },
                ],
              },
            },
          ),
          2 => (
            422,
            {
              'error': {
                'code': 'REGISTRATION_EMAIL_INVALID',
                'message': 'Raw backend error',
              },
            },
          ),
          _ => reply.future,
        };
      });
      await _open(tester, backend, role: 'agency');
      const password = ' 🔑🔑🔑🔑 ';
      for (final (label, value) in [
        ('Agency name', '  Atlas Tours  '),
        ('Contact phone', ' 00213 (555) 12-34-56 '),
        ('Email address', '  first@example.com  '),
        ('Create password', password),
        ('Confirm password', password),
        ('City', '  Oran  '),
        ('Address', '   '),
      ]) {
        await _enter(tester, label, value);
      }
      final submit = find.byType(ElevatedButton);
      Future<void> submitForm() async {
        final panel = find.byType(RegistrationIdScanPanel);
        if (panel.evaluate().isEmpty) {
          await tester.ensureVisible(submit);
          await tester.tap(submit);
          await tester.pumpAndSettle();
        }
        final scanner = tester.widget<RegistrationIdScanPanel>(panel);
        if (scanner.scan == null) {
          scanner.onScan!();
          await tester.pumpAndSettle();
          Navigator.of(tester.element(find.byType(IdScanPage))).pop(IdScanResult(
            firstNameLatin: 'Sample', lastNameLatin: 'Owner',
            firstNameArabic: 'مثال', lastNameArabic: 'مالك',
            dateOfBirth: DateTime(1990, 1, 1), expiryDate: DateTime(2030, 1, 1),
          ));
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(submit);
        await tester.tap(submit);
      }

      final wilaya = find.byType(DropdownButtonFormField<String>);
      Future<void> selectWilaya(String label) async {
        await tester.ensureVisible(wilaya);
        await tester.pump();
        await tester.tap(wilaya);
        await tester.pumpAndSettle();
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
      }

      await selectWilaya('Algiers');
      await submitForm();
      await tester.pumpAndSettle();
      expect(backend.requests.single.data['wilaya_code'], '16');
      expect(
        tester.widget<TextField>(_field('City')).decoration!.errorText,
        'Use at most 120 characters for the city',
      );
      expect(find.text('Raw city error'), findsNothing);
      expect(
        tester.widget<TextField>(_field('Agency name')).controller!.text,
        '  Atlas Tours  ',
      );
      expect(
        tester.widget<TextField>(_field('Confirm password')).controller!.text,
        password,
      );
      await _enter(tester, 'City', '  Alger  ');
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(_field('City')).decoration!.errorText,
        isNull,
      );
      await submitForm();
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(_field('Email address')).decoration!.errorText,
        'Enter a valid email address',
      );
      expect(
        tester.widget<TextField>(_field('City')).controller!.text,
        '  Alger  ',
      );
      await selectWilaya('No wilaya selected');
      await _enter(tester, 'Email address', '  contact@example.com  ');
      await submitForm();
      await tester.pump();
      expect(tester.widget<ElevatedButton>(submit).onPressed, isNull);
      await submitForm();
      for (var frame = 0; frame < 10 && backend.requests.length < 3; frame++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(backend.requests, hasLength(3));
      expect(backend.requests.last.data, {
        'agency_name': 'Atlas Tours',
        'owner_first_name_latin': 'Sample', 'owner_last_name_latin': 'Owner',
        'owner_first_name_arabic': 'مثال', 'owner_last_name_arabic': 'مالك',
        'owner_date_of_birth': '1990-01-01',
        'contact_phone_e164': '+213555123456',
        'email': 'contact@example.com',
        'password': password,
        'city': 'Alger',
      });
      reply.complete((
        202,
        registrationResponse(role: 'agency_owner', started: true),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(VerifyEmailPage), findsOneWidget);
      expect(await backend.client.hasStoredSession(), isFalse);
    },
  );
}

Future<void> _loadScreenshotFonts(String locale) async {
  final text = FontLoader('Inter');
  if (locale == 'ar') {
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
