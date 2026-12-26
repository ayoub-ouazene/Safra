import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/widgets/contact_actions.dart';
import '../../l10n/l10n.dart';
import '../../providers/api_providers.dart';
import '../agency/presentation/agency_design.dart';
import '../trip_details/trip_location_map.dart';

class _Member {
  _Member(Map<String, dynamic> item)
    : id = item['id'] as String,
      name = item['name'] as String,
      phone = item['phone'] as String?,
      waiting = item['awaiting_fix'] == true,
      position = item['fix'] == null
          ? null
          : LatLng(
              (item['fix']['latitude'] as num).toDouble(),
              (item['fix']['longitude'] as num).toDouble(),
            ),
      accuracy = (item['fix']?['accuracy'] as num?)?.ceil(),
      updated = DateTime.tryParse(item['fix']?['updated_at'] as String? ?? '');
  final String id;
  final String name;
  final String? phone;
  final bool waiting;
  final LatLng? position;
  final int? accuracy;
  final DateTime? updated;

  bool fresh(DateTime now) =>
      updated != null && now.difference(updated!) < const Duration(seconds: 90);
}

class TravelerMap extends ConsumerStatefulWidget {
  const TravelerMap({required this.tripId, this.tileProvider, super.key});
  final String tripId;
  final TileProvider? tileProvider;

  @override
  ConsumerState<TravelerMap> createState() => _TravelerMapState();
}

class _TravelerMapState extends ConsumerState<TravelerMap>
    with WidgetsBindingObserver {
  final _controller = MapController();
  final _scroll = ScrollController();
  final _elapsed = Stopwatch();
  List<_Member> _people = [];
  String? _selected;
  DateTime? _serverTime;
  DateTime? _end;
  Timer? _poll;
  Timer? _expiry;
  CancelToken? _request;
  bool _failed = false;
  bool _closed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resume();
  }

  void _resume() {
    _poll?.cancel();
    _load();
  }

  void _pause() {
    _poll?.cancel();
    _expiry?.cancel();
    _request?.cancel();
    _request = null;
    _people = [];
    _serverTime = null;
    _selected = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _resume();
    } else {
      setState(_pause);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pause();
    _controller.dispose();
    _scroll.dispose();
    super.dispose();
  }

  DateTime get _now => _serverTime!.add(_elapsed.elapsed);

  void _expire() {
    _expiry?.cancel();
    final now = _now;
    if (!now.isBefore(_end!)) {
      setState(() {
        _pause();
        _closed = true;
      });
      return;
    }
    var next = _end!;
    for (final person in _people.where((p) => p.fresh(now))) {
      final stale = person.updated!.add(const Duration(seconds: 90));
      if (stale.isBefore(next)) next = stale;
    }
    _expiry = Timer(next.difference(now), _expire);
    setState(() {});
  }

  Future<void> _load() async {
    if (_request != null || _closed) return;
    final token = CancelToken();
    _request = token;
    final clock = Stopwatch()..start();
    try {
      final result = await ref
          .read(dioProvider)
          .get<Map<String, dynamic>>(
            '/agency/trips/${widget.tripId}/locations',
            cancelToken: token,
          );
      if (!mounted || token.isCancelled) return;
      final data = result.data!;
      _people = (data['items'] as List)
          .cast<Map<String, dynamic>>()
          .map(_Member.new)
          .toList();
      _end = DateTime.parse(data['ends_at'] as String);
      _serverTime = DateTime.parse(data['server_now'] as String)
          .add(clock.elapsed);
      _elapsed
        ..reset()
        ..start();
      _failed = false;
      _expire();
    } catch (error) {
      if (!mounted || token.isCancelled) return;
      _expiry?.cancel();
      setState(() {
        _people = [];
        _serverTime = null;
        _failed = true;
        _closed =
            error is DioException &&
            [401, 403, 404].contains(error.response?.statusCode);
        if (_closed) _poll?.cancel();
      });
    } finally {
      if (_request == token) {
        _request = null;
        _poll?.cancel();
        if (mounted && !_closed) {
          final waiting = _people.any((member) => member.waiting);
          _poll = Timer(Duration(seconds: waiting ? 4 : 15), _load);
        }
      }
    }
  }

  CameraFit _fit(List<_Member> live) => CameraFit.coordinates(
    coordinates: live.map((p) => p.position!).toList(),
    padding: const EdgeInsets.all(48),
    maxZoom: 15,
  );

  void _focus(_Member member) {
    setState(() => _selected = member.id);
    _controller.move(member.position!, 16);
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
    );
  }

  Widget _map(List<_Member> live) {
    final l = context.l10n;
    final selected = live.where((person) => person.id == _selected).firstOrNull;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 300,
        child: Stack(
          fit: StackFit.expand,
          children: [
            FlutterMap(
              mapController: _controller,
              options: MapOptions(
                initialCameraFit: _fit(live),
                maxZoom: 18,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  tileProvider: widget.tileProvider,
                  urlTemplate: tripTilesUrl,
                  userAgentPackageName: 'com.safra.app',
                  panBuffer: 0,
                ),
                MarkerLayer(
                  markers: [
                    for (final (i, member) in live.indexed)
                      Marker(
                        point: member.position!,
                        width: 44,
                        height: 44,
                        child: Semantics(
                          button: true,
                          label: member.name,
                          child: GestureDetector(
                            onTap: () => _focus(member),
                            child: CircleAvatar(
                              backgroundColor: Colors.white,
                              child: CircleAvatar(
                                radius: 18,
                                backgroundColor: member.id == _selected
                                    ? Colors.black87
                                    : SafraColors.primary,
                                child: Text(
                                  '${i + 1}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            PositionedDirectional(
              top: 10,
              end: 10,
              child: IconButton.filled(
                tooltip: l.liveRecenter,
                icon: const Icon(Icons.center_focus_strong),
                onPressed: () {
                  setState(() => _selected = null);
                  _controller.fitCamera(_fit(live));
                },
              ),
            ),
            if (selected != null)
              PositionedDirectional(
                start: 10,
                top: 10,
                end: 68,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text(
                      selected.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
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
                    padding: const EdgeInsets.all(5),
                    child: Text(
                      tripTilesAttribution,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final now = _serverTime == null ? null : _now;
    final live = _people.where((p) => now != null && p.fresh(now)).toList();
    final pending = _people
        .where((p) => p.waiting || (p.position != null && !p.fresh(now!)))
        .toList();
    final off = _people.where((p) => !p.waiting && p.position == null).toList();
    return Scaffold(
      appBar: AgencyTopBar(
        title: l.liveMap,
        onBack: () => Navigator.pop(context),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (_closed || _failed)
                Center(
                  child: Column(
                    children: [
                      Text(
                        _closed ? l.liveUnavailable : l.liveRosterError,
                        textAlign: TextAlign.center,
                      ),
                      if (!_closed)
                        TextButton(onPressed: _load, child: Text(l.uiRetry)),
                    ],
                  ),
                )
              else if (now == null)
                const Center(child: CircularProgressIndicator())
              else ...[
                if (live.isNotEmpty && tripTilesConfigured)
                  _map(live)
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.location_off_outlined,
                            color: SafraColors.primary,
                            size: 32,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            live.isNotEmpty
                                ? l.liveRosterError
                                : pending.isNotEmpty
                                ? l.livePending
                                : l.liveEmpty,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                for (final (label, members) in [
                  (l.liveSharing, live),
                  if (pending.isNotEmpty) (l.livePending, pending),
                  (l.liveOff, off),
                ]) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 20, bottom: 6),
                    child: Text(
                      '$label  ·  ${members.length}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  for (final (i, member) in members.indexed)
                    Card(
                      child: ListTile(
                        contentPadding: const EdgeInsetsDirectional.only(
                          start: 12,
                          end: 4,
                        ),
                        onTap: members == live && tripTilesConfigured
                            ? () => _focus(member)
                            : null,
                        leading: members == live
                            ? CircleAvatar(
                                radius: 16,
                                backgroundColor: SafraColors.primary,
                                foregroundColor: Colors.white,
                                child: Text('${i + 1}'),
                              )
                            : Icon(
                                members == pending
                                    ? Icons.location_searching
                                    : Icons.location_off_outlined,
                              ),
                        title: Text(member.name),
                        subtitle: members == live
                            ? Text(
                                '${l.liveAsOf} ${TimeOfDay.fromDateTime(member.updated!.toLocal()).format(context)} · ±${member.accuracy} ${l.liveMeters}',
                              )
                            : null,
                        trailing: ContactActions(
                          phone: member.phone,
                          compact: true,
                        ),
                      ),
                    ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
