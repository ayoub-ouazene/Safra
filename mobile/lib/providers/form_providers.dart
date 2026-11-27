import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/network/api_config.dart';
import '../data/models/registration_models.dart';
import 'api_providers.dart';

final publicRegistrationFormProvider =
    FutureProvider.family<RegistrationForm?, String>((ref, tripId) async {
      if (!ApiConfig.useApi) return null;
      return ref.watch(formsRepositoryProvider).getPublicForm(tripId);
    });
