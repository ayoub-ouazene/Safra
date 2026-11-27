import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/safra_colors.dart';
import '../theme/safra_shapes.dart';
import '../theme/safra_typography.dart';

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
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Container(
        decoration: BoxDecoration(
          color: SafraColors.surface,
          borderRadius: SafraShapes.cardRadius,
          border: const Border.fromBorderSide(SafraShapes.border),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: (index) => _navigate(context, index),
          height: 62,
          backgroundColor: Colors.transparent,
          indicatorColor: SafraColors.sage,
          labelTextStyle: WidgetStatePropertyAll(
            SafraTypography.caption.copyWith(color: SafraColors.muted),
          ),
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
              icon: Icon(Icons.notifications_none),
              selectedIcon: Icon(Icons.notifications),
              label: 'Alerts',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
