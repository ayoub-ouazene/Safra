import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../app/session_gate.dart';
import '../../../app/startup_splash.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/theme/safra_colors.dart';
import '../../../core/widgets/safra_page_header.dart';
import '../../../l10n/l10n.dart';
import '../../../l10n/formatters.dart';
import 'checkin_repository.dart';
import 'offline_checkin.dart';

export 'offline_checkin.dart' show checkinRepositoryProvider;

class AgencyCheckinPage extends ConsumerStatefulWidget {
  const AgencyCheckinPage({required this.tripId, super.key});
  final String tripId;

  @override
  ConsumerState<AgencyCheckinPage> createState() => _AgencyCheckinPageState();
}

class _AgencyCheckinPageState extends ConsumerState<AgencyCheckinPage> {
  final _search = TextEditingController();
  CheckinSummary? _summary;
  String? _summaryOwner;
  String? _error;
  String? _attendance;
  int _offset = 0;
  bool _loading = true;
  bool _busy = false;
  int _loadVersion = 0;
  Timer? _expiration;

  bool get _restricted =>
      ref.read(sessionGateProvider).state == SessionState.agencyCheckin;
  bool get _offline =>
      _restricted || ref.read(connectivityServiceProvider).showingSavedData;

  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _expiration?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final version = ++_loadVersion;
    final owner = ref.read(sessionGateProvider).userId;
    if (_offline) {
      ref.invalidate(offlineCheckinStatusProvider(widget.tripId));
      setState(() {
        _summary = null;
        _loading = false;
        _error = null;
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final summary = await ref
          .read(checkinRepositoryProvider)
          .summary(
            widget.tripId,
            query: _search.text.trim(),
            attendance: _attendance,
            offset: _offset,
          );
      if (mounted &&
          version == _loadVersion &&
          owner == ref.read(sessionGateProvider).userId) {
        setState(() {
          _summary = summary;
          _summaryOwner = owner;
        });
        if (summary.state != 'open') await _invalidateRoster();
      }
    } catch (error) {
      if (mounted && version == _loadVersion) {
        if (error is ApiException && error.statusCode == 404) {
          setState(() => _summary = null);
          await _invalidateRoster();
        }
        if (!mounted || version != _loadVersion) return;
        setState(() => _error = context.l10n.checkinLoadFailed);
      }
    } finally {
      if (mounted && version == _loadVersion) setState(() => _loading = false);
    }
  }

  Future<void> _invalidateRoster() async {
    final service = ref.read(offlineCheckinProvider);
    try {
      if ((await service.status(widget.tripId)).expiresAt != null) {
        await service.invalidateRoster(widget.tripId);
      }
    } catch (_) {
      // Storage errors are displayed separately from live check-in.
    }
  }

  Future<void> _action(
    Future<void> Function() call, {
    bool refreshRoster = false,
  }) async {
    if (_busy || _offline) return;
    setState(() => _busy = true);
    try {
      await call();
      if (mounted && refreshRoster) {
        final service = ref.read(offlineCheckinProvider);
        try {
          if ((await service.status(widget.tripId)).expiresAt != null) {
            await service.invalidateRoster(widget.tripId);
            await service.prepare(widget.tripId);
          }
        } catch (_) {
          // Attendance was confirmed online. The offline panel shows readiness.
        }
      }
      await _load();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiException && error.statusCode == 409
                  ? context.l10n.checkinClosed
                  : context.l10n.checkinActionFailed,
            ),
          ),
        );
        if (error is ApiException && error.statusCode == 409) await _load();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openScanner() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => _TicketScannerPage(scan: _scan)),
    );
    if (mounted) _load();
  }

  Future<void> _prepare() =>
      _action(() => ref.read(offlineCheckinProvider).prepare(widget.tripId));

  Future<void> _synchronize() async {
    final service = ref.read(offlineCheckinProvider);
    try {
      await service.synchronize();
      await _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.l10n.checkinSyncRetry)));
      }
    }
  }

  Future<CheckinResult> _scan(String code) async {
    if (!mounted) return const CheckinResult('unavailable', '');
    if (!_offline) {
      try {
        final live = await ref
            .read(checkinRepositoryProvider)
            .scan(widget.tripId, code);
        if (mounted) {
          try {
            await ref
                .read(offlineCheckinProvider)
                .confirmLiveScan(widget.tripId, code);
          } catch (_) {
            // The live scan succeeded independently of local storage.
          }
        }
        return live;
      } on ApiException catch (error) {
        if (!mounted || (error.statusCode != null && error.statusCode! < 500)) {
          rethrow;
        }
      }
    }
    try {
      final result = await ref
          .read(offlineCheckinProvider)
          .scan(widget.tripId, code);
      return CheckinResult(result.name, '');
    } catch (_) {
      return const CheckinResult('local_error', '');
    }
  }

  Future<bool> _confirm(String title) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.l10n.checkinKeep),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(context.l10n.checkinConfirm),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    if (!_loading || _summary != null) {
      markStartupContentReady(
        ref,
        context,
        routePath: '/agency/trips/${widget.tripId}/check-in',
      );
    }
    ref.listen(connectionStatusProvider, (previous, next) {
      const disconnected = {
        SafraConnection.offline,
        SafraConnection.backendUnavailable,
      };
      if (disconnected.contains(previous) != disconnected.contains(next)) {
        unawaited(Future<void>.microtask(_load));
      }
    });
    final statusProvider = offlineCheckinStatusProvider(widget.tripId);
    ref.listen(statusProvider, (previous, next) {
      if (next.valueOrNull case final status?) {
        _expiration?.cancel();
        final remaining = status.expiresAt?.difference(DateTime.now());
        if (remaining != null && remaining > Duration.zero) {
          _expiration = Timer(remaining, () {
            if (mounted) setState(() {});
          });
        }
        final prior = previous?.valueOrNull;
        if (!_offline &&
            (status.synchronized > (prior?.synchronized ?? 0) ||
                (prior?.owner != null && prior?.owner != status.owner))) {
          unawaited(Future<void>.microtask(_load));
        }
      }
    });
    final offlineState = ref.watch(statusProvider);
    final owner = ref.read(sessionGateProvider).userId;
    final saved = offlineState.valueOrNull;
    final cached = saved?.owner == owner ? saved : null;
    final offline = _offline;
    final s = offline || _summaryOwner != owner ? null : _summary;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SafraPageHeader(
                title: l.checkinTitle,
                showBack: true,
                fallbackPath: _restricted
                    ? '/agency/offline-check-in'
                    : '/agency/trips/${widget.tripId}',
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
                  children: [
                    if (offline && cached?.title != null)
                      Text(
                        cached!.title!,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    if (cached?.preparedAt != null ||
                        offline ||
                        s?.state == 'open')
                      _offlinePanel(cached, offline, s?.state == 'open'),
                    if (offlineState.hasError) Text(l.checkinLocalStorageError),
                    if (offline && cached?.usableAt(DateTime.now()) == true)
                      FilledButton.icon(
                        onPressed: _openScanner,
                        icon: const Icon(Icons.qr_code_scanner),
                        label: Text(l.checkinScan),
                      ),
                    if (_loading && s == null)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(48),
                          child: CircularProgressIndicator(),
                        ),
                      )
                    else if (_error != null && s == null) ...[
                      Text(_error!, textAlign: TextAlign.center),
                      TextButton(onPressed: _load, child: Text(l.uiRetry)),
                    ] else if (s != null) ...[
                      Text(
                        s.tripTitle,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      _Overview(summary: s),
                      const SizedBox(height: 16),
                      if (s.state == 'not_started' || s.state == 'ended')
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            s.state == 'ended'
                                ? l.checkinEndedHint
                                : l.checkinStartHint,
                          ),
                        ),
                      if (s.state == 'not_started' || s.state == 'ended')
                        FilledButton.icon(
                          onPressed: _busy
                              ? null
                              : () => _action(
                                  () => ref
                                      .read(checkinRepositoryProvider)
                                      .start(widget.tripId),
                                ),
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: Text(
                            s.state == 'ended'
                                ? l.checkinReopen
                                : l.checkinStart,
                          ),
                        ),
                      if (s.state == 'open') ...[
                        FilledButton.icon(
                          onPressed: _busy ? null : _openScanner,
                          icon: const Icon(Icons.qr_code_scanner),
                          label: Text(l.checkinScan),
                        ),
                        const SizedBox(height: 6),
                        TextButton.icon(
                          onPressed: _busy || (cached?.pending ?? 0) > 0
                              ? null
                              : () async {
                                  if (await _confirm(l.checkinEndConfirm)) {
                                    await _action(
                                      () => ref
                                          .read(checkinRepositoryProvider)
                                          .end(widget.tripId),
                                    );
                                  }
                                },
                          icon: const Icon(Icons.stop_circle_outlined),
                          label: Text(l.checkinEnd),
                        ),
                      ],
                      const Divider(height: 36),
                      Text(
                        l.checkinRoster,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _search,
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: l.checkinSearch,
                          border: const OutlineInputBorder(),
                        ),
                        onSubmitted: (_) {
                          _offset = 0;
                          _load();
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(child: _filter(l.checkinAll, null)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _filter(l.checkinPresent, 'checked_in'),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _filter(l.checkinAbsent, 'not_checked_in'),
                          ),
                        ],
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Text(_error!),
                        ),
                      if (s.items.isEmpty && !_loading)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            l.checkinEmpty,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      for (final person in s.items)
                        _person(person, s.state == 'open'),
                      if (s.filteredTotal > 50)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            TextButton(
                              onPressed: _offset > 0
                                  ? () {
                                      _offset -= 50;
                                      _load();
                                    }
                                  : null,
                              child: Text(l.checkinPrevious),
                            ),
                            Text(
                              '${_offset + 1}–${(_offset + s.items.length)} / ${s.filteredTotal}',
                            ),
                            TextButton(
                              onPressed:
                                  _offset + s.items.length < s.filteredTotal
                                  ? () {
                                      _offset += 50;
                                      _load();
                                    }
                                  : null,
                              child: Text(l.checkinNext),
                            ),
                          ],
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _offlinePanel(OfflineCheckinStatus? status, bool offline, bool open) {
    final l = context.l10n;
    final prepared = status?.preparedAt;
    final usable = status?.usableAt(DateTime.now()) == true;
    final pending = status?.pending ?? 0;
    final conflicts = status?.conflicts ?? const <(DateTime, String)>[];
    final service = ref.read(offlineCheckinProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              usable
                  ? l.checkinOfflineAvailable
                  : prepared == null
                  ? l.checkinOfflineNotPrepared
                  : l.checkinOfflineExpired,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (prepared != null)
              Text(
                l.checkinOfflineRefreshed(localizedDateTime(context, prepared)),
              ),
            if (offline && usable)
              Text(
                l.checkinOfflineRosterCount(
                  status!.serverConfirmed,
                  status.tickets,
                ),
              ),
            if (pending > 0) Text(l.checkinSyncPending(pending)),
            if ((status?.synchronized ?? 0) > 0)
              Text(l.checkinSyncCompleted(status!.synchronized)),
            if (conflicts.isNotEmpty)
              ExpansionTile(
                tilePadding: EdgeInsets.zero,
                title: Text(l.checkinSyncConflicts(conflicts.length)),
                children: [
                  for (final (recordedAt, reason) in conflicts)
                    ListTile(
                      dense: true,
                      title: Text(switch (reason) {
                        'session_closed' => l.checkinClosed,
                        'attendance_changed' => l.checkinSyncAttendanceChanged,
                        'ticket_inactive' => l.checkinInvalid,
                        'invalid_snapshot' => l.checkinOfflineExpired,
                        'trip_unavailable' => l.checkinSyncTripUnavailable,
                        _ => l.checkinActionFailed,
                      }),
                      subtitle: Text(localizedDateTime(context, recordedAt)),
                    ),
                ],
              ),
            if ((!offline && open) ||
                (pending > 0 &&
                    !_restricted &&
                    ref.read(connectivityServiceProvider).canUseBackend))
              Wrap(
                spacing: 8,
                children: [
                  if (!offline && open)
                    TextButton.icon(
                      onPressed: _busy || pending > 0 || service.synchronizing
                          ? null
                          : _prepare,
                      icon: const Icon(Icons.download_for_offline_outlined),
                      label: Text(
                        usable
                            ? l.checkinOfflineRefresh
                            : l.checkinOfflinePrepare,
                      ),
                    ),
                  if (pending > 0)
                    TextButton.icon(
                      onPressed: service.synchronizing ? null : _synchronize,
                      icon: const Icon(Icons.sync),
                      label: Text(l.checkinSyncNow),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _filter(String label, String? value) {
    final selected = _attendance == value;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: () {
          setState(() {
            _attendance = value;
            _offset = 0;
          });
          _load();
        },
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 56),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          backgroundColor: selected ? SafraColors.primary : Colors.white,
          foregroundColor: selected ? Colors.white : SafraColors.ink,
          side: BorderSide(
            color: selected ? SafraColors.primary : SafraColors.line,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            height: 1.15,
          ),
        ),
      ),
    );
  }

  Widget _person(CheckinPerson person, bool open) {
    final l = context.l10n;
    final present = person.checkedInAt != null;
    return Card(
      margin: const EdgeInsets.only(top: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: present
                  ? SafraColors.primary.withValues(alpha: .12)
                  : Colors.grey.shade100,
              child: Icon(
                present ? Icons.check : Icons.person_outline,
                color: present ? SafraColors.primary : Colors.grey.shade600,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    person.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    person.isPrimary
                        ? l.checkinPrimary
                        : l.checkinCompanion(person.order),
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  Text(
                    present
                        ? '${l.checkinPresent} · ${localizedDateTime(context, person.checkedInAt!)}'
                        : l.checkinAbsent,
                    style: TextStyle(
                      color: present
                          ? SafraColors.primary
                          : Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            if (open)
              IconButton(
                tooltip: present ? l.checkinUndo : l.checkinMark,
                onPressed: _busy
                    ? null
                    : () async {
                        if (present && !await _confirm(l.checkinUndoConfirm)) {
                          return;
                        }
                        await _action(() async {
                          final repo = ref.read(checkinRepositoryProvider);
                          if (present) {
                            await repo.undo(widget.tripId, person.id);
                          } else {
                            await repo.mark(widget.tripId, person.id);
                          }
                        }, refreshRoster: true);
                      },
                icon: Icon(
                  present ? Icons.undo : Icons.person_add_alt_1_outlined,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.summary});
  final CheckinSummary summary;
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final label = switch (summary.state) {
      'open' => l.checkinOpen,
      'ended' => l.checkinEnded,
      'not_started' => l.checkinNotStarted,
      'cancelled' => l.checkinCancelled,
      _ => l.checkinExpired,
    };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SafraColors.primary.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: SafraColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _metric(
                  context,
                  summary.checkedIn,
                  l.checkinPresent,
                  'checkinPresentCount',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _metric(
                  context,
                  summary.total - summary.checkedIn,
                  l.checkinAbsent,
                  'checkinAbsentCount',
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LinearProgressIndicator(
            value: summary.total == 0 ? 0 : summary.checkedIn / summary.total,
            minHeight: 7,
            borderRadius: BorderRadius.circular(8),
          ),
        ],
      ),
    );
  }

  Widget _metric(BuildContext context, int count, String label, String key) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '$count',
              key: Key(key),
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
      );
}

class _TicketScannerPage extends StatefulWidget {
  const _TicketScannerPage({required this.scan});
  final Future<CheckinResult> Function(String code) scan;
  @override
  State<_TicketScannerPage> createState() => _TicketScannerPageState();
}

class _TicketScannerPageState extends State<_TicketScannerPage> {
  final _camera = MobileScannerController(
    formats: [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  bool _processing = false;
  String? _message;
  Color _resultColor = Colors.black87;

  @override
  void dispose() {
    _camera.dispose();
    super.dispose();
  }

  Future<void> _detect(BarcodeCapture capture) async {
    if (_processing || capture.barcodes.isEmpty) return;
    final code = capture.barcodes.first.rawValue;
    if (code == null) return;
    setState(() {
      _processing = true;
      _message = null;
    });
    try {
      await _camera.stop();
      final result = await widget.scan(code);
      if (!mounted) return;
      setState(() {
        final l = context.l10n;
        _resultColor = switch (result.result) {
          'checked_in' || 'recorded' => SafraColors.primary,
          'invalid' || 'unavailable' || 'local_error' => Colors.red.shade700,
          _ => SafraColors.noticeText,
        };
        _message = switch (result.result) {
          'checked_in' => l.checkinScanSuccess(result.name),
          'recorded' => l.checkinOfflineRecorded,
          'duplicate' => l.checkinOfflineDuplicate,
          'invalid' => l.checkinInvalid,
          'unavailable' => l.checkinOfflineUnavailable,
          'local_error' => l.checkinLocalStorageError,
          _ => l.checkinAlreadyPresent(result.name),
        };
      });
    } catch (error) {
      if (!mounted) return;
      final status = error is ApiException ? error.statusCode : null;
      setState(() {
        _resultColor = Colors.red.shade700;
        _message = status == 422
            ? context.l10n.checkinInvalid
            : status == 409
            ? context.l10n.checkinClosed
            : context.l10n.checkinNetworkError;
      });
    }
  }

  Future<void> _next() async {
    if (!mounted) return;
    setState(() {
      _processing = false;
      _message = null;
    });
    await _camera.start();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(l.checkinScan),
        foregroundColor: Colors.white,
        backgroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on_outlined),
            tooltip: l.checkinTorch,
            onPressed: _camera.toggleTorch,
          ),
          IconButton(
            icon: const Icon(Icons.cameraswitch_outlined),
            tooltip: l.checkinSwitchCamera,
            onPressed: _camera.switchCamera,
          ),
        ],
      ),
      body: ValueListenableBuilder<MobileScannerState>(
        valueListenable: _camera,
        builder: (context, cameraState, _) => cameraState.error != null
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.no_photography_outlined,
                        color: Colors.white,
                        size: 54,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        l.checkinCameraError,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 18),
                      FilledButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text(l.checkinUseRoster),
                      ),
                    ],
                  ),
                ),
              )
            : Stack(
                children: [
                  MobileScanner(
                    controller: _camera,
                    onDetect: _detect,
                    errorBuilder: (context, error) => const SizedBox.shrink(),
                  ),
                  Center(
                    child: IgnorePointer(
                      child: Container(
                        width: 250,
                        height: 250,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white, width: 3),
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_processing && _message == null)
                            const CircularProgressIndicator(),
                          Text(
                            _message ?? l.checkinAim,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                              color: _message == null
                                  ? Colors.black87
                                  : _resultColor,
                            ),
                          ),
                          if (_message != null) ...[
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: _next,
                              icon: const Icon(Icons.qr_code_scanner),
                              label: Text(l.checkinNextScan),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class OfflineCheckinTripsPage extends ConsumerWidget {
  const OfflineCheckinTripsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final gate = ref.watch(sessionGateProvider);
    final saved = ref.watch(offlineCheckinTripsProvider);
    final trips = saved.valueOrNull?.entries.where(
      (trip) =>
          trip.value.owner == gate.userId &&
          trip.value.usableAt(DateTime.now()),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.checkinOfflineAvailable)),
      body: saved.isLoading && trips == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (saved.hasError) Text(l.checkinLocalStorageError),
                if (trips != null)
                  for (final trip in trips)
                    ListTile(
                      leading: const Icon(Icons.qr_code_scanner),
                      title: Text(trip.value.title ?? l.checkinTitle),
                      onTap: () =>
                          context.push('/agency/trips/${trip.key}/check-in'),
                    ),
                OutlinedButton(onPressed: gate.check, child: Text(l.uiRetry)),
              ],
            ),
    );
  }
}
