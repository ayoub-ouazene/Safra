import 'package:go_router/go_router.dart';

import '../features/welcome/welcome_page.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/registration_page.dart';
import '../features/auth/presentation/role_selection_page.dart';
import '../features/auth/presentation/password_recovery_page.dart';

GoRouter buildAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const WelcomePage()),
      GoRoute(
        path: '/auth/role',
        builder: (context, state) => const RoleSelectionPage(),
      ),
      GoRoute(
        path: '/auth/login',
        builder: (context, state) =>
            const LoginPage(type: RegistrationType.traveler),
      ),
      GoRoute(
        path: '/auth/login/traveler',
        builder: (context, state) =>
            const LoginPage(type: RegistrationType.traveler),
      ),
      GoRoute(
        path: '/auth/login/agency',
        builder: (context, state) =>
            const LoginPage(type: RegistrationType.agency),
      ),
      GoRoute(
        path: '/auth/register/traveler',
        builder: (context, state) =>
            const RegistrationPage(type: RegistrationType.traveler),
      ),
      GoRoute(
        path: '/auth/register/agency',
        builder: (context, state) =>
            const RegistrationPage(type: RegistrationType.agency),
      ),
      GoRoute(
        path: '/auth/forgot-password',
        builder: (context, state) => const PasswordRecoveryPage(),
      ),
    ],
  );
}
