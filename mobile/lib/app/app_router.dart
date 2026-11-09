import 'package:go_router/go_router.dart';

import '../features/auth/domain/auth_session.dart';
import 'app.dart';

abstract final class SafraRoutes {
  static const welcome = '/welcome';
  static const roleSelection = '/auth/role';
  static const login = '/auth/login';
  static const travelerRegistration = '/auth/register/traveler';
  static const passwordRecovery = '/auth/forgot-password';
  static const explore = '/explore';
  static const search = '/search';
  static const reservations = '/reservations';
  static const notifications = '/notifications';
  static const profile = '/profile';
}

GoRouter createAppRouter({
  AuthSession session = const AuthSession.signedOut(),
}) {
  final publicRoutes = <RouteBase>[
    _page('/', 'Welcome', SafraRoutes.welcome),
    _page(SafraRoutes.welcome, 'Welcome', SafraRoutes.welcome),
    _page(
      SafraRoutes.roleSelection,
      'Choose account type',
      SafraRoutes.roleSelection,
    ),
    _page(SafraRoutes.login, 'Sign in', SafraRoutes.login),
    _page(
      SafraRoutes.travelerRegistration,
      'Traveler registration',
      SafraRoutes.travelerRegistration,
    ),
    _page(
      SafraRoutes.passwordRecovery,
      'Password recovery',
      SafraRoutes.passwordRecovery,
    ),
  ];

  final travelerRoutes = [
    GoRoute(
      path: SafraRoutes.explore,
      builder: (_, _) => const TravelerShell(initialIndex: 0),
    ),
    _page(SafraRoutes.search, 'Search', SafraRoutes.search),
    _page('/trips/:tripId', 'Trip details', '/trips/:tripId'),
    _page('/trips/:tripId/book', 'Booking form', '/trips/:tripId/book'),
    _page(
      '/trips/:tripId/book/companions',
      'Companions',
      '/trips/:tripId/book/companions',
    ),
    GoRoute(
      path: SafraRoutes.reservations,
      builder: (_, _) => const TravelerShell(initialIndex: 1),
    ),
    _page(
      '/reservations/:reservationId',
      'Reservation details',
      '/reservations/:reservationId',
    ),
    _page(
      '/reservations/:reservationId/withdraw',
      'Withdraw reservation',
      '/reservations/:reservationId/withdraw',
    ),
    _page('/waitlist/:reservationId', 'Waitlist', '/waitlist/:reservationId'),
    _page(
      '/trips/:tripId/announcements',
      'Trip announcements',
      '/trips/:tripId/announcements',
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
