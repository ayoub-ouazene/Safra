# Safra Sprint 1 | Cubit presentation reference

Follow one sign-in from the form to the repository, then explain how the verified session opens the correct dashboard. All excerpts below come from the migration working tree. Line numbers start at 1 and include both endpoints.

## 1. Packages

[`mobile/pubspec.yaml`, line 15](mobile/pubspec.yaml#L15)

```yaml
  flutter_bloc: ^9.1.2
```

[`mobile/pubspec.yaml`, line 32](mobile/pubspec.yaml#L32)

```yaml
  bloc_test: ^10.0.0
```

The first entry belongs to `dependencies`, the second to `dev_dependencies`. The lockfile resolves Flutter Bloc 9.1.3 and bloc_test 10.0.2. Flutter Bloc exports Cubit and the Flutter widgets. The tests use bloc_test to assert the order of emitted states.

## 2. What the screen can show

[`mobile/lib/features/auth/auth_cubit.dart`, lines 7-23](mobile/lib/features/auth/auth_cubit.dart#L7-L23)

```dart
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
```

`AuthState` records the operation, its progress and an optional message. The button reads `isSubmitting` to prevent duplicate taps. Passwords and tokens stay out of UI state.

## 3. The Cubit calls the repository

[`mobile/lib/features/auth/auth_cubit.dart`, lines 35-45](mobile/lib/features/auth/auth_cubit.dart#L35-L45)

```dart
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository) : super(const AuthState());

  final AuthRepository _repository;

  Future<void> signIn({required String email, required String password}) =>
      _run(
        AuthOperation.signIn,
        'Unable to sign in. Please try again.',
        () => _repository.login(email: email, password: password),
      );
```

The page owns this Cubit. It passes the existing `AuthRepository` to the constructor. The sign-in method supplies the repository operation and the fallback message to a helper shared with both registration forms. Dio and secure storage stay below the Cubit.

## 4. Progress, success and failure

[`mobile/lib/features/auth/auth_cubit.dart`, lines 95-125](mobile/lib/features/auth/auth_cubit.dart#L95-L125)

```dart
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
```

The first emission starts the loading indicator. A completed request emits success. The API error branch retains field-specific feedback, and other failures use the fallback message. The guard after the await prevents a late result from updating a closed page.

**Important distinction for the presentation.** A successful form submission means credentials were saved. The separate `SessionCubit` verifies the account and controls role-based redirects. A role claimed by the login response alone cannot open the agency portal.

## 5. Rendering the login form

[`mobile/lib/features/auth/login_page.dart`, lines 35-47](mobile/lib/features/auth/login_page.dart#L35-L47)

```dart
  Future<void> _submit() async {
    if (_auth.state.isSubmitting || !_formKey.currentState!.validate()) return;
    await _auth.signIn(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    bloc: _auth,
    builder: (context, state) => _form(context, state),
  );
```

Form validation stays in the widget. `BlocBuilder` passes each new state to the existing layout so the button and error banner update without a new route.

## 6. A one-time UI effect

[`mobile/lib/features/auth/register_agency_page.dart`, lines 70-82](mobile/lib/features/auth/register_agency_page.dart#L70-L82)

```dart
  @override
  Widget build(BuildContext context) => BlocConsumer<AuthCubit, AuthState>(
    listener: (context, state) {
      if (state.status == AuthStatus.failed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _errorKey.currentContext;
          if (target != null) Scrollable.ensureVisible(target);
        });
      }
    },
    bloc: _auth,
    builder: (context, state) => _form(context, state),
  );
```

The agency form is long. `BlocConsumer` renders the form and scrolls to a failure after the error widget has been laid out. A normal rebuild does not repeat the scroll.

## 7. Sharing a Cubit across screens

[`mobile/lib/app/dependencies.dart`, lines 95-101](mobile/lib/app/dependencies.dart#L95-L101)

```dart
            BlocProvider(
              create: (c) => ReservationsCubit(
                c.read<ReservationsRepository>(),
                services.myReservations,
                services.changes,
              ),
            ),
```

Inside `MultiBlocProvider`, this registration supplies the reservation repository, list loader and cache notifications. Trip details and Bookings share the current list. Flutter Bloc closes the Cubit when its owning provider leaves the tree. Page-specific resources use a shorter lifetime.

## 8. Offline reads and safe refresh

[`mobile/lib/core/state/load_cubit.dart`, lines 130-149](mobile/lib/core/state/load_cubit.dart#L130-L149)

```dart
  Future<void> _load(int generation) async {
    emit(LoadState<T>.loading(state, generation));
    try {
      final result = await _fetch();
      if (!isClosed && generation == _generation) {
        emit(LoadState<T>.loaded(result, generation));
      }
    } catch (error, stack) {
      if (isClosed || generation != _generation) return;
      final status = switch (error) {
        ApiException e => e.statusCode,
        DioException e => e.response?.statusCode,
        _ => null,
      };
      final denied = const {401, 403, 404, 410}.contains(status);
      emit(
        LoadState<T>.failed(error, stack, denied ? null : state, generation),
      );
    }
  }
```

`ReservationsCubit` inherits this method. The repository decides whether to read from the network or Drift. During a refresh the previous list can stay visible. A later request or account reset changes the generation, so an older response cannot overwrite the new state. Revoked or missing records lose their previous values.

**Demo sequence.** Log in with a test traveler, open Bookings online, then reopen the saved list in airplane mode. Restore connectivity and show the refreshed list. Switch to an agency account and show the isolated dashboard. Use approved test accounts and avoid exposing real customer information.
