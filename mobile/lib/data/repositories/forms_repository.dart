import 'package:dio/dio.dart';

import '../models/registration_models.dart';

class FormsRepository {
  const FormsRepository(this._dio);

  final Dio _dio;

  Future<RegistrationForm> getPublicForm(String tripId) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/trips/$tripId/registration-form',
    );
    return RegistrationForm.fromJson(response.data!);
  }
}
