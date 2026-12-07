import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/models/registration_models.dart';
import 'api_providers.dart';

final publicRegistrationFormProvider = FutureProvider.autoDispose
    .family<RegistrationForm?, String>((ref, tripId) async {
      return ref.watch(formsRepositoryProvider).getPublicForm(tripId);
    });
