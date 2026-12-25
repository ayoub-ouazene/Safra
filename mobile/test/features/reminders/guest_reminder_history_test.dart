import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mobile/features/reminders/guest_reminder_history.dart';

void main() {
  const config = {
    'enabled': true,
    'minimum_trip_views': 5,
    'max_impressions': 2,
    'cooldown_days': 14,
  };
  late SharedPreferences preferences;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
  });

  test('counts distinct trip views and honors the configurable threshold', () {
    final history = GuestReminderHistory(preferences);
    for (var i = 0; i < 4; i++) {
      history.record('$i');
    }
    history.record('0');
    expect(history.eligible(config, DateTime.now()), isFalse);
    history.record('4');
    expect(history.eligible(config, DateTime.now()), isTrue);
    expect(
      history.eligible({...config, 'minimum_trip_views': 6}, DateTime.now()),
      isFalse,
    );
    expect(
      history.eligible({...config, 'enabled': false}, DateTime.now()),
      isFalse,
    );
  });
  test(
    'persists the cooldown and display cap across controller recreation',
    () async {
      final history = GuestReminderHistory(preferences);
      for (var i = 0; i < 5; i++) {
        history.record('$i');
      }
      await history.shown();
      final restored = GuestReminderHistory(preferences);
      expect(restored.views.length, 5);
      expect(restored.eligible(config, DateTime.now()), isFalse);
      expect(
        restored.eligible(config, DateTime.now().add(const Duration(days: 15))),
        isTrue,
      );
      await restored.shown();
      expect(
        restored.eligible(config, DateTime.now().add(const Duration(days: 30))),
        isFalse,
      );
    },
  );
  test(
    'never-again survives recreation and does not need a guest account',
    () async {
      final history = GuestReminderHistory(preferences);
      for (var i = 0; i < 5; i++) {
        history.record('$i');
      }
      await history.disable();
      expect(
        GuestReminderHistory(preferences).eligible(config, DateTime.now()),
        isFalse,
      );
    },
  );
  test('bounds local browsing history and tolerates unavailable storage', () {
    final history = GuestReminderHistory(preferences);
    for (var i = 0; i < 100; i++) {
      history.record('$i');
    }
    expect(history.views.length, 50);
    expect(
      GuestReminderHistory(null).eligible(config, DateTime.now()),
      isFalse,
    );
  });
}
