import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_config.dart';
import '../data/models/profile_models.dart';
import 'api_providers.dart';

final identityProvider = FutureProvider<Identity?>((ref) async {
  if (!ApiConfig.useApi) return null;
  return ref.watch(profileRepositoryProvider).getIdentity();
});

final travelerProfileProvider = FutureProvider<TravelerProfile?>((ref) async {
  if (!ApiConfig.useApi) return null;
  return ref.watch(profileRepositoryProvider).getTravelerProfile();
});
