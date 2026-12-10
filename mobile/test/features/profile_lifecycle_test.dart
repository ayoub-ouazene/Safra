import 'package:go_router/go_router.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/profile_models.dart';
import 'package:mobile/data/repositories/profile_repository.dart';
import 'package:mobile/features/profile/profile_page.dart';
import 'package:mobile/features/profile/profile_cubit.dart';
import 'package:mobile/features/agency/agency_catalog_cubit.dart';
import 'package:mobile/features/agency/agency_catalogs.dart';
import 'package:mobile/app/locale_controller.dart';

class _PendingProfileRepository extends ProfileRepository {
  _PendingProfileRepository() : super(Dio());

  final updateCompleter = Completer<TravelerProfile>();

  @override
  Future<Identity> getIdentity() async => const Identity(
    userId: 'user',
    accountType: 'traveler',
    accountStatus: 'active',
    email: 'traveler@example.test',
  );

  @override
  Future<TravelerProfile> getTravelerProfile() async =>
      const TravelerProfile(fullName: 'Traveler');

  @override
  Future<TravelerProfile> updateTravelerProfile({
    String? fullName,
    String? homeWilayaCode,
    String? homeCity,
    String? phone,
    String? dateOfBirth,
  }) => updateCompleter.future;
}

void main() {
  testWidgets('profile save completing after navigation does not access ref', (
    tester,
  ) async {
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
      ProviderScope(
        child: BlocProvider(
          create: (_) => ProfileCubit(repository),
          child: BlocProvider(
            create: (_) => AgencyCatalogCubit(
              wilayaLoader: () async => [
                const AgencyCatalogOption(code: '16', label: 'Algiers'),
              ],
              categoryLoader: () async => [],
            )..load(),
            child: BlocProvider(
              create: (_) => LocaleController(null),
              child: MaterialApp.router(routerConfig: router),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change information'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pump();

    router.go('/away');
    await tester.pumpAndSettle();
    repository.updateCompleter.complete(
      const TravelerProfile(fullName: 'Updated'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Away'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
