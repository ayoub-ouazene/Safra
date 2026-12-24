import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/trip_coordinates.dart';
import '../../l10n/l10n.dart';
import 'wilaya_map_centers.dart';

const _osmTiles = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
const _osmAttribution = '© OpenStreetMap contributors';
const _osmCopyright = 'https://www.openstreetmap.org/copyright';
const _tileUrl = String.fromEnvironment(
  'SAFRA_MAP_TILE_URL',
  defaultValue: _osmTiles,
);
const _attribution = String.fromEnvironment('SAFRA_MAP_ATTRIBUTION');
const _copyrightUrl = String.fromEnvironment('SAFRA_MAP_ATTRIBUTION_URL');

String tripPointLabel(TripCoordinates point) =>
    '${point.latitude.toStringAsFixed(6)}, ${point.longitude.toStringAsFixed(6)}';

Future<void> openTripLocationLink(BuildContext context, Uri uri) async {
  try {
    if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
  } catch (_) {
    // A missing or unavailable handler can also throw a platform exception.
  }
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.l10n.tripMapLaunchFailed)));
}

Uri tripDirectionsUri(TripCoordinates point) => Uri.https(
  'www.google.com',
  '/maps/dir/',
  {'api': '1', 'destination': '${point.latitude},${point.longitude}'},
);

class TripLocationPinField extends StatelessWidget {
  const TripLocationPinField({
    required this.title,
    required this.wilayaCode,
    required this.point,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String? wilayaCode;
  final TripCoordinates? point;
  final ValueChanged<TripCoordinates?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = point;
    final change = onChanged;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (saved != null)
          SelectableText(
            tripPointLabel(saved),
            textDirection: TextDirection.ltr,
          ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.add_location_alt_outlined),
              label: Text(
                saved == null ? l10n.tripMapSelect : l10n.tripMapEdit,
              ),
              onPressed: change == null
                  ? null
                  : () async {
                      FocusScope.of(context).unfocus();
                      final result = await Navigator.of(context)
                          .push<TripCoordinates>(
                            MaterialPageRoute(
                              builder: (_) => TripLocationMap(
                                title: title,
                                point: saved,
                                wilayaCode: wilayaCode,
                                editing: true,
                              ),
                            ),
                          );
                      if (context.mounted && result != null) change(result);
                    },
            ),
            if (saved != null)
              TextButton(
                onPressed: change == null ? null : () => change(null),
                child: Text(l10n.tripMapRemove),
              ),
          ],
        ),
      ],
    );
  }
}

class TripLocationMap extends StatefulWidget {
  const TripLocationMap({
    required this.title,
    required this.point,
    this.wilayaCode,
    this.editing = false,
    this.tileProvider,
    super.key,
  });

  final String title;
  final TripCoordinates? point;
  final String? wilayaCode;
  final bool editing;
  final TileProvider? tileProvider;

  @override
  State<TripLocationMap> createState() => _TripLocationMapState();
}

class _TripLocationMapState extends State<TripLocationMap> {
  late TripCoordinates? _point = widget.point;
  bool _loaded = false;
  bool _failed = false;
  int _attempt = 0;
  Timer? _loadTimeout;
  bool get _configured =>
      _tileUrl == _osmTiles ||
      (_tileUrl.startsWith('https://') &&
          _attribution.isNotEmpty &&
          _copyrightUrl.startsWith('https://'));

  @override
  void initState() {
    super.initState();
    if (_configured) _startLoadTimeout();
  }

  @override
  void dispose() {
    _loadTimeout?.cancel();
    super.dispose();
  }

  void _startLoadTimeout() {
    _loadTimeout?.cancel();
    _loadTimeout = Timer(const Duration(seconds: 12), () {
      if (!_loaded && !_failed) setState(() => _failed = true);
    });
  }

  void _select(LatLng location) {
    if (!_loaded) return;
    setState(() {
      _point = (
        latitude: location.latitude.clamp(
          -mercatorLatitudeLimit,
          mercatorLatitudeLimit,
        ),
        longitude: (location.longitude + 180) % 360 - 180,
      );
    });
  }

  LatLng _mapPoint(TripCoordinates point) => LatLng(
    point.latitude.clamp(-mercatorLatitudeLimit, mercatorLatitudeLimit),
    point.longitude,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final wilaya = wilayaMapCenter(widget.wilayaCode);
    final center = widget.point ?? wilaya ?? algeriaMapCenter;
    final point = _point;
    final copyright = _tileUrl == _osmTiles ? _osmCopyright : _copyrightUrl;
    final attempt = _attempt;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            children: [
              Expanded(
                child: FlutterMap(
                  options: MapOptions(
                    initialCenter: _mapPoint(center),
                    initialZoom: widget.point != null
                        ? 15
                        : (wilaya != null ? 11 : 5),
                    minZoom: 3,
                    maxZoom: 19,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                    onTap: widget.editing
                        ? (_, location) => _select(location)
                        : null,
                  ),
                  children: [
                    if (_configured)
                      TileLayer(
                        key: ValueKey(attempt),
                        urlTemplate: _tileUrl,
                        tileProvider: widget.tileProvider,
                        userAgentPackageName: 'com.safra.app',
                        panBuffer: 0,
                        errorTileCallback: (_, _, _) {
                          if (mounted && _attempt == attempt && !_failed) {
                            setState(() => _failed = true);
                          }
                        },
                        tileBuilder: (context, tile, image) {
                          if (!_loaded &&
                              image.imageInfo != null &&
                              !image.loadError) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              if (mounted && _attempt == attempt && !_loaded) {
                                _loadTimeout?.cancel();
                                setState(() => _loaded = true);
                              }
                            });
                          }
                          return tile;
                        },
                      ),
                    if (point != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: _mapPoint(point),
                            alignment: Alignment.topCenter,
                            child: Icon(
                              Icons.location_pin,
                              size: 38,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight * .48,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_failed || !_configured)
                        Text(
                          l10n.tripMapUnavailable,
                          textAlign: TextAlign.center,
                        )
                      else if (!_loaded) ...[
                        Text(l10n.tripMapLoading, textAlign: TextAlign.center),
                        const LinearProgressIndicator(),
                      ],
                      if (widget.editing && _loaded)
                        Text(l10n.tripMapTapHint, textAlign: TextAlign.center),
                      if (point != null)
                        SelectableText(
                          tripPointLabel(point),
                          textAlign: TextAlign.center,
                          textDirection: TextDirection.ltr,
                        ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          if (widget.editing)
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(l10n.uiCancel),
                            ),
                          if (_failed && _configured)
                            TextButton(
                              onPressed: () => setState(() {
                                _attempt++;
                                _loaded = false;
                                _failed = false;
                                _startLoadTimeout();
                              }),
                              child: Text(l10n.uiRetry),
                            ),
                          if (widget.editing)
                            FilledButton(
                              onPressed: point == null
                                  ? null
                                  : () => Navigator.pop(context, point),
                              child: Text(l10n.tripMapConfirm),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (_configured)
                TextButton(
                  onPressed: () =>
                      openTripLocationLink(context, Uri.parse(copyright)),
                  child: Text(
                    _tileUrl == _osmTiles ? _osmAttribution : _attribution,
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
