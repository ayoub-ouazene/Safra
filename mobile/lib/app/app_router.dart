import 'package:go_router/go_router.dart';

import '../features/filters/filter_page.dart';
import '../features/search/search_results_page.dart';
import '../features/shell/traveler_shell.dart';
import '../features/trip_details/trip_details_page.dart';
import '../features/welcome/welcome_page.dart';

GoRouter buildAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const WelcomePage()),
      GoRoute(
        path: '/traveler',
        builder: (context, state) {
          final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '') ?? 0;
          return TravelerShell(initialIndex: tab.clamp(0, 3));
        },
        routes: [
          GoRoute(
            path: 'trip-details',
            builder: (context, state) => const TripDetailsPage(),
          ),
          GoRoute(
            path: 'filters',
            builder: (context, state) => const FilterPage(),
          ),
          GoRoute(
            path: 'search-results',
            builder: (context, state) =>
                SearchResultsPage(filters: state.uri.queryParameters),
          ),
        ],
      ),
    ],
  );
}
