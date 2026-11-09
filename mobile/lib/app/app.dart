import 'package:flutter/material.dart';

import '../core/config/app_config.dart';
import '../core/theme/safra_theme.dart';
import 'app_router.dart';

final class SafraApp extends StatelessWidget {
  const SafraApp({super.key, required this.config});

  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Safra',
      debugShowCheckedModeBanner: false,
      theme: SafraTheme.light,
      routerConfig: createAppRouter(),
    );
  }
}

final class FoundationHomePage extends StatelessWidget {
  const FoundationHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Safra foundation ready')));
  }
}
