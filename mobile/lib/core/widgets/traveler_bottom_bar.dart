import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'safra_bottom_bar.dart';

class TravelerBottomBar extends StatelessWidget {
  const TravelerBottomBar({
    super.key,
    this.selectedIndex = 0,
    this.onDestinationSelected,
  });

  final int selectedIndex;
  final ValueChanged<int>? onDestinationSelected;

  void _navigate(BuildContext context, int index) {
    if (onDestinationSelected != null) {
      onDestinationSelected!(index);
      return;
    }
    context.go('/traveler?tab=$index');
  }

  @override
  Widget build(BuildContext context) {
    return SafraBottomBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: (index) => _navigate(context, index),
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.explore_outlined),
          selectedIcon: Icon(Icons.explore),
          label: 'Explore',
        ),
        NavigationDestination(
          icon: Icon(Icons.bookmark_border),
          selectedIcon: Icon(Icons.bookmark),
          label: 'Bookings',
        ),
        NavigationDestination(
          icon: NotificationTabIcon(Icons.notifications_none),
          selectedIcon: NotificationTabIcon(Icons.notifications),
          label: 'Alerts',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          selectedIcon: Icon(Icons.person),
          label: 'Profile',
        ),
      ],
    );
  }
}
