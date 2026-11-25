import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/safra_theme.dart';
import 'app_router.dart';

class SafraApp extends ConsumerWidget {
  const SafraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Safra',
      theme: buildSafraTheme(),
      routerConfig: buildAppRouter(),
      debugShowCheckedModeBanner: false,
    );
  }
}
