import 'package:go_router/go_router.dart';

import '../features/welcome/welcome_page.dart';

GoRouter buildAppRouter() {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => const WelcomePage()),
    ],
  );
}
