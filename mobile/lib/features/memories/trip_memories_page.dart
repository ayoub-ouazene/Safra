import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../l10n/l10n.dart';
import 'memories_repository.dart';
import '../../app/startup_splash.dart';
import '../reminders/reminder_service.dart';

Future<void> _openDrive(BuildContext context, String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.scheme != 'https') return;
  try {
    if (await launchUrl(uri, mode: LaunchMode.inAppBrowserView)) return;
    if (context.mounted &&
        await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      return;
    }
  } catch (_) {
    // Both launch modes can fail when no browser is available.
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(context.l10n.memoriesOpenError)));
  }
}

class AgencyTripMemoriesPage extends ConsumerStatefulWidget {
  const AgencyTripMemoriesPage({required this.tripId, super.key});
  final String tripId;

  @override
  ConsumerState<AgencyTripMemoriesPage> createState() =>
      _AgencyTripMemoriesPageState();
}

class _AgencyTripMemoriesPageState
    extends ConsumerState<AgencyTripMemoriesPage> {
  final _link = TextEditingController();
  final _message = TextEditingController();
  TripMemories? _memories;
  bool _loading = true;
  bool _busy = false;
  bool _failed = false;
  Object? _loadFailure;
  String? _checkedStatus;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _link.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
      _loadFailure = null;
    });
    try {
      final value = await ref
          .read(memoriesRepositoryProvider)
          .getAgency(widget.tripId);
      if (!mounted) return;
      _memories = value;
      _checkedStatus = value?.accessStatus;
      _link.text = value?.folderUrl ?? '';
      _message.text = value?.message ?? '';
    } catch (error) {
      if (mounted) {
        _failed = true;
        _loadFailure = error;
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    if (_busy || _link.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final saved = await ref
          .read(memoriesRepositoryProvider)
          .save(widget.tripId, _link.text, _message.text);
      if (!mounted) return;
      setState(() {
        _memories = saved;
        _checkedStatus = saved.accessStatus;
        _link.text = saved.folderUrl;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.memoriesSaved)));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_saveErrorMessage(error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _saveErrorMessage(Object error) {
    if (error is DioException) {
      switch (memoriesServerErrorCode(error)) {
        case 'TRIP_NOT_FINISHED':
          return context.l10n.memoriesAfterTrip;
        case 'INVALID_MEMORIES_LINK':
          return context.l10n.memoriesInvalidLink;
        case 'TRIP_NOT_FOUND':
          return context.l10n.memoriesTripUnavailable;
      }
      if (error.response?.statusCode == 404) {
        return context.l10n.memoriesServerUnavailable;
      }
    }
    return context.l10n.memoriesSaveError;
  }

  String _loadErrorMessage() {
    final error = _loadFailure;
    if (error is DioException) {
      if (memoriesServerErrorCode(error) == 'TRIP_NOT_FOUND') {
        return context.l10n.memoriesTripUnavailable;
      }
      if (error.response?.statusCode == 404) {
        return context.l10n.memoriesServerUnavailable;
      }
    }
    return context.l10n.memoriesLoadError;
  }

  Future<void> _checkLink() async {
    if (_busy || _link.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final status = await ref
          .read(memoriesRepositoryProvider)
          .checkLink(widget.tripId, _link.text);
      if (mounted) setState(() => _checkedStatus = status);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_saveErrorMessage(error))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.memoriesRemove),
        content: Text(context.l10n.memoriesRemoveConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.uiCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(context.l10n.memoriesRemove),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(memoriesRepositoryProvider).remove(widget.tripId);
      if (!mounted) return;
      setState(() {
        _memories = null;
        _link.clear();
        _message.clear();
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(context.l10n.memoriesRemoved)));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.memoriesSaveError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loading) {
      markStartupContentReady(
        ref,
        context,
        routePath: '/agency/trips/${widget.tripId}/memories',
      );
    }
    return Scaffold(
      appBar: SafraPageAppBar(title: context.l10n.memoriesTitle),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _failed
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_loadErrorMessage(), textAlign: TextAlign.center),
                    TextButton(
                      onPressed: _load,
                      child: Text(context.l10n.uiRetry),
                    ),
                  ],
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  SafraSpacing.screen,
                  8,
                  SafraSpacing.screen,
                  20,
                ),
                children: [
                  _MemoriesHeading(
                    subtitle: context.l10n.memoriesAgencySubtitle,
                  ),
                  const SizedBox(height: 14),
                  SafraSurfaceCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.l10n.memoriesAgencyHint,
                          textAlign: TextAlign.center,
                          style: SafraTypography.body,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.l10n.memoriesSharingTip,
                          textAlign: TextAlign.center,
                          style: SafraTypography.caption,
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _link,
                          onChanged: (_) =>
                              setState(() => _checkedStatus = null),
                          keyboardType: TextInputType.url,
                          autofillHints: const [AutofillHints.url],
                          decoration: InputDecoration(
                            labelText: context.l10n.memoriesFolderLink,
                            prefixIcon: const Icon(Icons.link),
                            suffixIcon: _link.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: context.l10n.memoriesClearLink,
                                    onPressed: () => setState(() {
                                      _link.clear();
                                      _checkedStatus = null;
                                    }),
                                    icon: const Icon(Icons.close),
                                  ),
                          ),
                        ),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton(
                            onPressed: _busy ? null : _checkLink,
                            style: TextButton.styleFrom(
                              foregroundColor: SafraColors.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.padded,
                              textStyle: SafraTypography.caption.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            child: Text(context.l10n.memoriesCheckLink),
                          ),
                        ),
                        if (_checkedStatus != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: _AccessNotice(
                              status: _checkedStatus!,
                              compact: true,
                            ),
                          ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _message,
                          maxLength: 500,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: context.l10n.memoriesMessage,
                            alignLabelWithHint: true,
                          ),
                        ),
                        if (_memories != null || _checkedStatus != null) ...[
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () =>
                                _openDrive(context, _link.text.trim()),
                            icon: const Icon(Icons.open_in_new),
                            label: Text(context.l10n.memoriesOpenDrive),
                          ),
                        ],
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _busy ? null : _save,
                          icon: const Icon(Icons.ios_share_outlined),
                          label: Text(
                            _memories == null
                                ? context.l10n.memoriesPublish
                                : context.l10n.memoriesSave,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_memories != null) ...[
                    const SizedBox(height: 22),
                    Center(
                      child: TextButton.icon(
                        onPressed: _busy ? null : _remove,
                        icon: const Icon(Icons.delete_outline),
                        label: Text(context.l10n.memoriesRemove),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class TravelerTripMemoriesPage extends ConsumerStatefulWidget {
  const TravelerTripMemoriesPage({required this.tripId, super.key});
  final String tripId;

  @override
  ConsumerState<TravelerTripMemoriesPage> createState() =>
      _TravelerTripMemoriesPageState();
}

class _TravelerTripMemoriesPageState
    extends ConsumerState<TravelerTripMemoriesPage> {
  TripMemories? _memories;
  final List<MemoryPhoto> _photos = [];
  String? _nextPageToken;
  bool _loading = true;
  bool _photoLoading = false;
  bool _failed = false;
  bool _photoFailed = false;
  bool _galleryAvailable = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
      _photos.clear();
      _nextPageToken = null;
    });
    try {
      _memories = await ref
          .read(memoriesRepositoryProvider)
          .getTraveler(widget.tripId);
      if (!mounted) return;
      if (_memories != null) recordReminderFeature(ref, 'memories');
      if (_memories != null) await _loadPhotos();
    } catch (_) {
      _failed = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadPhotos() async {
    if (_photoLoading) return;
    setState(() {
      _photoLoading = true;
      _photoFailed = false;
    });
    try {
      final page = await ref
          .read(memoriesRepositoryProvider)
          .photos(widget.tripId, pageToken: _nextPageToken);
      if (!mounted) return;
      setState(() {
        _photos.addAll(page.photos);
        _nextPageToken = page.nextPageToken;
        _galleryAvailable = page.galleryAvailable;
      });
    } catch (_) {
      if (mounted) setState(() => _photoFailed = true);
    } finally {
      if (mounted) setState(() => _photoLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loading) {
      markStartupContentReady(
        ref,
        context,
        routePath: '/traveler/trips/${widget.tripId}/memories',
      );
    }
    return Scaffold(
      appBar: SafraPageAppBar(title: context.l10n.memoriesTitle),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _failed
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.memoriesLoadError,
                      textAlign: TextAlign.center,
                    ),
                    TextButton(
                      onPressed: _load,
                      child: Text(context.l10n.uiRetry),
                    ),
                  ],
                ),
              )
            : RefreshIndicator(
                onRefresh: _load,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.all(SafraSpacing.screen),
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          SliverList.list(
                            children: [
                              _MemoriesHeading(
                                subtitle: context.l10n.memoriesTravelerSubtitle,
                              ),
                              if (_memories != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  _memories!.tripTitle,
                                  style: SafraTypography.cardTitle,
                                ),
                              ],
                              const SizedBox(height: 14),
                              if (_memories == null)
                                SafraSurfaceCard(
                                  child: Text(
                                    context.l10n.memoriesUnavailable,
                                    textAlign: TextAlign.center,
                                  ),
                                )
                              else ...[
                                if (_memories!.message?.isNotEmpty == true) ...[
                                  SafraSurfaceCard(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Icon(
                                          Icons.auto_awesome_outlined,
                                          color: SafraColors.primary,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            _memories!.message!,
                                            style: SafraTypography.body,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 18),
                                ],
                                if (_memories!.accessStatus != 'public') ...[
                                  _AccessNotice(
                                    status: _memories!.accessStatus,
                                  ),
                                  const SizedBox(height: 14),
                                ],
                                FilledButton.icon(
                                  onPressed: () =>
                                      _openDrive(context, _memories!.folderUrl),
                                  icon: const Icon(Icons.open_in_new),
                                  label: Text(context.l10n.memoriesOpenDrive),
                                ),
                                const SizedBox(height: 24),
                                if (_photos.isNotEmpty) ...[
                                  Text(
                                    context.l10n.memoriesViewPhotos,
                                    style: SafraTypography.sectionHeading,
                                  ),
                                  const SizedBox(height: 12),
                                ] else if (!_photoLoading && !_photoFailed)
                                  Text(
                                    _galleryAvailable
                                        ? context.l10n.memoriesNoPhotos
                                        : context
                                              .l10n
                                              .memoriesGalleryUnavailable,
                                    style: SafraTypography.body,
                                  ),
                              ],
                            ],
                          ),
                          if (_photos.isNotEmpty)
                            SliverLayoutBuilder(
                              builder: (context, constraints) {
                                final columns =
                                    constraints.crossAxisExtent > 600 ? 4 : 2;
                                const gap = 10.0;
                                final tileWidth =
                                    (constraints.crossAxisExtent -
                                        (columns - 1) * gap) /
                                    columns;
                                final pixels =
                                    (tileWidth *
                                            MediaQuery.devicePixelRatioOf(
                                              context,
                                            ))
                                        .ceil()
                                        .clamp(1, 800);
                                return SliverGrid.builder(
                                  gridDelegate:
                                      SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: columns,
                                        crossAxisSpacing: gap,
                                        mainAxisSpacing: gap,
                                      ),
                                  itemCount: _photos.length,
                                  itemBuilder: (context, index) => _PhotoTile(
                                    photo: _photos[index],
                                    tripId: widget.tripId,
                                    cacheWidth: pixels,
                                  ),
                                );
                              },
                            ),
                          if (_memories != null)
                            SliverList.list(
                              children: [
                                if (_photoFailed)
                                  Text(
                                    context.l10n.memoriesPhotoError,
                                    style: SafraTypography.body,
                                  ),
                                if (_photoLoading)
                                  const Padding(
                                    padding: EdgeInsets.all(24),
                                    child: Center(
                                      child: CircularProgressIndicator(),
                                    ),
                                  ),
                                if (!_photoLoading && _nextPageToken != null)
                                  TextButton(
                                    onPressed: _loadPhotos,
                                    child: Text(context.l10n.memoriesMore),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _MemoriesHeading extends StatelessWidget {
  const _MemoriesHeading({required this.subtitle});
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(context.l10n.memoriesTitle, style: SafraTypography.pageTitle),
      const SizedBox(height: 6),
      Text(subtitle, style: SafraTypography.body),
    ],
  );
}

class _AccessNotice extends StatelessWidget {
  const _AccessNotice({required this.status, this.compact = false});
  final String status;
  final bool compact;

  @override
  Widget build(BuildContext context) => compact
      ? Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              status == 'public'
                  ? Icons.check_circle_outline
                  : Icons.info_outline,
              size: 16,
              color: status == 'public'
                  ? SafraColors.primary
                  : SafraColors.muted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(_message(context), style: SafraTypography.caption),
            ),
          ],
        )
      : Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: status == 'public' ? SafraColors.sage : SafraColors.softGold,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(
                status == 'public'
                    ? Icons.check_circle_outline
                    : Icons.info_outline,
                color: SafraColors.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(_message(context), style: SafraTypography.caption),
              ),
            ],
          ),
        );

  String _message(BuildContext context) => status == 'public'
      ? context.l10n.memoriesPublic
      : status == 'restricted_or_missing'
      ? context.l10n.memoriesRestricted
      : context.l10n.memoriesUnchecked;
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.tripId,
    required this.cacheWidth,
  });
  final int cacheWidth;
  final MemoryPhoto photo;
  final String tripId;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(16),
    child: Material(
      color: SafraColors.sage,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => _PhotoViewer(photo: photo, tripId: tripId),
          ),
        ),
        child: photo.thumbnailUrl == null
            ? const Icon(
                Icons.image_outlined,
                size: 42,
                color: SafraColors.primary,
              )
            : Image.network(
                photo.thumbnailUrl!,
                cacheWidth: cacheWidth,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.broken_image_outlined),
              ),
      ),
    ),
  );
}

class _PhotoViewer extends ConsumerStatefulWidget {
  const _PhotoViewer({required this.photo, required this.tripId});
  final MemoryPhoto photo;
  final String tripId;

  @override
  ConsumerState<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends ConsumerState<_PhotoViewer> {
  late final Future<Uint8List> _photoBytes;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _photoBytes = ref
        .read(memoriesRepositoryProvider)
        .fullPhoto(widget.tripId, widget.photo.id);
  }

  Future<void> _save(Uint8List bytes) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await Gal.putImageBytes(bytes, name: 'Safra_${widget.photo.id}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.memoriesPhotoSaved)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.memoriesPhotoSaveFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text(
        widget.photo.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        IconButton(
          tooltip: context.l10n.memoriesOpenDrive,
          onPressed: () => _openDrive(context, widget.photo.openUrl),
          icon: const Icon(Icons.open_in_new),
        ),
      ],
    ),
    body: FutureBuilder<Uint8List>(
      future: _photoBytes,
      builder: (context, snapshot) => Column(
        children: [
          Expanded(
            child: Center(
              child: snapshot.hasData
                  ? InteractiveViewer(
                      minScale: 1,
                      maxScale: 5,
                      child: Image.memory(
                        snapshot.data!,
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => Text(
                          context.l10n.memoriesOriginalLoadFailed,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    )
                  : snapshot.hasError
                  ? Text(
                      context.l10n.memoriesOriginalLoadFailed,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    )
                  : const CircularProgressIndicator(),
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: snapshot.hasData && !_saving
                      ? () => _save(snapshot.data!)
                      : null,
                  icon: const Icon(Icons.download_rounded),
                  label: Text(context.l10n.memoriesSavePhoto),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
