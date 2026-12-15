import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/network/api_client.dart';
import '../../data/repositories/auth_repository.dart';

enum AuthOperation { signIn, registerTraveler, registerAgency }

enum AuthStatus { idle, submitting, succeeded, failed }

@immutable
class AuthState {
  const AuthState({
    this.status = AuthStatus.idle,
    this.operation,
    this.errorMessage,
  });

  final AuthStatus status;
  final AuthOperation? operation;
  final String? errorMessage;

  bool get isSubmitting => status == AuthStatus.submitting;

  @override
  bool operator ==(Object other) =>
      other is AuthState &&
      (status, operation, errorMessage) ==
          (other.status, other.operation, other.errorMessage);

  @override
  int get hashCode => Object.hash(status, operation, errorMessage);
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState());

  final AuthRepository _repository;

  Future<void> signIn({required String email, required String password}) =>
      _run(
        AuthOperation.signIn,
        'Unable to sign in. Please try again.',
        () => _repository.login(email: email, password: password),
      );

  Future<void> registerTraveler({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phone,
    required String dateOfBirth,
    required String wilaya,
  }) => _run(
    AuthOperation.registerTraveler,
    'Registration could not be completed.',
    () => _repository.registerTraveler(
      email: email,
      password: password,
      firstName: firstName,
      lastName: lastName,
      phone: phone,
      dateOfBirth: dateOfBirth,
      wilaya: wilaya,
    ),
  );

  Future<void> registerAgency({
    required String email,
    required String password,
    required String agencyName,
    required String contactPhoneE164,
    String? wilayaCode,
    String? city,
    String? address,
    String? description,
    String? website,
  }) => _run(
    AuthOperation.registerAgency,
    'Registration could not be completed.',
    () => _repository.registerAgency(
      email: email,
      password: password,
      agencyName: agencyName,
      contactPhoneE164: contactPhoneE164,
      wilayaCode: wilayaCode,
      city: city,
      address: address,
      description: description,
      website: website,
    ),
  );

  Future<void> _run(
    AuthOperation operation,
    String fallback,
    Future<Object?> Function() action,
  ) async {
    if (isClosed || state.isSubmitting) return;
    emit(AuthState(status: AuthStatus.submitting, operation: operation));
    try {
      await action();
      if (isClosed) return;
      emit(AuthState(status: AuthStatus.succeeded, operation: operation));
    } on ApiException catch (error) {
      if (isClosed) return;
      emit(
        AuthState(
          status: AuthStatus.failed,
          operation: operation,
          errorMessage: _message(error, operation),
        ),
      );
    } catch (_) {
      if (isClosed) return;
      emit(
        AuthState(
          status: AuthStatus.failed,
          operation: operation,
          errorMessage: fallback,
        ),
      );
    }
  }

  String _message(ApiException error, AuthOperation operation) {
    if (operation != AuthOperation.registerAgency) return error.message;
    final details = error.details;
    final fields = details is List
        ? details
              .whereType<Map>()
              .map((item) {
                final location = item['location'];
                final name = location is List && location.isNotEmpty
                    ? location.last.toString().replaceAll('_', ' ')
                    : 'Field';
                return '$name: ${item['message']}';
              })
              .join('\n')
        : '';
    return fields.isEmpty ? error.message : fields;
  }
}
