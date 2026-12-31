import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/safra_colors.dart';
import '../../data/models/trip_coordinates.dart';
import '../../data/repositories/geocoding_repository.dart';
import '../../l10n/l10n.dart';
import '../agency/agency_catalogs.dart';
import '../agency/agency_models.dart';
import 'trip_location_map.dart';
import 'wilaya_map_centers.dart';

class LocationHint {
  const LocationHint({this.code, this.city = '', this.address = ''});
  factory LocationHint.agency(AgencyProfile agency) => LocationHint(
    code: agency.wilayaCode,
    city: agency.city ?? '',
    address: agency.address ?? '',
  );
  final String? code;
  final String city;
  final String address;
  bool get hasText => city.trim().isNotEmpty || address.trim().isNotEmpty;
  bool get present => code != null || hasText;
}

class TripLocationPinField extends StatelessWidget {
  const TripLocationPinField({
    required this.title,
    required this.hint,
    required this.wilayas,
    required this.point,
    required this.onChanged,
    this.agency,
    this.needsReview = false,
    super.key,
  });
  final String title;
  final LocationHint hint;
  final AgencyProfile? agency;
  final List<AgencyCatalogOption> wilayas;
  final TripCoordinates? point;
  final bool needsReview;
  final ValueChanged<MapPlace?>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          needsReview
              ? l.mapReconfirm
              : point == null
              ? l.tripMapNoPin
              : l.tripMapProvided,
        ),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.add_location_alt_outlined),
              label: Text(point == null ? l.tripMapSelect : l.tripMapEdit),
              onPressed: onChanged == null
                  ? null
                  : () async {
                      FocusScope.of(context).unfocus();
                      final result = await Navigator.of(context).push<MapPlace>(
                        MaterialPageRoute(
                          builder: (_) => LocationPicker(
                            title: title,
                            point: point,
                            hint: hint,
                            agency: agency == null
                                ? null
                                : LocationHint.agency(agency!),
                            wilayas: wilayas,
                          ),
                        ),
                      );
                      if (context.mounted && result != null) {
                        onChanged?.call(result);
                      }
                    },
            ),
            if (point != null)
              TextButton(
                onPressed: onChanged == null ? null : () => onChanged!(null),
                child: Text(l.tripMapRemove),
              ),
          ],
        ),
      ],
    );
  }
}

class LocationPicker extends ConsumerStatefulWidget {
  const LocationPicker({
    required this.title,
    this.point,
    this.hint = const LocationHint(),
    this.agency,
    this.wilayas = const [],
    this.referenceOnly = false,
    this.tileProvider,
    super.key,
  });
  final String title;
  final TripCoordinates? point;
  final LocationHint hint;
  final LocationHint? agency;
  final List<AgencyCatalogOption> wilayas;
  final bool referenceOnly;
  final TileProvider? tileProvider;
  @override
  ConsumerState<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends ConsumerState<LocationPicker> {
  final _map = MapController();
  final _search = TextEditingController();
  List<MapPlace> _matches = [];
  String? _message, _label;
  int _request = 0;
  bool _busy = false, _tileError = false;
  bool _creditGeoapify = false;
  int _tileAttempt = 0;
  late bool _chosen = widget.point != null;
  LocationHint get _initial =>
      widget.hint.present ? widget.hint : widget.agency ?? const LocationHint();
  AgencyCatalogOption? _region(LocationHint hint) {
    if (hint.code != null) {
      return widget.wilayas.where((w) => w.code == hint.code).firstOrNull;
    }
    return widget.wilayas
        .where((w) => matchesWilayaSeat(hint.city, w))
        .firstOrNull;
  }

  String? _regionCode(LocationHint hint) => hint.code ?? _region(hint)?.code;

  double _zoom(LocationHint hint) {
    final region = _region(hint);
    if (region != null && matchesWilayaSeat(hint.city, region)) return 12;
    final code = _regionCode(hint);
    return code != null && wilayaMapCenter(code) != null
        ? wilayaRegionalZoom(code)
        : 5;
  }

  TripCoordinates get _center {
    final p = _map.camera.center;
    return (
      latitude: p.latitude.clamp(-mercatorLatitudeLimit, mercatorLatitudeLimit),
      longitude: (p.longitude > 180 || p.longitude < -180)
          ? (p.longitude + 180) % 360 - 180
          : p.longitude,
    );
  }

  String get _language => Localizations.localeOf(context).languageCode;

  @override
  void dispose() {
    _map.dispose();
    _search.dispose();
    super.dispose();
  }

  void _move(TripCoordinates point, double zoom) => _map.move(
    LatLng(
      point.latitude.clamp(-mercatorLatitudeLimit, mercatorLatitudeLimit),
      point.longitude,
    ),
    zoom,
  );

  int _begin() {
    setState(() {
      _busy = true;
      _message = null;
      _matches = [];
    });
    return ++_request;
  }

  Future<void> _locate(LocationHint hint) async {
    final id = _begin();
    final region = _region(hint);
    final center = wilayaMapCenter(_regionCode(hint)) ?? algeriaMapCenter;
    _move(center, _zoom(hint));
    setState(() {
      _label = region?.localizedLabel(context);
      _chosen = false;
    });
    final parts = [
      hint.address.trim(),
      hint.city.trim(),
      if (region != null && !matchesWilayaSeat(hint.city, region))
        region.localizedLabel(context),
    ];
    try {
      final tried = <String>{};
      for (final start in [0, 1]) {
        if (parts[start].isEmpty) continue;
        final query = parts.skip(start).where((s) => s.isNotEmpty).join(', ');
        if (!tried.add(query)) continue;
        final rows = await ref
            .read(geocodingRepositoryProvider)
            .search(query, _language);
        if (!mounted || id != _request) return;
        _creditGeoapify |= rows.any((place) => place.fromGeoapify);
        final candidates = rows
            .where((r) => hint.code == null || r.wilayaCode == hint.code)
            .toList();
        if (candidates.length == 1) {
          _select(candidates.single, explicit: false);
          return;
        }
        if (candidates.length > 1) {
          setState(() => _matches = candidates);
          return;
        }
      }
    } catch (_) {
      if (mounted && id == _request) {
        setState(() => _message = context.l10n.mapUnavailable);
      }
    } finally {
      if (mounted && id == _request) setState(() => _busy = false);
    }
  }

  Future<void> _submitSearch() async {
    final query = _search.text.trim();
    if (query.isEmpty) return;
    FocusScope.of(context).unfocus();
    final id = _begin();
    final local = <MapPlace>[
      for (final w in widget.wilayas)
        if ([
          w.code,
          w.label,
          w.labelFr,
          w.labelAr,
        ].any((s) => s?.toLowerCase().contains(query.toLowerCase()) == true))
          MapPlace(
            wilayaMapCenter(w.code)!,
            w.localizedLabel(context),
            wilayaCode: w.code,
            zoom: wilayaRegionalZoom(w.code),
          ),
    ];
    try {
      final rows = await ref
          .read(geocodingRepositoryProvider)
          .search(query, _language);
      if (!mounted || id != _request) return;
      setState(() {
        _creditGeoapify |= rows.any((place) => place.fromGeoapify);
        _matches = rows.isEmpty ? local : rows;
        if (_matches.isEmpty) _message = context.l10n.mapNoResults;
      });
    } catch (_) {
      if (mounted && id == _request) {
        setState(() {
          _message = context.l10n.mapUnavailable;
          _matches = local;
        });
      }
    } finally {
      if (mounted && id == _request) setState(() => _busy = false);
    }
  }

  void _select(MapPlace place, {bool explicit = true}) {
    ++_request;
    _move(place.point, place.zoom);
    setState(() {
      _busy = false;
      _matches = [];
      _message = null;
      _label = place.label;
      _chosen = explicit || place.zoom >= 15;
    });
  }

  void _adjust() {
    ++_request;
    setState(() {
      _chosen = true;
      _label = null;
      _matches = [];
      _busy = false;
      _message = null;
    });
  }

  Future<void> _review() async {
    final point = _center;
    final id = _begin();
    MapPlace? resolved;
    try {
      resolved = await ref
          .read(geocodingRepositoryProvider)
          .reverse(point, _language);
    } catch (_) {
      // A manual review starts with empty fields when the lookup fails.
    }
    if (!mounted || id != _request) return;
    setState(() {
      _busy = false;
      _creditGeoapify |= resolved?.fromGeoapify ?? false;
      _label = resolved?.label;
    });
    final result = await showModalBottomSheet<MapPlace>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (_) => _LocationReview(
        point: point,
        resolved: resolved,
        wilayas: widget.wilayas,
        referenceOnly: widget.referenceOnly,
      ),
    );
    if (mounted && result != null) Navigator.pop(context, result);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final initial =
        widget.point ??
        wilayaMapCenter(_regionCode(_initial)) ??
        algeriaMapCenter;
    final agency = widget.agency;
    final useAgency = agency != null && agency.present;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: TextField(
                controller: _search,
                maxLength: 240,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _submitSearch(),
                onChanged: (_) {
                  ++_request;
                  setState(() {
                    _busy = false;
                    _matches = [];
                    _message = null;
                  });
                },
                decoration: InputDecoration(
                  counterText: '',
                  hintText: l.mapSearch,
                  filled: true,
                  prefixIcon: const Icon(Icons.place_outlined),
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.search),
                    tooltip: l.mapSearch,
                    onPressed: _submitSearch,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            if (_busy) const LinearProgressIndicator(minHeight: 2),
            if (_message != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _message!,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (_matches.isNotEmpty)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * .22,
                ),
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final place in _matches)
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.place_outlined),
                        title: Text(
                          place.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () => _select(place),
                      ),
                  ],
                ),
              ),
            Expanded(
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _map,
                    options: MapOptions(
                      initialCenter: LatLng(
                        initial.latitude.clamp(
                          -mercatorLatitudeLimit,
                          mercatorLatitudeLimit,
                        ),
                        initial.longitude,
                      ),
                      initialZoom: widget.point != null ? 16 : _zoom(_initial),
                      initialCameraFit:
                          widget.point == null &&
                              wilayaMapCenter(_regionCode(_initial)) == null
                          ? CameraFit.bounds(
                              bounds: LatLngBounds(
                                const LatLng(18.9, -8.7),
                                const LatLng(37.2, 12.1),
                              ),
                              padding: const EdgeInsets.all(12),
                            )
                          : null,
                      minZoom: 2,
                      maxZoom: 19,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onMapReady: () =>
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted &&
                                _request == 0 &&
                                widget.point == null &&
                                _initial.hasText) {
                              _locate(_initial);
                            }
                          }),
                      onPositionChanged: (_, gesture) {
                        if (gesture) _adjust();
                      },
                    ),
                    children: [
                      if (tripTilesConfigured)
                        TileLayer(
                          key: ValueKey(_tileAttempt),
                          tileProvider: widget.tileProvider,
                          urlTemplate: tripTilesUrl,
                          userAgentPackageName: 'com.safra.app',
                          panBuffer: 0,
                          errorTileCallback: (_, _, _) {
                            if (mounted && !_tileError) {
                              setState(() => _tileError = true);
                            }
                          },
                        ),
                    ],
                  ),
                  const Center(
                    child: IgnorePointer(
                      child: FractionalTranslation(
                        translation: Offset(0, -.5),
                        child: Icon(
                          Icons.location_on,
                          color: SafraColors.primary,
                          size: 48,
                          shadows: [Shadow(blurRadius: 5, color: Colors.white)],
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    end: 12,
                    top: 12,
                    child: Material(
                      elevation: 3,
                      borderRadius: BorderRadius.circular(16),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final delta in [1, -1])
                            IconButton(
                              tooltip: delta > 0 ? l.mapZoomIn : l.mapZoomOut,
                              icon: Icon(delta > 0 ? Icons.add : Icons.remove),
                              onPressed: () {
                                _move(
                                  _center,
                                  (_map.camera.zoom + delta).clamp(2, 19),
                                );
                                _adjust();
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: 10,
                    bottom: 36,
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        if (useAgency) {
                          _locate(agency);
                        } else if (widget.point != null) {
                          _move(widget.point!, 16);
                          _adjust();
                        } else {
                          _locate(_initial);
                        }
                      },
                      icon: Icon(
                        useAgency
                            ? Icons.storefront_outlined
                            : Icons.center_focus_strong,
                      ),
                      label: Text(useAgency ? l.mapAgency : l.mapReturn),
                    ),
                  ),
                  if (_creditGeoapify)
                    PositionedDirectional(
                      start: 4,
                      top: tripTilesDefault ? 4 : 28,
                      child: Material(
                        color: Colors.white,
                        child: InkWell(
                          onTap: () => openTripLocationLink(
                            context,
                            Uri.parse('https://www.geoapify.com/'),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Text(
                              'Powered by Geoapify',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (!tripTilesDefault)
                    PositionedDirectional(
                      top: 0,
                      start: 0,
                      child: Material(
                        color: Colors.white,
                        child: InkWell(
                          onTap: () => openTripLocationLink(
                            context,
                            Uri.parse(
                              'https://www.openstreetmap.org/copyright',
                            ),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Text(
                              '© OpenStreetMap contributors',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (tripTilesConfigured)
                    PositionedDirectional(
                      bottom: 0,
                      end: 0,
                      child: Material(
                        color: Colors.white,
                        child: InkWell(
                          onTap: () => openTripLocationLink(
                            context,
                            Uri.parse(tripTilesCopyright),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Text(
                              tripTilesAttribution,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Colors.black87,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_tileError || !tripTilesConfigured)
                    TextButton(
                      onPressed: () => setState(() {
                        _tileError = false;
                        _tileAttempt++;
                      }),
                      child: Text(
                        '${l.tripMapUnavailable} · ${l.uiRetry}',
                        maxLines: 2,
                      ),
                    ),
                  Text(
                    _label ?? (_chosen ? l.mapSelected : l.mapMove),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  if (widget.referenceOnly)
                    Text(
                      l.mapReferenceHint,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  const SizedBox(height: 6),
                  FilledButton.icon(
                    onPressed: _chosen && !_busy ? _review : null,
                    icon: const Icon(Icons.place_outlined),
                    label: Text(l.mapReview),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocationReview extends StatefulWidget {
  const _LocationReview({
    required this.point,
    required this.resolved,
    required this.wilayas,
    required this.referenceOnly,
  });
  final TripCoordinates point;
  final MapPlace? resolved;
  final List<AgencyCatalogOption> wilayas;
  final bool referenceOnly;
  @override
  State<_LocationReview> createState() => _LocationReviewState();
}

class _LocationReviewState extends State<_LocationReview> {
  late final _city = TextEditingController(text: widget.resolved?.city);
  late final _address = TextEditingController(text: widget.resolved?.label);
  late String? _code =
      widget.wilayas.any((w) => w.code == widget.resolved?.wilayaCode)
      ? widget.resolved?.wilayaCode
      : null;
  @override
  void dispose() {
    _city.dispose();
    _address.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final complete =
        _code != null &&
        _city.text.trim().isNotEmpty &&
        _address.text.trim().isNotEmpty &&
        _city.text.trim().length <= 120;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.mapReview, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          if (widget.referenceOnly)
            Text(widget.resolved?.label ?? l.mapUnavailable)
          else ...[
            if (!complete) Text(l.mapManual),
            DropdownButtonFormField<String>(
              initialValue: _code,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.uiWilaya),
              items: [
                for (final w in widget.wilayas)
                  DropdownMenuItem(
                    value: w.code,
                    child: Text(w.localizedLabel(context)),
                  ),
              ],
              onChanged: (v) => setState(() => _code = v),
            ),
            TextField(
              controller: _city,
              maxLength: 120,
              decoration: InputDecoration(labelText: l.uiCity2),
              onChanged: (_) => setState(() {}),
            ),
            TextField(
              controller: _address,
              decoration: InputDecoration(labelText: l.uiAddress),
              onChanged: (_) => setState(() {}),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: widget.referenceOnly || complete
                ? () => Navigator.pop(
                    context,
                    MapPlace(
                      widget.point,
                      _address.text.trim().isEmpty
                          ? l.mapSelected
                          : _address.text.trim(),
                      city: _city.text.trim(),
                      wilayaCode: _code,
                    ),
                  )
                : null,
            child: Text(l.mapConfirm),
          ),
        ],
      ),
    );
  }
}
