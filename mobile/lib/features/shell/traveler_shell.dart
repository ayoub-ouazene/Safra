import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/widgets/traveler_bottom_bar.dart';
import '../explore/explore_page.dart';
import '../notifications/notifications_page.dart';
import '../profile/profile_page.dart';
import '../reservations/my_reservations_page.dart';

class TravelerShell extends StatefulWidget {
  const TravelerShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<TravelerShell> createState() => _TravelerShellState();
}

class _TravelerShellState extends State<TravelerShell> {
  late int _selectedIndex = widget.initialIndex;

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      child: Scaffold(
        body: IndexedStack(
          index: _selectedIndex,
          children: const [
            ExplorePage(),
            MyReservationsPage(),
            NotificationsPage(),
            ProfilePage(),
          ],
        ),
        bottomNavigationBar: TravelerBottomBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
        ),
      ),
    );
  }
}

// Placeholder destinations will be replaced by their feature pages.
