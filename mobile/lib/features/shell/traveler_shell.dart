import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/startup_splash.dart';
import '../../core/state/load_cubit.dart';
import '../../core/widgets/traveler_bottom_bar.dart';
import '../explore/explore_page.dart';
import '../notifications/notifications_page.dart';
import '../profile/profile_page.dart';
import '../reservations/my_reservations_page.dart';
import '../shared_cubits.dart';

class TravelerShell extends StatefulWidget {
  const TravelerShell({
    super.key,
    this.initialIndex = 0,
    this.exploreFilters = const {},
  });

  final int initialIndex;
  final Map<String, String> exploreFilters;

  @override
  State<TravelerShell> createState() => _TravelerShellState();
}

class _TravelerShellState extends State<TravelerShell> {
  late int _selectedIndex = widget.initialIndex;

  @override
  void didUpdateWidget(covariant TravelerShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialIndex != oldWidget.initialIndex ||
        widget.exploreFilters['tab'] != oldWidget.exploreFilters['tab']) {
      _selectedIndex = widget.initialIndex;
      if (_selectedIndex == 1) context.read<ReservationsCubit>().refresh();
      if (_selectedIndex == 2) context.read<NotificationsCubit>().refresh();
      if (_selectedIndex == 3) {
        context.read<IdentityCubit>().refresh();
        context.read<TravelerProfileCubit>().refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    bool resolved(LoadState<dynamic> value) =>
        value.value != null || !value.isLoading;
    final selectedTabReady = switch (_selectedIndex) {
      1 => resolved(context.watch<ReservationsCubit>().current),
      2 => resolved(context.watch<NotificationsCubit>().current),
      3 =>
        resolved(context.watch<IdentityCubit>().current) &&
            resolved(context.watch<TravelerProfileCubit>().current),
      _ => false,
    };
    if (selectedTabReady) markStartupContentReady(context);
    return Scaffold(
      body: switch (_selectedIndex) {
        1 => const MyReservationsPage(),
        2 => const NotificationsPage(),
        3 => const ProfilePage(),
        _ => ExplorePage(initialFilters: widget.exploreFilters),
      },
      bottomNavigationBar: TravelerBottomBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          if (index == 1) context.read<ReservationsCubit>().refresh();
          if (index == 2) context.read<NotificationsCubit>().refresh();
          if (index == 3) {
            context.read<IdentityCubit>().refresh();
            context.read<TravelerProfileCubit>().refresh();
          }
          setState(() => _selectedIndex = index);
        },
      ),
    );
  }
}
