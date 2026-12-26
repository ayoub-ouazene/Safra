import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client_provider.dart';
import 'package:mobile/features/reviews/agency_reviews.dart';
import 'package:mobile/l10n/app_localizations.dart';

import '../support/session_backend.dart';

void main() {
  testWidgets(
    'a traveler can edit a saved rating and clear the public comment',
    (tester) async {
      Map<String, dynamic>? submitted;
      final api = SessionBackend((request) {
        expect(request.path, '/me/reservations/mine/agency-review');
        if (request.method == 'PUT') {
          submitted = Map<String, dynamic>.from(request.data as Map);
          return (200, submitted);
        }
        return (200, {'rating': 3, 'comment': 'My first review'});
      });
      await tester.pumpWidget(
        ProviderScope(
          overrides: [apiClientProvider.overrideWithValue(api.client)],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => const AgencyReviewEditor(
                    reservationId: 'mine',
                    agencyId: 'agency',
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Edit your review'), findsOneWidget);
      expect(find.text('My first review'), findsOneWidget);
      await tester.tap(find.byTooltip('5 out of 5 stars'));
      await tester.enterText(find.byType(TextField), '');
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(submitted, {'rating': 5, 'comment': ''});
      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets('public empty state is localized in RTL', (tester) async {
    final api = SessionBackend((request) {
      expect(request.path, '/agencies/agency/reviews');
      return (200, {'total': 0, 'average': null, 'items': []});
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api.client)],
        child: const MaterialApp(
          locale: Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AgencyReviewsCard(agencyId: 'agency')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final empty = find.text('لا توجد تقييمات بعد');
    expect(empty, findsOneWidget);
    expect(Directionality.of(tester.element(empty)), TextDirection.rtl);
  });
}
