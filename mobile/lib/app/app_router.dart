import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/login_page.dart';
import '../features/auth/register_traveler_page.dart';
import '../features/filters/filter_page.dart';
import '../features/shell/traveler_shell.dart';
import '../features/trip_details/trip_details_page.dart';
import '../features/welcome/welcome_page.dart';

CustomTransitionPage<void> _pageTransition({
  required Widget child,
  required LocalKey key,
}) {
  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: const Duration(milliseconds: 260),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.025, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

GoRouter buildAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const WelcomePage()),
      GoRoute(
        path: '/login',
        pageBuilder: (context, state) =>
            _pageTransition(key: state.pageKey, child: const LoginPage()),
      ),
      GoRoute(
        path: '/register',
        pageBuilder: (context, state) => _pageTransition(
          key: state.pageKey,
          child: const RegisterTravelerPage(),
        ),
      ),
      GoRoute(
        path: '/traveler',
        pageBuilder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return _pageTransition(
            key: state.pageKey,
            child: TravelerShell(
              initialIndex: tab.clamp(0, 3),
              exploreFilters: state.uri.queryParameters,
            ),
          );
        },
        routes: [
          GoRoute(
            path: 'trip-details',
            pageBuilder: (context, state) => _pageTransition(
              key: state.pageKey,
              child: TripDetailsPage(
                tripId: state.uri.queryParameters['trip_id'] ?? '',
              ),
            ),
          ),
          GoRoute(
            path: 'filters',
            pageBuilder: (context, state) =>
                _pageTransition(key: state.pageKey, child: const FilterPage()),
          ),
          GoRoute(
            path: 'search-results',
            redirect: (context, state) {
              final params = Map<String, String>.from(
                state.uri.queryParameters,
              );
              params.remove('page');
              return Uri(path: '/traveler', queryParameters: params).toString();
            },
          ),
        ],
      ),
    ],
  );
}
