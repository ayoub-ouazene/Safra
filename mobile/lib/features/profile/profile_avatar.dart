import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/session_gate.dart';
import '../../core/storage/image_validation.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/theme/safra_colors.dart';
import '../../providers/api_providers.dart';
import '../../providers/offline_cache_providers.dart';
import '../auth/google_auth_service.dart';

typedef ProfilePictureSource = ({
  String? user,
  String? asset,
  String? url,
  bool own,
});

final profilePictureProvider = FutureProvider.autoDispose
    .family<Uint8List?, ProfilePictureSource>((ref, picture) async {
      final account = ref.watch(offlineAccountProvider);
      if (account?.userId != picture.user ||
          (account == null && (picture.own || picture.asset != null)))
        return null;
      final collection = picture.own ? 'profile_picture' : 'listing_picture';
      ref.watch(cacheCollectionRevisionProvider(collection));
      ref.watch(
        connectionStatusProvider.select((s) => s == SafraConnection.offline),
      );
      final files = ref.watch(filesRepositoryProvider);
      final cache = ref.watch(offlineCacheProvider);
      final value = await cache.readThrough(
        collection: collection,
        observeForReconnect: false,
        scopeKey:
            picture.asset ??
            sha256.convert(utf8.encode(picture.url!)).toString(),
        isPublic: account == null,
        remote: () async {
          final Uint8List bytes;
          if (picture.asset case final asset?) {
            bytes = await files.downloadAttachment(asset);
          } else {
            final client = files.storageClient();
            try {
              final response = await client.get<List<int>>(
                picture.url!,
                options: Options(responseType: ResponseType.bytes),
              );
              bytes = Uint8List.fromList(response.data!);
            } finally {
              client.close();
            }
          }
          if (bytes.length > 10 * 1024 * 1024 ||
              !await isDecodableImage(bytes)) {
            throw const FormatException('Invalid profile photo');
          }
          return base64Encode(bytes);
        },
      );
      return base64Decode(value as String);
    });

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
    final account = ref.watch(offlineAccountProvider);
    final uid = gate.googleUid;
    final url = assetId == null && uid != null ? google.photoFor(uid) : null;
    final photo = account == null || (assetId == null && url == null)
        ? null
        : ref
              .watch(
                profilePictureProvider((
                  user: account.userId,
                  asset: assetId,
                  url: url,
                  own: true,
                )),
              )
              .asData
              ?.value;
    return CircleAvatar(
      key: ValueKey(gate.userId),
      radius: radius,
      backgroundColor: SafraColors.sage,
      foregroundColor: SafraColors.successText,
      foregroundImage: photo == null ? null : MemoryImage(photo),
      onForegroundImageError: photo == null ? null : (_, _) {},
      child: fallback,
    );
  }
}

/// Agency logos in public listings use the backend's image delivery URL.
class ListingLogo extends ConsumerWidget {
  const ListingLogo({
    super.key,
    required this.url,
    required this.radius,
    required this.backgroundColor,
    required this.child,
  });
  final String? url;
  final double radius;
  final Color backgroundColor;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(offlineAccountProvider)?.userId;
    final bytes = url == null
        ? null
        : ref
              .watch(
                profilePictureProvider((
                  user: user,
                  asset: null,
                  url: url,
                  own: false,
                )),
              )
              .asData
              ?.value;
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      foregroundImage: bytes == null ? null : MemoryImage(bytes),
      child: child,
    );
  }
}
