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

  testWidgets('empty reviews take no space on the RTL profile', (tester) async {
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
    final card = find.byType(AgencyReviewsCard);
    final l10n = AppLocalizations.of(tester.element(card))!;
    expect(find.text(l10n.reviewsEmpty), findsNothing);
    expect(find.text(l10n.reviewsTitle), findsNothing);
    expect(tester.getSize(card).height, 0);
  });

  testWidgets('the public profile shows reviews when available', (
    tester,
  ) async {
    final api = SessionBackend(
      (_) => (
        200,
        {
          'total': 1,
          'average': 5,
          'items': [
            {'rating': 5, 'comment': 'Great organizers'},
          ],
        },
      ),
    );
    addTearDown(api.client.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(api.client)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: AgencyReviewsCard(agencyId: 'agency')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Agency reviews'), findsOneWidget);
    expect(find.text('Great organizers'), findsOneWidget);
  });
}
