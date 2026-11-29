import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/theme/safra_theme.dart';
import 'app_router.dart';
import 'session_gate.dart';
import '../providers/api_providers.dart';

final sessionGateProvider = Provider<SessionGate>((ref) {
  final gate = SessionGate(
    ref.read(tokenStorageProvider),
    ref.read(authRepositoryProvider),
  );
  ref.onDispose(gate.dispose);
  return gate;
});

class SafraApp extends ConsumerStatefulWidget {
  const SafraApp({super.key});

  @override
  ConsumerState<SafraApp> createState() => _SafraAppState();
}

class _SafraAppState extends ConsumerState<SafraApp> {
  late final GoRouter router;

  @override
  void initState() {
    super.initState();
    router = buildAppRouter(ref.read(sessionGateProvider));
  }

  @override
  void dispose() {
    router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp.router(
    title: 'Safra',
    theme: buildSafraTheme(),
    routerConfig: router,
    debugShowCheckedModeBanner: false,
  );
}
