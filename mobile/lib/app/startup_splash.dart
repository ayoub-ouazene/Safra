import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/safra_colors.dart';
import '../l10n/l10n.dart';

/// Becomes true when the initial destination can show content or an error.
final startupContentReadyProvider = StateProvider<bool>((ref) => false);
final startupRouteReadyProvider = StateProvider<String?>((ref) => null);

void markStartupContentReady(
  WidgetRef ref,
  BuildContext context, {
  String? routePath,
}) {
  if (routePath == null && ref.read(startupContentReadyProvider)) return;
  if (routePath != null && ref.read(startupRouteReadyProvider) == routePath) {
    return;
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted) {
      if (routePath == null) {
        ref.read(startupContentReadyProvider.notifier).state = true;
      } else {
        ref.read(startupRouteReadyProvider.notifier).state = routePath;
      }
    }
  });
}

class StartupSplash extends StatefulWidget {
  const StartupSplash({
    required this.ready,
    required this.onComplete,
    super.key,
  });

  final bool ready;
  final VoidCallback onComplete;

  @override
  State<StartupSplash> createState() => _StartupSplashState();
}

class _StartupSplashState extends State<StartupSplash>
    with SingleTickerProviderStateMixin {
  static const _minimumVisible = Duration(milliseconds: 1050);
  static const _markAsset = 'assets/branding/safra_splash_mark.png';
  late final AnimationController _assembly;
  late final DateTime _started;
  bool _finishing = false;
  bool _exiting = false;
  int _sequence = 0;

  @override
  void initState() {
    super.initState();
    _started = DateTime.now();
    _assembly = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1700),
    )..repeat(reverse: true);
    if (widget.ready) _finish();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _assembly.stop();
  }

  @override
  void didUpdateWidget(covariant StartupSplash oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ready && !oldWidget.ready) _finish();
  }

  void _finish() {
    if (_finishing) return;
    _finishing = true;
    unawaited(_complete());
  }

  void _replay() {
    if (widget.ready || _finishing || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    setState(() => _sequence = (_sequence + 3) % 8);
    _assembly.value = 0;
    _assembly.repeat(reverse: true);
  }

  Future<void> _complete() async {
    final remaining = _minimumVisible - DateTime.now().difference(_started);
    if (remaining > Duration.zero) await Future<void>.delayed(remaining);
    if (!mounted) return;
    if (!widget.ready) {
      _finishing = false;
      return;
    }
    _assembly.stop();
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _assembly.animateTo(
        1,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
    if (!mounted) return;
    if (!widget.ready) {
      _finishing = false;
      if (!MediaQuery.disableAnimationsOf(context)) {
        _assembly.repeat(reverse: true);
      }
      return;
    }
    if (mounted) setState(() => _exiting = true);
  }

  @override
  void dispose() {
    _assembly.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final width = math.min(MediaQuery.sizeOf(context).width * .52, 196.0);
    final height = width * 684 / 1064;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _replay,
      child: AnimatedOpacity(
        opacity: _exiting ? 0 : 1,
        duration: reduceMotion
            ? const Duration(milliseconds: 120)
            : const Duration(milliseconds: 380),
        curve: Curves.easeInOutCubic,
        onEnd: () {
          if (_exiting) widget.onComplete();
        },
        child: ColoredBox(
          color: SafraColors.background,
          child: Center(
            child: Semantics(
              label: context.l10n.uiSafra,
              image: true,
              child: SizedBox(
                width: width,
                height: height,
                child: reduceMotion
                    ? Image.asset(_markAsset, fit: BoxFit.contain)
                    : AnimatedBuilder(
                        animation: _assembly,
                        builder: (context, _) => Stack(
                          clipBehavior: Clip.none,
                          children: [
                            for (var index = 0; index < 8; index++)
                              _piece(index, width, height),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _piece(int index, double width, double height) {
    const order = [0, 5, 2, 7, 3, 6, 1, 4];
    final delay = order[(index + _sequence) % order.length] * .055;
    final progress = ((_assembly.value - delay) / (1 - delay)).clamp(0.0, 1.0);
    final settled = Curves.easeOutCubic.transform(progress);
    final remaining = 1 - settled;
    final direction = index.isEven ? -1.0 : 1.0;
    final dx = direction * (28 + (index % 3) * 11) * remaining;
    final dy = (index < 4 ? -1.0 : 1.0) * (25 + (index % 2) * 13) * remaining;
    return Opacity(
      opacity: (progress * 2.4).clamp(0.0, 1.0),
      child: Transform.translate(
        offset: Offset(dx, dy),
        child: Transform.rotate(
          angle: direction * .13 * remaining,
          child: ClipPath(
            clipBehavior: Clip.hardEdge,
            clipper: _MarkPieceClipper(index),
            child: Image.asset(
              _markAsset,
              width: width,
              height: height,
              fit: BoxFit.fill,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }
}

class _MarkPieceClipper extends CustomClipper<Path> {
  const _MarkPieceClipper(this.index);

  final int index;

  @override
  Path getClip(Size size) {
    final quadrant = index ~/ 2;
    final left = quadrant.isEven ? 0.0 : size.width / 2;
    final top = quadrant < 2 ? 0.0 : size.height / 2;
    final right = left + size.width / 2;
    final bottom = top + size.height / 2;
    return Path()
      ..moveTo(left, top)
      ..lineTo(right, index.isEven ? top : bottom)
      ..lineTo(index.isEven ? right : left, bottom)
      ..close();
  }

  @override
  bool shouldReclip(covariant _MarkPieceClipper oldClipper) =>
      oldClipper.index != index;
}
