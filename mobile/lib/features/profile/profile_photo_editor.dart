import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_typography.dart';
import '../../l10n/l10n.dart';
import '../../providers/api_providers.dart';
import '../../providers/offline_cache_providers.dart';
import '../../providers/profile_providers.dart';
import '../agency/agency_provider.dart';
import 'profile_avatar.dart';

enum _PhotoAction { camera, gallery, remove }

Uint8List? _prepareProfilePhoto(Uint8List source) {
  final decoded = img.decodeImage(source);
  if (decoded == null) return null;
  var image = img.bakeOrientation(decoded);
  if (image.width > 1200 || image.height > 1200) {
    image = image.width >= image.height
        ? img.copyResize(image, width: 1200)
        : img.copyResize(image, height: 1200);
  }
  var encoded = Uint8List.fromList(img.encodeJpg(image, quality: 82));
  if (encoded.length > 4 * 1024 * 1024) {
    image = image.width >= image.height
        ? img.copyResize(image, width: 900)
        : img.copyResize(image, height: 900);
    encoded = Uint8List.fromList(img.encodeJpg(image, quality: 68));
  }
  return encoded;
}

class ProfilePhotoEditor extends ConsumerStatefulWidget {
  const ProfilePhotoEditor({
    super.key,
    required this.agency,
    required this.assetId,
    required this.fallback,
    this.radius = 38,
  });

  final bool agency;
  final String? assetId;
  final Widget fallback;
  final double radius;

  @override
  ConsumerState<ProfilePhotoEditor> createState() => _ProfilePhotoEditorState();
}

class _ProfilePhotoEditorState extends ConsumerState<ProfilePhotoEditor> {
  bool _saving = false;

  Future<void> _choose() async {
    if (_saving) return;
    final l10n = context.l10n;
    final action = await showModalBottomSheet<_PhotoAction>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.assetId == null
                    ? l10n.profilePhotoAdd
                    : l10n.profilePhotoChange,
                style: SafraTypography.sectionHeading,
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(l10n.profilePhotoCamera),
                onTap: () => Navigator.pop(sheet, _PhotoAction.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: Text(l10n.profilePhotoGallery),
                onTap: () => Navigator.pop(sheet, _PhotoAction.gallery),
              ),
              if (widget.assetId != null)
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: Text(l10n.profilePhotoRemove),
                  onTap: () => Navigator.pop(sheet, _PhotoAction.remove),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || action == null) return;
    if (action == _PhotoAction.remove) {
      await _save(null);
      return;
    }
    try {
      // Use the system photo gallery on supported Android versions, not a file browser.
      final implementation = ImagePickerPlatform.instance;
      if (implementation is ImagePickerAndroid) {
        implementation.useAndroidPhotoPicker = true;
      }
      final picked = await ImagePicker().pickImage(
        source: action == _PhotoAction.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 82,
        requestFullMetadata: false,
      );
      if (!mounted || picked == null) return;
      final bytes = await compute(
        _prepareProfilePhoto,
        await picked.readAsBytes(),
      );
      if (!mounted) return;
      final readyBytes = bytes;
      if (readyBytes == null || readyBytes.isEmpty) {
        _message(context.l10n.profilePhotoInvalid, error: true);
        return;
      }
      if (readyBytes.length > 4 * 1024 * 1024) {
        _message(context.l10n.profilePhotoTooLarge, error: true);
        return;
      }
      final use = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(context.l10n.profilePhotoPreview),
          content: ClipOval(
            child: Image.memory(
              readyBytes,
              width: 200,
              height: 200,
              fit: BoxFit.cover,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(context.l10n.profilePhotoUse),
            ),
          ],
        ),
      );
      if (mounted && use == true) await _save(readyBytes);
    } on PlatformException {
      if (mounted) _message(context.l10n.profilePhotoPermission, error: true);
    } catch (_) {
      if (mounted) _message(context.l10n.profilePhotoInvalid, error: true);
    }
  }

  Future<void> _save(Uint8List? bytes) async {
    final files = ref.read(filesRepositoryProvider);
    final cache = ref.read(offlineCacheProvider);
    final account = ref.read(offlineAccountProvider);
    final agencyRepository = widget.agency
        ? ref.read(agencyRepositoryProvider)
        : null;
    final travelerRepository = widget.agency
        ? null
        : ref.read(profileRepositoryProvider);
    setState(() => _saving = true);
    try {
      final assetId = bytes == null
          ? null
          : await files.uploadProfileImage(bytes: bytes, agency: widget.agency);
      if (!mounted ||
          account == null ||
          cache.currentAccount()?.userId != account.userId)
        return;
      if (widget.agency) {
        await agencyRepository!.updateProfile({'logo_asset_id': assetId});
        if (mounted) ref.invalidate(agencyProfileProvider);
      } else {
        await travelerRepository!.updateAvatarAsset(assetId);
        if (mounted) ref.invalidate(travelerProfileProvider);
      }
      if (cache.currentAccount()?.userId == account.userId) {
        await cache.invalidateCollections([
          'profile_picture',
          if (widget.agency) 'public_agency_profile',
        ]);
      }
      if (!mounted) return;
      _message(
        bytes == null
            ? context.l10n.profilePhotoRemoved
            : context.l10n.profilePhotoSaved,
      );
    } catch (_) {
      if (mounted) _message(context.l10n.profilePhotoError, error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _message(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? SafraColors.error : SafraColors.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.assetId == null
        ? context.l10n.profilePhotoAdd
        : context.l10n.profilePhotoChange,
    child: InkWell(
      onTap: _saving ? null : _choose,
      customBorder: const CircleBorder(),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ProfileAvatar(
            radius: widget.radius,
            assetId: widget.assetId,
            fallback: widget.fallback,
          ),
          PositionedDirectional(
            end: -2,
            bottom: -2,
            child: CircleAvatar(
              radius: 13,
              backgroundColor: SafraColors.primary,
              child: const Icon(
                Icons.camera_alt_outlined,
                size: 15,
                color: Colors.white,
              ),
            ),
          ),
          if (_saving)
            Positioned.fill(
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: SafraColors.primary,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
