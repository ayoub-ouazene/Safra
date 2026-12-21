import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session_gate.dart';
import '../../core/theme/safra_colors.dart';
import '../auth/google_auth_service.dart';
import '../../providers/api_providers.dart';

final profilePhotoBytesProvider = FutureProvider.autoDispose
    .family<Uint8List, String>(
      (ref, assetId) =>
          ref.watch(filesRepositoryProvider).downloadAttachment(assetId),
    );

class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({
    super.key,
    required this.fallback,
    this.radius = 20,
    this.assetId,
  });

  final Widget fallback;
  final double radius;
  final String? assetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gate = ref.watch(sessionGateProvider);
    final google = ref.watch(googleAuthProvider);
    final photo = assetId == null
        ? null
        : ref.watch(profilePhotoBytesProvider(assetId!)).valueOrNull;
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
          foregroundImage: photo != null
              ? MemoryImage(photo)
              : (url == null ? null : NetworkImage(url)),
          onForegroundImageError: photo != null || url != null
              ? (_, _) {}
              : null,
          child: fallback,
        );
      },
    );
  }
}
