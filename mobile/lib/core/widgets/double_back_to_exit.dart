import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n.dart';

/// Protects Android app exit only when this screen is the current root route.
/// Pushed pages, dialogs, sheets, and other platforms keep normal back behavior.
class DoubleBackToExit extends StatefulWidget {
  const DoubleBackToExit({required this.child, this.resetKey, super.key});

  final Widget child;
  final Object? resetKey;

  @override
  State<DoubleBackToExit> createState() => _DoubleBackToExitState();
}

class _DoubleBackToExitState extends State<DoubleBackToExit>
    with WidgetsBindingObserver {
  static const _window = Duration(seconds: 2);
  Timer? _confirmation;
  bool _exiting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant DoubleBackToExit oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.resetKey != widget.resetKey) _reset();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.of(context)?.isCurrent != true) _reset();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _reset();
  }

  void _reset() {
    _confirmation?.cancel();
    _confirmation = null;
    _exiting = false;
  }

  void _onBack(bool didPop, Object? result) {
    final route = ModalRoute.of(context);
    if (didPop || route == null || !route.isCurrent || !route.isFirst) {
      _reset();
      return;
    }
    if (_exiting) return;
    if (MediaQuery.viewInsetsOf(context).bottom > 0) {
      FocusManager.instance.primaryFocus?.unfocus();
      _reset();
      return;
    }
    if (_confirmation?.isActive == true) {
      _confirmation?.cancel();
      _exiting = true;
      unawaited(SystemNavigator.pop());
      return;
    }
    _confirmation = Timer(_window, () {
      _confirmation = null;
    });
    final messenger = ScaffoldMessenger.maybeOf(context);
    // Do not leave the two-second hint queued behind an older status message.
    messenger?.clearSnackBars();
    messenger?.removeCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(context.l10n.pressBackAgainToExit),
        duration: _window,
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _confirmation?.cancel();
    // A route transition owns disposal of the active ScaffoldMessenger state.
    // Do not update its animation while this widget is being unmounted.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    final guard =
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        route?.isFirst == true;
    return PopScope<Object?>(
      canPop: !guard,
      onPopInvokedWithResult: guard ? _onBack : null,
      child: widget.child,
    );
  }
}
