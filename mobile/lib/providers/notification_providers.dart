import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_config.dart';
import '../data/models/notification_models.dart';
import 'api_providers.dart';

final notificationsProvider = FutureProvider<List<AppNotification>>((
  ref,
) async {
  if (!ApiConfig.useApi) return const [];
  return ref.watch(notificationsRepositoryProvider).list();
});
