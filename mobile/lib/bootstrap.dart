import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/app_providers.dart';
import 'core/config/app_config.dart';

Future<void> bootstrap({AppConfig? config}) async {
  WidgetsFlutterBinding.ensureInitialized();
  final resolvedConfig = config ?? AppConfig.development;
  runApp(
    ProviderScope(
      overrides: [appConfigProvider.overrideWithValue(resolvedConfig)],
      child: SafraApp(config: resolvedConfig),
    ),
  );
}
