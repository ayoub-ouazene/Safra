import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:mobile/data/models/profile_models.dart';
import 'package:mobile/data/repositories/profile_repository.dart';
import 'package:mobile/features/profile/profile_page.dart';

import '../support/test_services.dart';

class _PendingProfileRepository extends ProfileRepository {
  _PendingProfileRepository() : super(Dio());

  bool attempted = false;
  final updateCompleter = Completer<TravelerProfile>();

  @override
  Future<TravelerProfile> updateTravelerProfile({
    String? fullName,
    String? homeWilayaCode,
    String? homeCity,
    String? phone,
    String? dateOfBirth,
  }) {
    attempted = true;
    return updateCompleter.future;
  }
}

void main() {
  testWidgets(
    'profile save completing after navigation does not access a disposed widget',
    (tester) async {
      final repository = _PendingProfileRepository();
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const ProfilePage()),
          GoRoute(
            path: '/traveler/profile/edit',
            builder: (_, _) => const TravelerEditProfilePage(),
          ),
          GoRoute(
            path: '/away',
            builder: (_, _) => const Scaffold(body: Text('Away')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        testTree(
          services: TestServices(
            loadIdentity: () async => const Identity(
              userId: 'user',
              accountType: 'traveler',
              accountStatus: 'active',
              email: 'traveler@example.test',
            ),
            loadTravelerProfile: () async =>
                const TravelerProfile(fullName: 'Traveler'),
            profileRepository: repository,
          ),
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change information'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).last, const Offset(0, -550));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save profile'));
      await tester.pump();

      expect(repository.attempted, isTrue);
      router.go('/away');
      await tester.pumpAndSettle();
      repository.updateCompleter.complete(
        const TravelerProfile(fullName: 'Updated'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Away'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
