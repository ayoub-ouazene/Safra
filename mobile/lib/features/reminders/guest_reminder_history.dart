import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

class GuestReminderHistory {
  GuestReminderHistory(this.preferences)
    : views = {...?preferences?.getStringList('safra.reminders.guest.views')};
  final SharedPreferences? preferences;
  final Set<String> views;
  void record(String tripId) {
    if (!views.add(tripId)) return;
    // Retain only a bounded local list; guest browsing never leaves the device.
    if (views.length > 50) views.remove(views.first);
    unawaited(
      preferences?.setStringList('safra.reminders.guest.views', views.toList()),
    );
  }

  bool eligible(Map<String, dynamic> config, DateTime now) {
    if (config['enabled'] != true ||
        preferences == null ||
        preferences!.getBool('safra.reminders.guest.disabled') == true) {
      return false;
    }
    if (views.length < (config['minimum_trip_views'] as int? ?? 5)) {
      return false;
    }
    if ((preferences!.getInt('safra.reminders.guest.shown') ?? 0) >=
        (config['max_impressions'] as int? ?? 2)) {
      return false;
    }
    final last = preferences!.getInt('safra.reminders.guest.last');
    return last == null ||
        now.difference(DateTime.fromMillisecondsSinceEpoch(last)) >=
            Duration(days: config['cooldown_days'] as int? ?? 14);
  }

  Future<void> shown() async {
    final prefs = preferences;
    if (prefs == null) return;
    await prefs.setInt(
      'safra.reminders.guest.shown',
      (prefs.getInt('safra.reminders.guest.shown') ?? 0) + 1,
    );
    await prefs.setInt(
      'safra.reminders.guest.last',
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  Future<void> disable() async {
    await preferences?.setBool('safra.reminders.guest.disabled', true);
  }
}
