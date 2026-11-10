import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/theme/safra_theme.dart';
import '../features/auth/presentation/auth_providers.dart';
import '../features/explore/presentation/explore_screen.dart';
import '../features/traveler/presentation/traveler_flows.dart';
import 'app_router.dart';

final class SafraApp extends ConsumerWidget {
  const SafraApp({super.key, required this.config});
  final AppConfig config;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    return MaterialApp.router(
      title: 'Safra',
      debugShowCheckedModeBanner: false,
      theme: SafraTheme.light,
      routerConfig: createAppRouter(session: session),
    );
  }
}

final class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.title,
    required this.location,
  });

  final String title;
  final String location;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text('$title\n$location')),
    );
  }
}

final class TravelerShell extends StatefulWidget {
  const TravelerShell({super.key, required this.initialIndex});

  final int initialIndex;

  @override
  State<TravelerShell> createState() => _TravelerShellState();
}

final class _TravelerShellState extends State<TravelerShell> {
  late int _selectedIndex = widget.initialIndex;

  static const _destinations =
      <({String label, IconData icon, String location})>[
        (
          label: 'Explore',
          icon: Icons.explore_outlined,
          location: SafraRoutes.explore,
        ),
        (
          label: 'Bookings',
          icon: Icons.book_outlined,
          location: SafraRoutes.reservations,
        ),
        (
          label: 'Alerts',
          icon: Icons.notifications_none,
          location: SafraRoutes.notifications,
        ),
        (
          label: 'Profile',
          icon: Icons.person_outline,
          location: SafraRoutes.profile,
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final destination = _destinations[_selectedIndex];
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/branding/safra_mini_logo.png', height: 28),
            const SizedBox(width: 10),
            Text(destination.label),
          ],
        ),
      ),
      body: switch (_selectedIndex) {
        0 => const ExploreScreen(),
        1 => const ReservationsScreen(),
        2 => const NotificationsScreen(),
        3 => const ProfileScreen(),
        _ => const SizedBox.shrink(),
      },
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          if (index != widget.initialIndex) {
            context.go(_destinations[index].location);
          }
        },
        destinations: [
          for (final item in _destinations)
            NavigationDestination(icon: Icon(item.icon), label: item.label),
        ],
      ),
    );
  }
}
