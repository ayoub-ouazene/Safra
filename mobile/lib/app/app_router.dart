import 'package:go_router/go_router.dart';

import '../features/agency/presentation/agency_pages.dart';
import '../features/welcome/welcome_page.dart';

GoRouter buildAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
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
