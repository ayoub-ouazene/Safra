import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'safra_bottom_bar.dart';
import '../../l10n/l10n.dart';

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
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.explore_outlined),
          selectedIcon: const Icon(Icons.explore),
          label: context.l10n.explore,
        ),
        NavigationDestination(
          icon: const Icon(Icons.bookmark_border),
          selectedIcon: const Icon(Icons.bookmark),
          label: context.l10n.bookings,
        ),
        NavigationDestination(
          icon: NotificationTabIcon(Icons.notifications_none),
          selectedIcon: NotificationTabIcon(Icons.notifications),
          label: context.l10n.alerts,
        ),
        NavigationDestination(
          icon: const Icon(Icons.person_outline),
          selectedIcon: const Icon(Icons.person),
          label: context.l10n.profile,
        ),
      ],
    );
  }
}
