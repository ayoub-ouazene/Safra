import 'package:go_router/go_router.dart';

import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:mobile/features/agency/agency_catalog_cubit.dart';
import 'package:mobile/features/agency/agency_catalogs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/models/profile_models.dart';
import 'package:mobile/data/repositories/profile_repository.dart';
import 'package:mobile/features/profile/profile_page.dart';
import 'package:mobile/features/profile/profile_cubit.dart';
import 'package:mobile/app/locale_controller.dart';

typedef _ProfileUpdate = Future<TravelerProfile> Function({
  String? fullName,
  String? homeWilayaCode,
  String? homeCity,
  String? phone,
  String? dateOfBirth,
});

class _ProfileRepositoryFake extends ProfileRepository {
  _ProfileRepositoryFake({
    required this.identity,
    required this.profile,
    this.update,
  }) : super(Dio());

  final Future<Identity> Function() identity;
  final Future<TravelerProfile> Function() profile;
  final _ProfileUpdate? update;

  @override
  Future<Identity> getIdentity() => identity();

  @override
  Future<TravelerProfile> getTravelerProfile() => profile();

  @override
  Future<TravelerProfile> updateTravelerProfile({
    String? fullName,
    String? homeWilayaCode,
    String? homeCity,
    String? phone,
    String? dateOfBirth,
  }) {
    final update = this.update;
    if (update == null) throw StateError('No profile update configured');
    return update(
      fullName: fullName,
      homeWilayaCode: homeWilayaCode,
      homeCity: homeCity,
      phone: phone,
      dateOfBirth: dateOfBirth,
    );
  }
}

class _Transport implements HttpClientAdapter {
  Map<String, dynamic>? submitted;
  bool fail = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    submitted = Map<String, dynamic>.from(options.data as Map);
    return ResponseBody.fromString(
      jsonEncode(
        fail
            ? {'error': 'offline'}
            : {
                'full_name': submitted!['full_name'],
                'home_city': submitted!['home_city'],
              },
      ),
      fail ? 503 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  testWidgets('traveler profile reveals details and settings together', (
    tester,
  ) async {
    final pending = Completer<TravelerProfile>();
    await tester.pumpWidget(
      ProviderScope(
        child: BlocProvider(
          create: (_) => ProfileCubit(
            _ProfileRepositoryFake(
              identity: () async => const Identity(
                userId: 'user',
                accountType: 'traveler',
                accountStatus: 'active',
                email: 'traveler@example.test',
              ),
              profile: () => pending.future,
            ),
          ),
          child: BlocProvider(
            create: (_) => AgencyCatalogCubit(
              wilayaLoader: () async => [
                const AgencyCatalogOption(code: '16', label: 'Algiers'),
              ],
              categoryLoader: () async => [],
            )..load(),
            child: BlocProvider(
              create: (_) => LocaleController(null),
              child: const MaterialApp(home: ProfilePage()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Device settings'), findsNothing);
    pending.complete(const TravelerProfile(fullName: 'Leila'));
    await tester.pumpAndSettle();
    expect(find.text('Leila'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.text('Device settings'), findsOneWidget);
  });

  testWidgets('profile retry loads actual identity without fallback', (
    tester,
  ) async {
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: BlocProvider(
          create: (_) => ProfileCubit(
            _ProfileRepositoryFake(
              identity: () async => const Identity(
                userId: 'user',
                accountType: 'traveler',
                accountStatus: 'active',
                email: 'traveler@example.test',
              ),
              profile: () async {
                if (attempts++ == 0) throw StateError('offline');
                return const TravelerProfile(fullName: 'Actual traveler');
              },
            ),
          ),
          child: BlocProvider(
            create: (_) => AgencyCatalogCubit(
              wilayaLoader: () async => [
                const AgencyCatalogOption(code: '16', label: 'Algiers'),
              ],
              categoryLoader: () async => [],
            )..load(),
            child: BlocProvider(
              create: (_) => LocaleController(null),
              child: const MaterialApp(home: ProfilePage()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Profile details are unavailable'),
      findsOneWidget,
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Actual traveler'), findsOneWidget);
    expect(find.text('traveler@example.test'), findsOneWidget);
  });

  testWidgets('profile validates name and preserves edits on save failure', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(420, 1050));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final transport = _Transport()..fail = true;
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
    final dio = Dio()..httpClientAdapter = transport;
    await tester.pumpWidget(
      ProviderScope(
        child: BlocProvider(
          create: (_) => ProfileCubit(
            _ProfileRepositoryFake(
              identity: () async => const Identity(
                userId: 'user',
                accountType: 'traveler',
                accountStatus: 'active',
                email: 'traveler@example.test',
              ),
              profile: () async => TravelerProfile(
                fullName: transport.fail
                    ? 'Actual traveler'
                    : transport.submitted!['full_name'],
                homeWilayaCode: '16',
                homeCity: 'Algiers',
              ),
              update: ProfileRepository(dio).updateTravelerProfile,
            ),
          ),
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
    expect(find.byType(TextFormField), findsNothing);
    await tester.tap(find.text('Change information'));
    await tester.pumpAndSettle();
    expect(find.byType(TravelerEditProfilePage), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byType(TextFormField).first)
          .controller!
          .text,
      'Actual traveler',
    );
    await tester.enterText(find.byType(TextFormField).first, 'Discarded');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Actual traveler'), findsOneWidget);
    expect(transport.submitted, isNull);
    await tester.tap(find.text('Change information'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '   ');
    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your full name.'), findsOneWidget);
    expect(transport.submitted, isNull);
    await tester.enterText(find.byType(TextFormField).first, ' Updated name ');
    await tester.enterText(find.byType(TextFormField).last, '');
    await tester.ensureVisible(find.text('Save profile'));
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(transport.submitted, {
      'full_name': 'Updated name',
      'home_city': '',
      'home_wilaya_code': '16',
    });
    expect(find.textContaining('Profile was not saved'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    transport.fail = false;
    await tester.tap(find.text('Save profile'));
    await tester.pumpAndSettle();
    expect(find.byType(TravelerEditProfilePage), findsNothing);
    expect(find.text('Updated name'), findsOneWidget);
  });
}
