import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/theme/safra_theme.dart';
import '../l10n/app_localizations.dart';
import '../l10n/l10n.dart';
import '../features/notifications/push_controller.dart';
import 'app_router.dart';
import 'locale_controller.dart';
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
    final router = ref.watch(appRouterProvider);
    ref.watch(pushControllerProvider).attachRouter(router);
    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.uiSafra,
      theme: buildSafraTheme(),
      locale: ref.watch(localeControllerProvider),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      debugShowCheckedModeBanner: false,
    );
  }
}
