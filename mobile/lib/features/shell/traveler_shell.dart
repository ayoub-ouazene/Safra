import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../providers/reservation_providers.dart';
import '../../providers/notification_providers.dart';
import '../../providers/profile_providers.dart';
import '../../app/startup_splash.dart';

import '../../core/widgets/traveler_bottom_bar.dart';
import '../../core/widgets/double_back_to_exit.dart';
import '../explore/explore_page.dart';
import '../notifications/notifications_page.dart';
import '../profile/profile_page.dart';
import '../reservations/my_reservations_page.dart';

class TravelerShell extends ConsumerStatefulWidget {
  const TravelerShell({
    super.key,
    this.initialIndex = 0,
    this.exploreFilters = const {},
  });

  final int initialIndex;
  final Map<String, String> exploreFilters;

  @override
  ConsumerState<TravelerShell> createState() => _TravelerShellState();
}

class _TravelerShellState extends ConsumerState<TravelerShell> {
  late int _selectedIndex = widget.initialIndex;

  @override
  void didUpdateWidget(covariant TravelerShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialIndex != oldWidget.initialIndex ||
        widget.exploreFilters['tab'] != oldWidget.exploreFilters['tab']) {
      _selectedIndex = widget.initialIndex;
      if (_selectedIndex == 1) ref.invalidate(myReservationsProvider);
      if (_selectedIndex == 2) ref.invalidate(notificationsProvider);
      if (_selectedIndex == 3) {
        ref.invalidate(identityProvider);
        ref.invalidate(travelerProfileProvider);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool resolved(AsyncValue<dynamic> value) =>
        value.valueOrNull != null || !value.isLoading;
    final selectedTabReady = switch (_selectedIndex) {
      1 => resolved(ref.watch(myReservationsProvider)),
      2 => resolved(ref.watch(notificationsProvider)),
      3 =>
        resolved(ref.watch(identityProvider)) &&
            resolved(ref.watch(travelerProfileProvider)),
      _ => false,
    };
    if (selectedTabReady) markStartupContentReady(ref, context);
    return DoubleBackToExit(
      resetKey: _selectedIndex,
      child: Scaffold(
        body: switch (_selectedIndex) {
          1 => const MyReservationsPage(),
          2 => const NotificationsPage(),
          3 => const ProfilePage(),
          _ => ExplorePage(initialFilters: widget.exploreFilters),
        },
        bottomNavigationBar: TravelerBottomBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            if (index == 1) ref.invalidate(myReservationsProvider);
            if (index == 2) ref.invalidate(notificationsProvider);
            if (index == 3) {
              ref.invalidate(identityProvider);
              ref.invalidate(travelerProfileProvider);
            }
            setState(() => _selectedIndex = index);
          },
        ),
      ),
    );
  }
}
