import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../l10n/l10n.dart';
import '../agency_catalogs.dart';
import '../agency_models.dart';
import '../agency_provider.dart';
import 'agency_forms.dart';

enum _TripField {
  title('title'),
  description('description'),
  departure('starts_at'),
  returning('ends_at'),
  departureWilaya('departure_wilaya_code'),
  departureCity('departure_city'),
  meetingPoint('departure_location'),
  destinationWilaya('destination_wilaya_code'),
  destinationCity('destination_city'),
  destinationLocation('destination_location');

  const _TripField(this.apiName);

  final String apiName;

  bool get descriptive => this == title || this == description;

  String label(BuildContext context) =>
      context.l10n.publishedTripField(apiName)!;
}

class AgencyPublishedTripPage extends ConsumerStatefulWidget {
  const AgencyPublishedTripPage({required this.tripId, super.key});

  final String tripId;

  @override
  ConsumerState<AgencyPublishedTripPage> createState() =>
      _AgencyPublishedTripPageState();
}

class _AgencyPublishedTripPageState
    extends ConsumerState<AgencyPublishedTripPage> {
  late Future<(AgencyPublishedTripDetails, List<AgencyCatalogOption>)> _loaded;

  @override
  void initState() {
    super.initState();
    _loaded = _load();
  }

  Future<(AgencyPublishedTripDetails, List<AgencyCatalogOption>)>
  _load() async {
    final details = await ref
        .read(agencyRepositoryProvider)
        .fetchPublishedTripDetails(widget.tripId);
    return (details, await loadWilayas());
  }

  void _reload() {
    final next = _load();
    setState(() {
      _loaded = next;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.publishedTripEdit)),
    body: SafeArea(
      child: FutureBuilder(
        future: _loaded,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snapshot.data;
          if (data != null) {
            return _PublishedTripForm(
              key: ObjectKey(_loaded),
              details: data.$1,
              wilayas: data.$2,
              onReload: _reload,
            );
          }
          final error = snapshot.error;
          return ListView(
            padding: const EdgeInsets.all(SafraSpacing.lg),
            children: [
              Text(
                error is ApiException && error.statusCode == 409
                    ? context.l10n.publishedTripIneligible
                    : context.l10n.publishedTripLoadFailed,
              ),
              OutlinedButton(
                onPressed: _reload,
                child: Text(context.l10n.uiRetry),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _PublishedTripForm extends ConsumerStatefulWidget {
  const _PublishedTripForm({
    required this.details,
    required this.wilayas,
    required this.onReload,
    super.key,
  });

  final AgencyPublishedTripDetails details;
  final List<AgencyCatalogOption> wilayas;
  final VoidCallback onReload;

  @override
  ConsumerState<_PublishedTripForm> createState() => _PublishedTripFormState();
}

class _PublishedTripFormState extends ConsumerState<_PublishedTripForm> {
  static const _algeriaOffset = Duration(hours: 1);
  final _form = GlobalKey<FormState>();
  late final Map<_TripField, String> _original;
  late final Map<_TripField, String> _values;
  bool _busy = false;
  bool _saving = false;
  bool _reloadRequired = false;
  String? _error;

  AgencyTrip get _trip => widget.details.trip;
  bool get _offline => !ref.read(connectivityServiceProvider).canUseBackend;

  @override
  void initState() {
    super.initState();
    _original = {
      _TripField.title: _trip.title,
      _TripField.description: _trip.description,
      _TripField.departure: _trip.startsAt.toUtc().toIso8601String(),
      _TripField.returning: _trip.endsAt.toUtc().toIso8601String(),
      _TripField.departureWilaya: _trip.departureWilayaCode,
      _TripField.departureCity: _trip.departureCity,
      _TripField.meetingPoint: _trip.departureLocation,
      _TripField.destinationWilaya: _trip.destinationWilayaCode,
      _TripField.destinationCity: _trip.destinationCity,
      _TripField.destinationLocation: _trip.destinationLocation,
    };
    _values = Map.of(_original);
  }

  bool _enabled(_TripField field) =>
      !_busy &&
      !_reloadRequired &&
      !_offline &&
      (field.descriptive || !widget.details.operationsLocked);

  @override
  Widget build(BuildContext context) {
    ref.watch(connectionStatusProvider);
    final l10n = context.l10n;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SafraSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.publishedTripEditHint),
                if (widget.details.operationsLocked) ...[
                  const SizedBox(height: SafraSpacing.sm),
                  Text(l10n.publishedTripOperationsLocked),
                ],
                for (final field in _TripField.values) ...[
                  const SizedBox(height: SafraSpacing.md),
                  _input(field),
                ],
                const SizedBox(height: SafraSpacing.lg),
                if (_offline || _error != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: Text(_offline ? l10n.publishedTripOffline : _error!),
                  ),
                  const SizedBox(height: SafraSpacing.sm),
                ],
                if (_reloadRequired)
                  OutlinedButton(
                    onPressed: _offline ? null : widget.onReload,
                    child: Text(l10n.publishedTripReload),
                  )
                else
                  FilledButton(
                    onPressed: _busy || _offline ? null : _review,
                    child: _saving
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.publishedTripReview),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _input(_TripField field) {
    final key = ValueKey(field.apiName);
    final label = field.label(context);
    final enabled = _enabled(field);
    return switch (field) {
      _TripField.departure || _TripField.returning => OutlinedButton(
        key: key,
        onPressed: enabled ? () => _pickInstant(field) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: SafraSpacing.sm),
          child: Text('$label\n${_display(field, _values[field]!)}'),
        ),
      ),
      _TripField.departureWilaya ||
      _TripField.destinationWilaya => DropdownButtonFormField<String>(
        key: key,
        initialValue:
            widget.wilayas.any((option) => option.code == _values[field])
            ? _values[field]
            : null,
        decoration: InputDecoration(labelText: label),
        isExpanded: true,
        items: [
          for (final option in widget.wilayas)
            DropdownMenuItem(
              value: option.code,
              child: Text(option.localizedLabel(context)),
            ),
        ],
        onChanged: enabled
            ? (value) {
                if (value != null) _values[field] = value;
              }
            : null,
      ),
      _ => TextFormField(
        key: key,
        initialValue: _values[field],
        readOnly: !enabled,
        decoration: InputDecoration(labelText: label),
        textCapitalization: TextCapitalization.sentences,
        maxLines: field == _TripField.description ? 4 : 1,
        maxLength: switch (field) {
          _TripField.title => 180,
          _TripField.departureCity || _TripField.destinationCity => 120,
          _ => null,
        },
        validator: (value) => value == null || value.trim().isEmpty
            ? context.l10n.publishedTripRequired
            : null,
        onChanged: (value) => _values[field] = value,
      ),
    };
  }

  DateTime _algeriaTime(String value) =>
      DateTime.parse(value).toUtc().add(_algeriaOffset);

  String _display(_TripField field, String value) {
    switch (field) {
      case _TripField.departure:
      case _TripField.returning:
        final date = _algeriaTime(value);
        final localizations = MaterialLocalizations.of(context);
        return '${localizations.formatMediumDate(date)} · '
            '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date), alwaysUse24HourFormat: true)}';
      case _TripField.departureWilaya:
      case _TripField.destinationWilaya:
        for (final option in widget.wilayas) {
          if (option.code == value) return option.localizedLabel(context);
        }
        return value;
      default:
        return value;
    }
  }

  Future<void> _pickInstant(_TripField field) async {
    FocusScope.of(context).unfocus();
    final current = _algeriaTime(_values[field]!);
    final now = DateTime.now().toUtc().add(_algeriaOffset);
    final today = DateTime(now.year, now.month, now.day);
    final currentDate = DateTime(current.year, current.month, current.day);
    final horizon = DateTime(now.year + 10, 12, 31);
    final date = await showDatePicker(
      context: context,
      initialDate: currentDate.isBefore(today) ? today : currentDate,
      firstDate: today,
      lastDate: currentDate.isAfter(horizon) ? currentDate : horizon,
    );
    if (!mounted || date == null || !_enabled(field)) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (!mounted || time == null || !_enabled(field)) return;
    if (date == currentDate && time == TimeOfDay.fromDateTime(current)) return;
    final utc = DateTime.utc(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    ).subtract(_algeriaOffset);
    setState(() => _values[field] = utc.toIso8601String());
  }

  Future<void> _review() async {
    if (_busy || _offline || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final l10n = context.l10n;
    final changes = {
      for (final entry in _values.entries)
        if (entry.value.trim() != _original[entry.key]!.trim())
          entry.key: entry.value.trim(),
    };
    final start = DateTime.parse(_values[_TripField.departure]!);
    final end = DateTime.parse(_values[_TripField.returning]!);
    final error = changes.isEmpty
        ? l10n.publishedTripNoChanges
        : !start.isAfter(DateTime.now()) || end.isBefore(start)
        ? l10n.publishedTripDateInvalid
        : expeditionDurationDays(start, end) > 365
        ? l10n.publishedTripTooLong
        : null;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: Text(l10n.publishedTripReview),
          content: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.publishedTripNotify),
              for (final entry in changes.entries)
                Padding(
                  padding: const EdgeInsets.only(top: SafraSpacing.md),
                  child: Text(
                    '${entry.key.label(context)}\n'
                    '${l10n.publishedTripPrevious(_display(entry.key, _original[entry.key]!))}\n'
                    '${l10n.publishedTripUpdatedValue(_display(entry.key, entry.value))}',
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.uiCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.uiSaveChanges),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true || _offline) return;
      setState(() => _saving = true);
      await ref
          .read(agencyRepositoryProvider)
          .updatePublishedTripDetails(
            _trip.id,
            widget.details.revision,
            changes.map((field, value) => MapEntry(field.apiName, value)),
          );
      if (!mounted) return;
      ref.invalidate(agencyTripsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l10n.publishedTripSaved)));
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/agency/trips/${_trip.id}');
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _reloadRequired = error.statusCode == 409;
        _error = switch (error.code) {
          'TRIP_REVISION_CONFLICT' => l10n.publishedTripConflict,
          'TRIP_STATE_CONFLICT' => l10n.publishedTripIneligible,
          'TRIP_CHECKIN_STARTED' => l10n.publishedTripOperationsLocked,
          'TRIP_DATE_INVALID' => l10n.publishedTripDateInvalid,
          _ => l10n.publishedTripSaveFailed,
        };
      });
    } catch (_) {
      if (mounted) setState(() => _error = l10n.publishedTripSaveFailed);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _saving = false;
        });
      }
    }
  }
}
