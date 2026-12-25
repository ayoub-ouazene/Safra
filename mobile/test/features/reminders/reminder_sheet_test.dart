import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/features/reminders/reminder_message.dart';
import 'package:mobile/features/reminders/reminder_sheet.dart';
import 'package:mobile/l10n/app_localizations.dart';

const message = ReminderMessage(
  campaignId: 'traveler_ticket',
  title: 'Your ticket is ready',
  body: 'Open your ticket and save it before your trip. Each confirmed participant has a separate ticket.',
  actionLabel: 'View my ticket',
  actionPath: '/traveler',
);

Widget app(
  Widget child, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) => MaterialApp(
  locale: locale,
  supportedLocales: const [Locale('en'), Locale('fr'), Locale('ar')],
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ],
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Scaffold(body: child),
);

void main() {
  testWidgets(
    'records an impression after drawing and returns the selected action',
    (tester) async {
      var impressions = 0;
      String? result;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showReminderSheet(
                  context,
                  message,
                  onShown: () async {
                    impressions++;
                    return true;
                  },
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );
      expect(impressions, 0);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(impressions, 1);
      expect(find.text(message.title), findsOneWidget);
      await tester.tap(find.text(message.actionLabel));
      await tester.pumpAndSettle();
      expect(result, 'clicked');
      expect(impressions, 1);
    },
  );

  for (final action in [
    ('Remind me later', 'snoozed'),
    ('Don’t show this again', 'never_again'),
  ]) {
    testWidgets('returns ${action.$2} without starting a feature', (
      tester,
    ) async {
      String? result;
      await tester.pumpWidget(
        app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showReminderSheet(
                  context,
                  message,
                  onShown: () async => true,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(action.$1));
      await tester.pumpAndSettle();
      expect(result, action.$2);
    });
  }

  testWidgets('dismisses a reminder whose server claim is no longer eligible', (
    tester,
  ) async {
    String? result;
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await showReminderSheet(
                context,
                message,
                onShown: () async => false,
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(result, 'abandoned');
    expect(find.text(message.title), findsNothing);
  });

  testWidgets('action buttons wait for acknowledgement', (tester) async {
    final acknowledgement = Completer<bool>();
    await tester.pumpWidget(
      app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () {
              showReminderSheet(
                context,
                message,
                onShown: () => acknowledgement.future,
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.byWidgetPredicate((widget) => widget is FilledButton),
          )
          .onPressed,
      isNull,
    );
    acknowledgement.complete(true);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.byWidgetPredicate((widget) => widget is FilledButton),
          )
          .onPressed,
      isNotNull,
    );
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
  });

  for (final locale in const [Locale('en'), Locale('fr'), Locale('ar')]) {
    testWidgets(
      'fits a narrow screen with large text in ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        const preview = ReminderMessage(
          campaignId: 'agency_checkin',
          title: 'هل أنتم مستعدون للانطلاق؟',
          body: 'امسح تذاكر المسافرين عبر سفرة وتابع من وصل منهم. أنت من يحدد وقت فتح تسجيل الحضور.',
          actionLabel: 'الانتقال إلى تسجيل الحضور',
          actionPath: '/agency',
          isTest: true,
        );
        await tester.pumpWidget(
          app(
            Builder(
              builder: (context) => TextButton(
                onPressed: () {
                  showReminderSheet(
                    context,
                    preview,
                    onShown: () async => true,
                  );
                },
                child: const Text('Open'),
              ),
            ),
            locale: locale,
            textScale: 1.5,
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final direction = Directionality.of(
          tester.element(find.text(preview.title)),
        );
        expect(
          direction,
          locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
        final label = AppLocalizations.of(
          tester.element(find.text(preview.title)),
        )!.reminderNeverAgain;
        final labelWidget = tester.widget<Text>(find.text(label));
        expect(labelWidget.maxLines, 1);
        expect(labelWidget.softWrap, isFalse);
        expect(
          tester.renderObject<RenderParagraph>(find.text(label)).size.height,
          greaterThan(0),
        );
      },
    );
  }
}
