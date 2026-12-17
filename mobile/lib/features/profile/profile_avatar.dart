import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session_gate.dart';
import '../../core/theme/safra_colors.dart';
import '../auth/google_auth_service.dart';

class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({super.key, required this.fallback, this.radius = 20});

  final Widget fallback;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(sessionGateProvider);
    final google = ref.watch(googleAuthProvider);
    return ListenableBuilder(
      listenable: gate,
      builder: (context, _) {
        final uid = gate.googleUid;
        final url = uid == null ? null : google.photoFor(uid);
        return CircleAvatar(
          key: ValueKey(gate.userId),
          radius: radius,
          backgroundColor: SafraColors.sage,
          foregroundColor: SafraColors.successText,
          foregroundImage: url == null ? null : NetworkImage(url),
          onForegroundImageError: url == null ? null : (_, _) {},
          child: fallback,
        );
      },
    );
  }
}
