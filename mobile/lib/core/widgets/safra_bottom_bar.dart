import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/notification_providers.dart';

import '../theme/safra_colors.dart';
import '../theme/safra_shapes.dart';
import '../theme/safra_typography.dart';

class SafraBottomBar extends StatelessWidget {
  const SafraBottomBar({
    required this.selectedIndex,
    required this.destinations,
    required this.onDestinationSelected,
    super.key,
  });

  final int selectedIndex;
  final List<NavigationDestination> destinations;
  final ValueChanged<int> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: SafraColors.surface,
          borderRadius: SafraShapes.cardRadius,
          border: const Border.fromBorderSide(SafraShapes.border),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: onDestinationSelected,
          height: 62,
          backgroundColor: Colors.transparent,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final selected = states.contains(WidgetState.selected);
            return SafraTypography.caption.copyWith(
              color: selected ? SafraColors.primary : SafraColors.muted,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            );
          }),
          destinations: destinations,
        ),
      ),
    );
  }
}

class NotificationTabIcon extends ConsumerWidget {
  const NotificationTabIcon(this.icon, {super.key});
  final IconData icon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread =
        ref
            .watch(notificationsProvider)
            .valueOrNull
            ?.where((item) => !item.isRead)
            .length ??
        0;
    return Badge.count(
      count: unread,
      isLabelVisible: unread > 0,
      child: Icon(icon),
    );
  }
}
