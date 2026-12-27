import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/safra_colors.dart';
import '../../profile/profile_avatar.dart';
import '../../../providers/offline_cache_providers.dart';

class AgencyParticipantAvatar extends ConsumerWidget {
  const AgencyParticipantAvatar({
    required this.name,
    this.assetId,
    this.radius = 22,
    super.key,
  });

  final String name;
  final String? assetId;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(offlineAccountProvider)?.userId;
    final image = user == null || assetId == null
        ? null
        : ref
              .watch(
                profilePictureProvider((
                  user: user,
                  asset: assetId,
                  url: null,
                  own: false,
                )),
              )
              .asData
              ?.value;
    final parts = name.trim().split(RegExp(r'\s+'));
    final initials = parts.isEmpty || parts.first.isEmpty
        ? '?'
        : parts.length == 1
        ? parts.first.substring(0, 1).toUpperCase()
        : '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
              .toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: SafraColors.sage,
      foregroundColor: SafraColors.successText,
      foregroundImage: image == null ? null : MemoryImage(image),
      onForegroundImageError: image == null ? null : (_, _) {},
      child: Text(
        initials,
        style: TextStyle(fontSize: radius * 0.62, fontWeight: FontWeight.w700),
      ),
    );
  }
}
