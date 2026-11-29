import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/auth_models.dart';
import 'api_providers.dart';

final sessionProvider = FutureProvider<SessionInfo?>((ref) async {
  final storage = ref.watch(tokenStorageProvider);
  final accessToken = await storage.readAccessToken();
  if (accessToken == null || accessToken.isEmpty) return null;

  try {
    return await ref.watch(authRepositoryProvider).session();
  } catch (_) {
    return null;
  }
});
