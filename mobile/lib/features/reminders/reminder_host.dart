import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/locale_controller.dart';
import '../../app/session_gate.dart';
import '../../core/network/connectivity_service.dart';
import '../../l10n/l10n.dart';
import '../notifications/push_controller.dart';
import 'push_reminder_history.dart';
import 'reminder_service.dart';
import 'reminder_sheet.dart';

/// One coordinator covers main screens. It never refreshes screen data or blocks startup.
class ReminderHost extends ConsumerStatefulWidget {
  const ReminderHost({
    required this.router,
    required this.ready,
    required this.child,
    super.key,
  });
  final GoRouter router;
  final bool ready;
  final Widget child;
  @override
  ConsumerState<ReminderHost> createState() => _ReminderHostState();
}

class _ReminderHostState extends ConsumerState<ReminderHost>
    with WidgetsBindingObserver {
  late final SessionGate _gate;
  late final ReminderNavigationObserver _navigation;
  Timer? _settle;
  Timer? _previewPoll;
  DateTime? _previewUntil;
  String _identity = '';
  String _locale = '';
  DateTime? _automaticAt;
  bool get _automaticShown =>
      _automaticAt != null &&
      DateTime.now().difference(_automaticAt!) < PushReminderHistory.interval;
  bool _tipsDisabled = false;
  bool _working = false;
  bool _foreground = true;
  Map<String, dynamic>? _guestCatalog;
  DateTime? _catalogAt;

  @override
  void initState() {
    super.initState();
    _gate = ref.read(sessionGateProvider)..addListener(_accountChanged);
    _navigation = ref.read(reminderNavigationObserverProvider);
    _navigation.changes.addListener(_schedule);
    widget.router.routeInformationProvider.addListener(_schedule);
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.paused;
    _accountChanged();
  }

  @override
  void didUpdateWidget(covariant ReminderHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ready != widget.ready) _schedule();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context).languageCode;
    if (_locale != locale) {
      _locale = locale;
      _guestCatalog = null;
      _schedule();
    }
  }

  void _accountChanged() {
    final identity = '${_gate.state}:${_gate.userId}';
    if (_identity != identity) {
      _identity = identity;
      _automaticAt = null;
      _tipsDisabled = false;
      _previewUntil = null;
      _previewPoll?.cancel();
      if (_navigation.topName == '/reminder-overlay') {
        ref.read(reminderNavigatorKeyProvider).currentState?.pop('abandoned');
      }
    }
    _schedule();
  }

  Uri? get _activeUri =>
      widget.router.routerDelegate.currentConfiguration.isEmpty
      ? null
      : widget.router.state.uri;

  bool get _safe {
    if (!mounted || !widget.ready || !_foreground || !_navigation.topIsPage) {
      return false;
    }
    if (!{
      SessionState.guest,
      SessionState.traveler,
      SessionState.agency,
    }.contains(_gate.state)) {
      return false;
    }
    final path = _activeUri?.path;
    if (!{
      '/traveler',
      '/agency',
      '/agency/trips',
      '/agency/profile',
      '/guest',
    }.contains(path)) {
      return false;
    }
    if (MediaQuery.viewInsetsOf(context).bottom > 0) return false;
    if (FocusManager.instance.primaryFocus?.context
            ?.findAncestorStateOfType<EditableTextState>() !=
        null) {
      return false;
    }
    return ref.read(connectivityServiceProvider).canUseBackend;
  }

  void _schedule() {
    _settle?.cancel();
    if (!mounted) return;
    _settle = Timer(const Duration(seconds: 2), _check);
  }

  void _setPreviewPolling() {
    _previewPoll?.cancel();
    if (_previewUntil?.isAfter(DateTime.now()) != true || !_foreground) return;
    _previewPoll = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_previewUntil?.isAfter(DateTime.now()) != true) {
        _previewPoll?.cancel();
        return;
      }
      unawaited(_check());
    });
  }

  Future<void> _check() async {
    if (_working || !_safe) return;
    final identity = _identity;
    final service = ref.read(reminderServiceProvider);
    final locale = _locale;
    final uriAtClaim = _activeUri;
    _working = true;
    try {
      ReminderMessage? message;
      PushReminderHistory? pushHistory;
      if (_gate.state == SessionState.guest) {
        if (_automaticShown) return;
        if (_guestCatalog == null ||
            _catalogAt == null ||
            DateTime.now().difference(_catalogAt!) >
                const Duration(minutes: 5)) {
          _guestCatalog = await service.catalog(locale);
          _catalogAt = DateTime.now();
        }
        if (!_safe || identity != _identity) return;
        final guest = Map<String, dynamic>.from(_guestCatalog!['guest'] as Map);
        if (!ref
            .read(guestReminderHistoryProvider)
            .eligible(guest, DateTime.now())) {
          return;
        }
        final item = (_guestCatalog!['items'] as List).cast<Map>().firstWhere(
          (item) => item['campaign_id'] == 'guest_signup',
        );
        message = ReminderMessage.fromJson(Map<String, dynamic>.from(item));
      } else {
        final response = await service.claim(
          locale,
          previewOnly: _automaticShown,
        );
        if (!mounted || identity != _identity) return;
        _previewUntil = DateTime.tryParse(
          response['preview_until'] as String? ?? '',
        );
        _setPreviewPolling();
        if (response['message'] case final Map raw) {
          message = ReminderMessage.fromJson(Map<String, dynamic>.from(raw));
        } else if (!_automaticShown &&
            !_tipsDisabled &&
            _previewUntil?.isAfter(DateTime.now()) != true) {
          // Device-specific prompts never compete with a claimed trip reminder.
          final prefs = ref.read(sharedPreferencesProvider);
          final userId = _gate.userId;
          if (prefs == null || userId == null) return;
          final history = PushReminderHistory(prefs, userId);
          if (!history.due(DateTime.now()) ||
              !ref.read(pushControllerProvider).canPromptFor(userId)) {
            return;
          }
          final allowed = await service.tipsEnabled();
          if (!mounted || identity != _identity) return;
          _tipsDisabled = !allowed;
          if (!allowed ||
              !ref.read(pushControllerProvider).canPromptFor(userId)) {
            return;
          }
          pushHistory = history;
          final l10n = context.l10n;
          message = ReminderMessage(
            campaignId: 'push_opt_in',
            title: l10n.pushReminderTitle,
            body: _gate.state == SessionState.agency
                ? l10n.pushReminderAgency
                : l10n.pushReminderTraveler,
            actionLabel: l10n.pushReminderAction,
            actionPath: '',
          );
        }
      }
      if (message == null) return;
      final target = message;
      if (!_safe ||
          identity != _identity ||
          uriAtClaim != _activeUri ||
          locale != _locale) {
        if (target.id != null) await service.event(target.id!, 'abandoned');
        return;
      }
      final navigatorContext = ref
          .read(reminderNavigatorKeyProvider)
          .currentContext;
      if (navigatorContext == null || !navigatorContext.mounted) return;
      final choice = await showReminderSheet(
        navigatorContext,
        target,
        onShown: () async {
          try {
            if (identity != _identity || !_foreground) return false;
            if (target.id != null) {
              await service.event(target.id!, 'shown');
            } else if (pushHistory != null) {
              if (!ref
                      .read(pushControllerProvider)
                      .canPromptFor(pushHistory.userId) ||
                  !await pushHistory.defer(DateTime.now())) {
                return false;
              }
            } else {
              await ref.read(guestReminderHistoryProvider).shown();
            }
            if (!target.isTest && identity == _identity) {
              _automaticAt = DateTime.now();
            }
            return identity == _identity;
          } catch (_) {
            return false;
          }
        },
      );
      if (!mounted || identity != _identity) return;
      final event = choice ?? 'snoozed';
      if (pushHistory != null) {
        if (event == 'never_again') await pushHistory.disable();
        if (event == 'clicked') await _enablePush(pushHistory.userId);
        return;
      }
      if (target.id != null) {
        try {
          await service.event(target.id!, event);
        } catch (_) {
          /* Navigation remains usable. */
        }
      } else if (event == 'never_again') {
        await ref.read(guestReminderHistoryProvider).disable();
      }
      if (!mounted ||
          identity != _identity ||
          target.isTest ||
          event != 'clicked') {
        return;
      }
      final uri = Uri.tryParse(target.actionPath);
      final prefix = _gate.state == SessionState.agency
          ? '/agency'
          : '/traveler';
      final allowed = _gate.state == SessionState.guest
          ? uri?.path == '/register'
          : uri?.path == prefix || uri?.path.startsWith('$prefix/') == true;
      if (uri != null && !uri.hasScheme && !uri.hasAuthority && allowed) {
        widget.router.push(uri.toString());
      }
    } catch (_) {
      // Guidance is optional; failed requests never interrupt the current task.
    } finally {
      _working = false;
    }
  }

  Future<void> _enablePush(String userId) async {
    final controller = ref.read(pushControllerProvider);
    if (!controller.canPromptFor(userId)) return;
    final result = await controller.setEnabled(true);
    if (!mounted || _gate.userId != userId) return;
    final context = ref.read(reminderNavigatorKeyProvider).currentContext;
    if (context == null || !context.mounted) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    if (result == PushToggleResult.permissionDenied) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.pushPermissionBlocked),
          action: SnackBarAction(
            label: l10n.settings,
            onPressed: () async {
              if (!mounted || _gate.userId != userId) return;
              try {
                await controller.enableThroughSettings(userId);
              } catch (_) {
                if (messenger.mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(l10n.pushSettingsError)),
                  );
                }
              }
            },
          ),
        ),
      );
    } else if (result == PushToggleResult.failed) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.pushSettingsError)));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      _setPreviewPolling();
      _schedule();
    } else {
      _settle?.cancel();
      _previewPoll?.cancel();
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    _previewPoll?.cancel();
    _gate.removeListener(_accountChanged);
    _navigation.changes.removeListener(_schedule);
    widget.router.routeInformationProvider.removeListener(_schedule);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(connectionStatusProvider, (_, next) {
      if (next == SafraConnection.online) _schedule();
    });
    return widget.child;
  }
}
