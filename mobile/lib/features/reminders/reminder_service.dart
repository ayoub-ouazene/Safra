import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/locale_controller.dart';
import 'guest_reminder_history.dart';
export 'reminder_message.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_client_provider.dart';
import '../../providers/offline_cache_providers.dart';

final reminderServiceProvider = Provider(
  (ref) => ReminderService(ref.watch(apiClientProvider)),
);
final reminderNavigatorKeyProvider = Provider(
  (ref) => GlobalKey<NavigatorState>(),
);
final reminderNavigationObserverProvider = Provider(
  (ref) => ReminderNavigationObserver(),
);

class ReminderService {
  ReminderService(this.api);
  final ApiClient api;
  Future<bool> tipsEnabled() async {
    final response = await api.get('/me/reminders/preferences');
    return response.data['tips_enabled'] == true;
  }

  Future<Map<String, dynamic>> claim(
    String locale, {
    bool previewOnly = false,
  }) async => Map<String, dynamic>.from(
    (await api.post(
          '/me/reminders/claim',
          queryParameters: {'locale': locale, 'preview_only': previewOnly},
        )).data
        as Map,
  );
  Future<Map<String, dynamic>> catalog(String locale) async =>
      Map<String, dynamic>.from(
        (await api.get(
              '/reminders/catalog',
              queryParameters: {'locale': locale},
            )).data
            as Map,
      );
  Future<void> event(String id, String event) async {
    await api.post('/me/reminders/$id/events', data: {'event': event});
  }

  Future<void> used(String feature) async {
    await api.post('/me/reminders/features', data: {'feature': feature});
  }
}

final guestReminderHistoryProvider = Provider(
  (ref) => GuestReminderHistory(ref.watch(sharedPreferencesProvider)),
);

final _recordedFeaturesProvider = Provider((ref) {
  ref.watch(offlineAccountProvider);
  return <String>{};
});

/// Called only after a feature's actual content or action is available.
void recordReminderFeature(WidgetRef ref, String feature) {
  if (ref.read(offlineAccountProvider) == null) return;
  final recorded = ref.read(_recordedFeaturesProvider);
  if (!recorded.add(feature)) return;
  unawaited(
    ref.read(reminderServiceProvider).used(feature).catchError((Object _) {
      recorded.remove(feature);
    }),
  );
}

class ReminderNavigationObserver extends NavigatorObserver {
  final changes = ValueNotifier(0);
  final _routes = <Route<dynamic>>[];
  bool get topIsPage => _routes.isNotEmpty && _routes.last.settings is Page;
  String? get topName => _routes.isEmpty ? null : _routes.last.settings.name;
  void _changed() => changes.value++;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    _changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _changed();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _changed();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (index >= 0) {
      if (newRoute == null) {
        _routes.removeAt(index);
      } else {
        _routes[index] = newRoute;
      }
    }
    _changed();
  }
}
