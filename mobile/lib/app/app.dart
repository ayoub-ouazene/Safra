import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/safra_theme.dart';
import 'app_router.dart';
import 'session_gate.dart';

export 'session_gate.dart' show sessionGateProvider;

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = buildAppRouter(ref.watch(sessionGateProvider));
  ref.onDispose(router.dispose);
  return router;
});

class SafraApp extends ConsumerWidget {
  const SafraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Safra',
      theme: buildSafraTheme(),
      routerConfig: ref.watch(appRouterProvider),
      debugShowCheckedModeBanner: false,
    );
  }
}