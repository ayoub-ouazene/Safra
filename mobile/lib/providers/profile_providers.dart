import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/profile_models.dart';
import 'api_providers.dart';

final identityProvider = FutureProvider.autoDispose<Identity>((ref) async {
  return ref.watch(profileRepositoryProvider).getIdentity();
});

final travelerProfileProvider = FutureProvider.autoDispose<TravelerProfile>((
  ref,
) async {
  return ref.watch(profileRepositoryProvider).getTravelerProfile();
});
