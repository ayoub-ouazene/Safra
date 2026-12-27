import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/locale_controller.dart';
import 'package:mobile/core/widgets/language_setting_tile.dart';
import 'package:mobile/core/widgets/safra_page_header.dart';
import 'package:mobile/core/widgets/safra_logo.dart';
import 'package:mobile/features/auth/account_type_page.dart';
import 'package:mobile/features/reservations/withdraw_reservation_dialog.dart';
import 'package:mobile/l10n/localized_text.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/l10n/notification_copy.dart';
import 'package:mobile/l10n/ui_translation.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Arabic catalog uses the Safra name and trip terminology', () {
    final ar = lookupAppLocalizations(const Locale('ar'));
    expect(ar.uiSafra, 'سفرة');
    expect(ar.uiAllMyReservations, 'جميع حجوزاتي');
    expect(ar.uiCapacity, 'السعة');
    expect(ar.uiPdf, 'PDF');
    expect(ar.departureRoute('الجزائر', 'وهران', 1), contains('يوم واحد'));
    expect(ar.departureRoute('الجزائر', 'وهران', 3), contains('3 أيام'));
  });

  testWidgets('language change updates visible copy and Arabic header order', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({languagePreferenceKey: 'fr'});
    final preferences = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(localeControllerProvider),
            supportedLocales: supportedAppLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: const Scaffold(
              body: SafeArea(
                child: Column(
                  children: [
                    SafraPageHeader(title: 'Trip Details', showBack: true),
                    LanguageSettingTile(),
                    LocalizedText(
                      'Wait for agency review. You may edit or withdraw this request.',
                    ),
                    LocalizedText('Trip Details', translate: false),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Détails du voyage'), findsOneWidget);
    expect(find.text('Langue'), findsOneWidget);
    final frenchTitle = tester.getCenter(find.text('Détails du voyage'));
    expect(tester.getCenter(find.text('Retour')).dx, lessThan(frenchTitle.dx));
    expect(
      tester.getCenter(find.byType(SafraLogo)).dx,
      greaterThan(frenchTitle.dx),
    );
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    expect(
      find.descendant(
        of: find.byIcon(Icons.arrow_back),
        matching: find.byType(Transform),
      ),
      findsNothing,
    );
    expect(
      find.text(
        'Attendez l’examen de l’agence. Vous pouvez modifier ou retirer cette demande.',
      ),
      findsOneWidget,
    );
    expect(find.text('Trip Details'), findsOneWidget);
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية').last);
    await tester.pumpAndSettle();

    expect(find.text('تفاصيل الرحلة'), findsOneWidget);
    expect(find.text('اللغة'), findsOneWidget);
    expect(
      find.text('انتظر مراجعة الوكالة. يمكنك تعديل هذا الطلب أو سحبه.'),
      findsOneWidget,
    );
    expect(find.text('Trip Details'), findsOneWidget);
    expect(preferences.getString(languagePreferenceKey), 'ar');
    final material = MaterialLocalizations.of(
      tester.element(find.byType(LanguageSettingTile)),
    );
    expect(material.formatFullDate(DateTime(2026, 12, 27)), contains('2026'));
    expect(
      material.formatTimeOfDay(const TimeOfDay(hour: 21, minute: 58)),
      contains('58'),
    );
    expect(material.formatDecimal(123), '123');
    final back = tester.getCenter(find.text('رجوع'));
    final title = tester.getCenter(find.text('تفاصيل الرحلة'));
    expect(back.dx, greaterThan(title.dx));
    expect(tester.getCenter(find.byType(SafraLogo)).dx, lessThan(title.dx));
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    final mirroredHeaderArrow = find.descendant(
      of: find.byIcon(Icons.arrow_back),
      matching: find.byType(Transform),
    );
    expect(mirroredHeaderArrow, findsOneWidget);
    expect(
      tester.widget<Transform>(mirroredHeaderArrow).transform.entry(0, 0),
      -1,
    );
    expect(
      Directionality.of(tester.element(find.text('تفاصيل الرحلة'))),
      TextDirection.rtl,
    );
  });

  test(
    'saved language is restored, unsupported values follow the device',
    () async {
      SharedPreferences.setMockInitialValues({languagePreferenceKey: 'ar'});
      final preferences = await SharedPreferences.getInstance();
      expect(LocaleController(preferences).state?.languageCode, 'ar');
      await preferences.setString(languagePreferenceKey, 'xx');
      expect(LocaleController(preferences).state, isNull);
    },
  );

  testWidgets('device language is used once before a preference is chosen', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('ar')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();

    await initializeLanguage(
      preferences,
      tester.binding.platformDispatcher.locales,
    );
    await initializeLanguage(preferences, const [Locale('fr')]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            locale: ref.watch(localeControllerProvider),
            supportedLocales: supportedAppLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: Builder(
              builder: (context) => Scaffold(
                body: Column(
                  children: [
                    Text(Localizations.localeOf(context).languageCode),
                    const LanguageSettingTile(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ar'), findsOneWidget);
    expect(preferences.getString(languagePreferenceKey), 'ar');

    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(find.text('en'), findsOneWidget);
    expect(preferences.getString(languagePreferenceKey), 'en');

    tester.binding.platformDispatcher.localesTestValue = const [Locale('fr')];
    await tester.pumpAndSettle();
    expect(find.text('en'), findsOneWidget);
  });

  test('account choices override guest language and survive restart', () async {
    SharedPreferences.setMockInitialValues({languagePreferenceKey: 'fr'});
    final prefs = await SharedPreferences.getInstance();
    final locale = LocaleController(prefs)..selectAccount('a');
    expect(locale.state?.languageCode, 'fr');
    await locale.setLanguage('en');
    locale.selectAccount(null);
    expect(locale.state?.languageCode, 'fr');
    await locale.setLanguage('ar');
    expect(
      (LocaleController(prefs)..selectAccount('a')).state?.languageCode,
      'en',
    );
    expect(
      (LocaleController(prefs)..selectAccount('b')).state?.languageCode,
      'ar',
    );
  });

  testWidgets('auth back arrow mirrors in Arabic', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: AccountTypePage(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    final mirroredAuthArrow = find.descendant(
      of: find.byIcon(Icons.arrow_back),
      matching: find.byType(Transform),
    );
    expect(mirroredAuthArrow, findsOneWidget);
    expect(
      tester.widget<Transform>(mirroredAuthArrow).transform.entry(0, 0),
      -1,
    );
    final back = tester.getCenter(find.byIcon(Icons.arrow_back));
    final logo = tester.getCenter(find.byType(SafraLogo));
    expect(back.dx, greaterThan(logo.dx));
  });

  testWidgets('system notifications localize and authored text stays original', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: Column(
              children: [
                Text(
                  localizedNotificationTitle(
                    context,
                    'reservation_waitlisted',
                    'Reservation waitlisted',
                  ),
                ),
                Text(
                  localizedNotificationBody(
                    context,
                    'trip_cancelled',
                    "The trip 'Desert Trek' has been cancelled by the agency.",
                  ),
                ),
                Text(
                  localizedNotificationBody(
                    context,
                    'trip_announcement',
                    'Agency-authored update',
                  ),
                ),
                Text(
                  localizedNotificationBody(
                    context,
                    'reservation_submitted',
                    'Leila requested a place on Desert Trek.',
                  ),
                ),
                Text(
                  localizedNotificationBody(
                    context,
                    'reservation_submitted',
                    'ABCD1234 was submitted for Desert Trek.',
                  ),
                ),
                Text(
                  localizedNotificationBody(
                    context,
                    'reservation_confirmed',
                    'Safra Agency confirmed your reservation for Desert Trek.',
                  ),
                ),
                Text(localizedStatus(context, 'cancelled_by_traveler')),
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.text('الحجز على قائمة الانتظار'), findsOneWidget);
    expect(find.text('ألغت الوكالة الرحلة «Desert Trek».'), findsOneWidget);
    expect(find.text('Agency-authored update'), findsOneWidget);
    expect(find.text('طلب Leila مكانًا في رحلة Desert Trek.'), findsOneWidget);
    expect(find.textContaining('ABCD1234'), findsNothing);
    expect(
      find.text('أكدت Safra Agency حجزك في رحلة Desert Trek.'),
      findsOneWidget,
    );
    expect(find.text('ألغاه المسافر'), findsOneWidget);
  });

  testWidgets('reservation cancellation dialog uses Arabic copy', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showWithdrawReservationDialog(context, confirmed: true),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('طلب الإلغاء؟'), findsOneWidget);
    expect(find.text('الإبقاء على الحجز'), findsOneWidget);
  });
}
