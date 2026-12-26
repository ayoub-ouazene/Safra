import 'package:shared_preferences/shared_preferences.dart';

/// Android permission is device-specific, even for the same Safra account.
class PushReminderHistory {
  const PushReminderHistory(this.preferences, this.userId);

  static const interval = Duration(days: 2);
  final SharedPreferences preferences;
  final String userId;
  String get _key => 'safra.reminders.push.$userId';

  bool due(DateTime now) {
    if (preferences.getBool('$_key.disabled') == true) return false;
    final last = preferences.getInt('$_key.last');
    return last == null ||
        now.millisecondsSinceEpoch - last >= interval.inMilliseconds;
  }

  Future<bool> defer(DateTime now) =>
      preferences.setInt('$_key.last', now.millisecondsSinceEpoch);

  Future<bool> disable() => preferences.setBool('$_key.disabled', true);
}
