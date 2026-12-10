import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/network/api_client.dart';
import 'package:mobile/data/models/auth_models.dart';
import 'package:mobile/data/repositories/auth_repository.dart';
import 'package:mobile/features/auth/auth_cubit.dart';

void main() {
  late _FakeAuthRepository repository;
  late AuthCubit cubit;

  setUp(() {
    repository = _FakeAuthRepository();
    cubit = AuthCubit(repository);
  });

  tearDown(() => cubit.close());

  test('emits submitting then succeeded for login', () async {
    final states = <AuthState>[];
    final subscription = cubit.stream.listen(states.add);

    await cubit.signIn(email: 'traveler@example.com', password: 'secret');
    await Future<void>.delayed(Duration.zero);

    expect(states.map((state) => state.status), [
      AuthStatus.submitting,
      AuthStatus.succeeded,
    ]);
    expect(repository.loginCalls, 1);
    await subscription.cancel();
  });

  test('keeps agency validation details visible', () async {
    repository.agencyError = const ApiException(
      'Invalid agency details',
      422,
      details: [
        {
          'location': ['body', 'agency_name'],
          'message': 'Required',
        },
      ],
    );

    await cubit.registerAgency(
      email: 'agency@example.com',
      password: 'secret',
      agencyName: 'Agency',
      contactPhoneE164: '+213555123456',
    );

    expect(cubit.state.status, AuthStatus.failed);
    expect(cubit.state.errorMessage, 'agency name: Required');
    expect(cubit.state.operation, AuthOperation.registerAgency);
  });
}

class _FakeAuthRepository extends AuthRepository {
  _FakeAuthRepository() : super(Dio());

  int loginCalls = 0;
  ApiException? agencyError;

  @override
  Future<AuthResponse> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;
    return const AuthResponse(
      accessToken: 'access',
      refreshToken: 'refresh',
      tokenType: 'bearer',
      expiresIn: 3600,
      accountType: 'traveler',
    );
  }

  @override
  Future<AuthResponse> registerAgency({
    required String email,
    required String password,
    required String agencyName,
    required String contactPhoneE164,
    String? wilayaCode,
    String? city,
    String? address,
    String? description,
    String? website,
  }) async {
    final error = agencyError;
    if (error != null) throw error;
    return const AuthResponse(
      accessToken: 'access',
      refreshToken: 'refresh',
      tokenType: 'bearer',
      expiresIn: 3600,
      accountType: 'agency',
    );
  }
}
