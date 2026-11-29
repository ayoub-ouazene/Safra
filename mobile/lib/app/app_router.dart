import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../features/agency/presentation/agency_pages.dart';
import '../features/welcome/welcome_page.dart';
import 'session_gate.dart';

GoRouter buildAppRouter(SessionGate gate, {String initialLocation = '/'}) {
  return GoRouter(
    initialLocation: initialLocation,
    refreshListenable: gate,
    redirect: (context, state) {
      final path = state.uri.path;
      final agencyRoute = path == '/agency' || path.startsWith('/agency/');
      if (gate.state == SessionState.checking ||
          gate.state == SessionState.unavailable) {
        if (path == '/session') return null;
        return Uri(
          path: '/session',
          queryParameters: {if (agencyRoute) 'from': state.uri.toString()},
        ).toString();
      }
      if (path == '/session' || path == '/') {
        if (gate.state == SessionState.agency) {
          final from = Uri.tryParse(state.uri.queryParameters['from'] ?? '');
          if (from != null &&
              !from.hasScheme &&
              !from.hasAuthority &&
              from.path.startsWith('/agency/')) {
            return from.toString();
          }
          return '/agency';
        }
        return path == '/session' ? '/' : null;
      }
      return agencyRoute && gate.state != SessionState.agency ? '/' : null;
    },
    routes: [
      GoRoute(
        path: '/session',
        builder: (context, state) => ListenableBuilder(
          listenable: gate,
          builder: (context, _) => Scaffold(
            body: Center(
              child: gate.state == SessionState.unavailable
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Unable to verify your session. Check your connection.',
                        ),
                        TextButton(
                          onPressed: gate.check,
                          child: const Text('Retry'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
        ),
      ),
      GoRoute(path: '/', builder: (context, state) => const WelcomePage()),
      GoRoute(
        path: '/agency',
        builder: (context, state) => const AgencyDashboardPage(),
      ),
      GoRoute(
        path: '/agency/trips',
        builder: (context, state) => const AgencyTripsPage(),
      ),
      GoRoute(
        path: '/agency/trips/new',
        builder: (context, state) => const AgencyTripEditorPage(),
      ),
      GoRoute(
        path: '/agency/trips/:tripId',
        builder: (context, state) =>
            AgencyTripManagementPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/edit',
        builder: (context, state) =>
            AgencyTripEditorPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/requests',
        builder: (context, state) =>
            AgencyReservationsPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/reservations/:reservationId',
        builder: (context, state) => AgencyReservationDetailPage(
          reservationId: state.pathParameters['reservationId']!,
        ),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/participants',
        builder: (context, state) =>
            AgencyParticipantsPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/waiting-list',
        builder: (context, state) =>
            AgencyWaitingListPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/form',
        builder: (context, state) =>
            AgencyFormBuilderPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/form/preview',
        builder: (context, state) {
          final data = state.extra;
          if (data is! AgencyFormPreviewData) {
            return const AgencyFormBuilderPage(tripId: '');
          }
          return AgencyFormPreviewPage(data: data);
        },
      ),
      GoRoute(
        path: '/agency/trips/:tripId/announcements',
        builder: (context, state) =>
            AgencyAnnouncementPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/trips/:tripId/media',
        builder: (context, state) =>
            AgencyMediaPage(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: '/agency/alerts',
        builder: (context, state) => const AgencyAlertsPage(),
      ),
      GoRoute(
        path: '/agency/profile',
        builder: (context, state) => const AgencyProfilePage(),
      ),
    ],
  );
}
