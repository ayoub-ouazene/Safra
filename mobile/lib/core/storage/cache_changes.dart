import 'package:flutter/foundation.dart';

/// A successful cache write changes timestamps. Only explicit invalidation
/// or a background refresh should trigger a new read of the collection.
class CacheChanges {
  final _events = ValueNotifier(0);
  bool _disposed = false;
  int _account = 0;
  final _revisions = <String, int>{};

  void dispose() {
    _disposed = true;
    _events.dispose();
  }

  /// Repositories backed by Drift already signal successful writes. When
  /// persistence is unavailable, refresh the same views exactly once.
  Future<T> write<T>(
    Set<String> collections,
    Future<T> Function() action,
  ) async {
    final account = _account;
    final revisions = {for (final name in collections) name: _revisions[name]};
    final result = await action();
    if (!_disposed && account == _account) {
      for (final name in collections) {
        if (_revisions[name] == revisions[name]) changed(name);
      }
    }
    return result;
  }

  void addListener(VoidCallback listener) => _events.addListener(listener);
  void removeListener(VoidCallback listener) =>
      _events.removeListener(listener);
  static const timestamps = 'last_synced';
  String? collection;
  bool get accountChanged => collection == null;
  void saved() => changed(timestamps);

  void changed(String? name) {
    if (_disposed) return;
    if (name == null) {
      ++_account;
    } else {
      _revisions[name] = (_revisions[name] ?? 0) + 1;
    }
    collection = name;
    _events.value++;
  }

  void resetAccount() => changed(null);
}

class CacheScopeKey {
  const CacheScopeKey(this.collection, this.scopeKey, {this.isPublic = false});
  final String collection;
  final String scopeKey;
  final bool isPublic;

  @override
  bool operator ==(Object other) =>
      other is CacheScopeKey &&
      other.collection == collection &&
      other.scopeKey == scopeKey &&
      other.isPublic == isPublic;

  @override
  int get hashCode => Object.hash(collection, scopeKey, isPublic);
}
