import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/safra_theme.dart';
import 'app_router.dart';
import 'session_gate.dart';

final appRouterProvider = Provider((ref) {
  final router = buildAppRouter(ref.watch(sessionGateProvider.notifier));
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
