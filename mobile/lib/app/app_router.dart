import 'package:go_router/go_router.dart';

import '../features/auth/domain/auth_session.dart';
import '../features/auth/presentation/auth_screens.dart';
import 'app.dart';
import '../features/search/presentation/search_screen.dart';
import '../features/traveler/presentation/traveler_flows.dart';

abstract final class SafraRoutes {
  static const welcome = '/welcome';
  static const roleSelection = '/auth/role';
  static const login = '/auth/login';
  static const travelerRegistration = '/auth/register/traveler';
  static const passwordRecovery = '/auth/forgot-password';
  static const explore = '/explore';
  static const search = '/search';
  static const filters = '/search/filters';
  static const reservations = '/reservations';
  static const notifications = '/notifications';
  static const profile = '/profile';
}

GoRouter createAppRouter({
  AuthSession session = const AuthSession.signedOut(),
}) {
  final publicRoutes = <RouteBase>[
    GoRoute(path: '/', builder: (_, _) => const WelcomeScreen()),
    GoRoute(
      path: SafraRoutes.welcome,
      builder: (_, _) => const WelcomeScreen(),
    ),
    GoRoute(
      path: SafraRoutes.roleSelection,
      builder: (_, _) => const RoleSelectionScreen(),
    ),
    GoRoute(path: SafraRoutes.login, builder: (_, _) => const LoginScreen()),
    GoRoute(
      path: SafraRoutes.travelerRegistration,
      builder: (_, _) => const TravelerRegistrationScreen(),
    ),
    GoRoute(
      path: SafraRoutes.passwordRecovery,
      builder: (_, _) => const PasswordRecoveryScreen(),
    ),
  ];

  final travelerRoutes = [
    GoRoute(
      path: SafraRoutes.explore,
      builder: (_, _) => const TravelerShell(initialIndex: 0),
    ),
    GoRoute(path: SafraRoutes.search, builder: (_, _) => const SearchScreen()),
    GoRoute(
      path: SafraRoutes.filters,
      builder: (_, _) => const FiltersScreen(),
    ),
    GoRoute(
      path: '/trips/:tripId',
      builder: (_, state) =>
          TripDetailScreen(tripId: state.pathParameters['tripId']!),
    ),

    GoRoute(
      path: '/trips/:tripId/book',
      builder: (_, state) =>
          DynamicRegistrationScreen(tripId: state.pathParameters['tripId']!),
    ),
    GoRoute(
      path: '/trips/:tripId/book/companions',
      builder: (_, state) =>
          CompanionScreen(tripId: state.pathParameters['tripId']!),
    ),
    GoRoute(
      path: SafraRoutes.reservations,
      builder: (_, _) => const TravelerShell(initialIndex: 1),
    ),
    GoRoute(
      path: '/reservations/:reservationId/submitted',
      builder: (_, state) => ReservationSubmittedScreen(
        reservationId: state.pathParameters['reservationId']!,
      ),
    ),
    GoRoute(
      path: '/reservations/:reservationId',
      builder: (_, state) => ReservationDetailScreen(
        reservationId: state.pathParameters['reservationId']!,
      ),
    ),
    GoRoute(
      path: '/reservations/:reservationId/withdraw',
      builder: (_, state) => WithdrawScreen(
        reservationId: state.pathParameters['reservationId']!,
      ),
    ),
    GoRoute(
      path: '/waitlist/:reservationId',
      builder: (_, state) => ReservationDetailScreen(
        reservationId: state.pathParameters['reservationId']!,
      ),
    ),
    GoRoute(
      path: '/trips/:tripId/announcements',
      builder: (_, state) => AnnouncementsScreen(
        tripId: state.pathParameters['tripId']!,
      ),
    ),
    GoRoute(
      path: SafraRoutes.notifications,
      builder: (_, _) => const TravelerShell(initialIndex: 2),
    ),
    GoRoute(
      path: SafraRoutes.profile,
      builder: (_, _) => const TravelerShell(initialIndex: 3),
    ),
  ];

  final agencyRoutes = [_page('/agency', 'Agency workspace', '/agency')];

  return GoRouter(
    initialLocation: SafraRoutes.welcome,
    redirect: (_, state) {
      final path = state.uri.path;
      final isPublic =
          path == '/' ||
          path.startsWith('/welcome') ||
          path.startsWith('/auth');
      final isTraveler =
          path == SafraRoutes.explore ||
          path.startsWith('/explore') ||
          path.startsWith('/search') ||
          path.startsWith('/trips') ||
          path.startsWith('/reservations') ||
          path.startsWith('/waitlist') ||
          path == SafraRoutes.notifications ||
          path == SafraRoutes.profile;
      final isAgency = path == '/agency' || path.startsWith('/agency/');
      if (isPublic) return null;
      if (!session.isAuthenticated) return SafraRoutes.login;
      if (isTraveler && !session.isTraveler) return '/agency';
      if (isAgency && !session.isAgencyOwner) return SafraRoutes.explore;
      return null;
    },
    routes: [...publicRoutes, ...travelerRoutes, ...agencyRoutes],
  );
}

GoRoute _page(String path, String title, String location) => GoRoute(
  path: path,
  builder: (_, _) => PlaceholderPage(title: title, location: location),
);
