import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/safra_colors.dart';

/// A quiet, full-screen travel motif shared by every pre-entry screen.
/// All details are painted once behind the content, so forms keep their layout.
class AuthAtmosphere extends StatelessWidget {
  const AuthAtmosphere({super.key});

  @override
  Widget build(BuildContext context) => const IgnorePointer(
    child: RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF0F8F4), Color(0xFFF9F8F3), Color(0xFFF0F7F4)],
            stops: [0, .56, 1],
          ),
        ),
        child: CustomPaint(painter: _TravelAtmospherePainter()),
      ),
    ),
  );
}

class _TravelAtmospherePainter extends CustomPainter {
  const _TravelAtmospherePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final shortest = math.min(size.width, size.height);
    final goldGlow = Paint()
      ..shader =
          RadialGradient(
            colors: [
              SafraColors.goldenYellow.withValues(alpha: .20),
              SafraColors.goldenYellow.withValues(alpha: 0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * .94, size.height * .12),
              radius: shortest * .68,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * .94, size.height * .12),
      shortest * .68,
      goldGlow,
    );

    final greenGlow = Paint()
      ..shader =
          RadialGradient(
            colors: [
              SafraColors.primary.withValues(alpha: .11),
              SafraColors.primary.withValues(alpha: 0),
            ],
          ).createShader(
            Rect.fromCircle(
              center: Offset(size.width * .02, size.height * .84),
              radius: shortest * .83,
            ),
          );
    canvas.drawCircle(
      Offset(size.width * .02, size.height * .84),
      shortest * .83,
      greenGlow,
    );

    final routePaint = Paint()
      ..color = SafraColors.primary.withValues(alpha: .095)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15;
    for (var i = 0; i < 3; i++) {
      final drift = i * 28.0;
      final route = Path()
        ..moveTo(-72, size.height * .31 + drift)
        ..cubicTo(
          size.width * .35,
          size.height * .16 + drift,
          size.width * .57,
          size.height * .52 + drift,
          size.width + 72,
          size.height * .32 + drift,
        );
      canvas.drawPath(route, routePaint);
    }

    final orbit = Paint()
      ..color = SafraColors.goldenYellow.withValues(alpha: .22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final center = Offset(size.width * 1.02, size.height * .05);
    for (final radius in [shortest * .25, shortest * .39]) {
      canvas.drawCircle(center, radius, orbit);
    }

    final marker = Paint()..color = SafraColors.primary.withValues(alpha: .23);
    for (final point in [
      Offset(size.width * .13, size.height * .36),
      Offset(size.width * .83, size.height * .45),
      Offset(size.width * .18, size.height * .79),
    ]) {
      canvas.drawCircle(point, 2.3, marker);
      canvas.drawCircle(point, 6.5, routePaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
