import 'package:flutter/material.dart';

import '../../../data/models/trip_coordinates.dart';
import '../../trip_details/location_picker.dart';
import '../../../data/repositories/geocoding_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/connectivity_service.dart';
import '../../../core/theme/safra_colors.dart';
import '../../../core/theme/safra_spacing.dart';
import '../../../core/theme/safra_shapes.dart';
import '../../../core/theme/safra_typography.dart';
import '../../../core/widgets/public_trip_cover.dart';
import '../../../l10n/l10n.dart';
import '../../../providers/trip_providers.dart';
import '../agency_catalogs.dart';
import '../agency_models.dart';
import '../agency_provider.dart';
import 'agency_forms.dart';
import 'agency_design.dart';
import 'agency_cover_selection.dart';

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
    appBar: AgencyTopBar(
      title: context.l10n.publishedTripEdit,
      fallbackPath: '/agency/trips/${widget.tripId}',
    ),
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
  late TripCoordinates? _departurePoint = _trip.departureCoordinates;
  late TripCoordinates? _destinationPoint = _trip.destinationCoordinates;
  final _needsPin = <bool>{};
  int _routeRevision = 0;

  void _editField(_TripField field, String value) {
    if (value == _values[field]) return;
    setState(() {
      _values[field] = value;
      if ([
            _TripField.departureWilaya,
            _TripField.departureCity,
            _TripField.meetingPoint,
          ].contains(field) &&
          _departurePoint != null) {
        _departurePoint = null;
        _needsPin.add(true);
      }
      if ([
            _TripField.destinationWilaya,
            _TripField.destinationCity,
            _TripField.destinationLocation,
          ].contains(field) &&
          _destinationPoint != null) {
        _destinationPoint = null;
        _needsPin.add(false);
      }
    });
  }

  Widget _pin(bool departure) {
    final region = departure
        ? _TripField.departureWilaya
        : _TripField.destinationWilaya;
    final city = departure
        ? _TripField.departureCity
        : _TripField.destinationCity;
    final address = departure
        ? _TripField.meetingPoint
        : _TripField.destinationLocation;
    return TripLocationPinField(
      key: ValueKey(departure ? 'departure-pin' : 'destination-pin'),
      title: departure
          ? context.l10n.mapDepartTitle
          : context.l10n.mapDestTitle,
      hint: LocationHint(
        code: _values[region],
        city: _values[city]!,
        address: _values[address]!,
      ),
      agency: departure ? ref.watch(agencyProfileProvider).valueOrNull : null,
      wilayas: widget.wilayas,
      point: departure ? _departurePoint : _destinationPoint,
      needsReview: _needsPin.contains(departure),
      onChanged: !_enabled(address)
          ? null
          : (MapPlace? place) {
              if (!_enabled(address)) return;
              setState(() {
                _needsPin.remove(departure);
                if (departure) {
                  _departurePoint = place?.point;
                } else {
                  _destinationPoint = place?.point;
                }
                if (place != null) {
                  _values[region] = place.wilayaCode!;
                  _values[city] = place.city;
                  _values[address] = place.label;
                  _routeRevision++;
                }
              });
            },
    );
  }

  bool _busy = false;
  bool _saving = false;
  bool _reloadRequired = false;
  String? _error;
  AgencyCoverSelection? _cover;
  bool _pickingCover = false;
  double? _uploadProgress;

  AgencyTrip get _trip => widget.details.trip;
  bool get _offline => !ref.read(connectivityServiceProvider).canUseBackend;

  @override
  void initState() {
    super.initState();
    _original = {
      _TripField.title: _trip.title,
      _TripField.description: _trip.description,
      _TripField.departure: _trip.startsAt!.toUtc().toIso8601String(),
      _TripField.returning: _trip.endsAt!.toUtc().toIso8601String(),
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
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _notice(
                  l10n.publishedTripEditHint,
                  Icons.info_outline_rounded,
                  SafraColors.sage,
                  SafraColors.successText,
                ),
                if (widget.details.operationsLocked) ...[
                  const SizedBox(height: SafraSpacing.sm),
                  _notice(
                    l10n.publishedTripOperationsLocked,
                    Icons.lock_outline_rounded,
                    SafraColors.softGold,
                    SafraColors.noticeText,
                  ),
                ],
                const SizedBox(height: SafraSpacing.lg),
                _coverSection(context),
                const SizedBox(height: SafraSpacing.md),
                _section(
                  l10n.expeditionTripInformation,
                  Icons.edit_note_outlined,
                  [_input(_TripField.title), _input(_TripField.description)],
                ),
                const SizedBox(height: SafraSpacing.md),
                KeyedSubtree(
                  key: ValueKey(_routeRevision),
                  child: _section(l10n.uiRoute, Icons.route_outlined, [
                    _subheading(l10n.uiDeparture2),
                    _input(_TripField.departureWilaya),
                    _input(_TripField.departureCity),
                    _input(_TripField.meetingPoint),
                    _pin(true),
                    const Divider(height: SafraSpacing.lg),
                    _subheading(l10n.uiDestination2),
                    _input(_TripField.destinationWilaya),
                    _input(_TripField.destinationCity),
                    _input(_TripField.destinationLocation),
                    _pin(false),
                  ]),
                ),
                const SizedBox(height: SafraSpacing.md),
                _section(l10n.uiSchedule, Icons.event_outlined, [
                  _input(_TripField.departure),
                  _input(_TripField.returning),
                ]),
                const SizedBox(height: SafraSpacing.lg),
                if (_offline || _error != null) ...[
                  Semantics(
                    liveRegion: true,
                    child: _notice(
                      _offline ? l10n.publishedTripOffline : _error!,
                      Icons.error_outline_rounded,
                      SafraColors.errorSurface,
                      SafraColors.error,
                    ),
                  ),
                  const SizedBox(height: SafraSpacing.sm),
                ],
                if (_reloadRequired)
                  SizedBox(
                    height: 52,
                    child: OutlinedButton(
                      onPressed: _offline ? null : widget.onReload,
                      child: Text(l10n.publishedTripReload),
                    ),
                  )
                else
                  SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: _busy || _pickingCover || _offline
                          ? null
                          : _review,
                      child: _saving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.publishedTripReview),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _coverSection(BuildContext context) {
    final l = context.l10n;
    final pending = _cover;
    final enabled = !_busy && !_pickingCover && !_offline && !_reloadRequired;
    final empty = Container(
      height: 160,
      alignment: Alignment.center,
      color: SafraColors.background,
      child: const Icon(Icons.image_outlined, size: 36),
    );
    return _section(l.expeditionCoverImageTitle, Icons.image_outlined, [
      ClipRRect(
        borderRadius: SafraShapes.cardRadius,
        child: pending == null
            ? Semantics(
                image: true,
                label: l.publishedCoverCurrent,
                child: PublicTripCover(
                  tripId: _trip.id,
                  url: widget.details.cover?.url,
                  height: 160,
                  width: double.infinity,
                  placeholder: empty,
                ),
              )
            : Image.memory(
                pending.bytes,
                height: 160,
                width: double.infinity,
                fit: BoxFit.cover,
                semanticLabel: l.publishedCoverPreview,
              ),
      ),
      const SizedBox(height: SafraSpacing.sm),
      Wrap(
        spacing: SafraSpacing.sm,
        children: [
          OutlinedButton.icon(
            onPressed: enabled ? _pickCover : null,
            icon: const Icon(Icons.photo_library_outlined),
            label: Text(l.publishedCoverChoose),
          ),
          if (pending != null)
            TextButton(
              onPressed: !_busy && !_pickingCover
                  ? () => setState(() {
                      _cover = null;
                      _error = null;
                    })
                  : null,
              child: Text(l.publishedCoverDiscard),
            ),
        ],
      ),
      if (_saving && pending != null) ...[
        Text(l.publishedCoverUploading),
        LinearProgressIndicator(
          value: _uploadProgress,
          semanticsLabel: l.publishedCoverUploading,
        ),
      ],
    ]);
  }

  Future<void> _pickCover() async {
    if (_busy || _pickingCover || _offline || _reloadRequired) return;
    setState(() {
      _pickingCover = true;
      _error = null;
    });
    try {
      final picked = await AgencyCoverSelection.pick(compress: true);
      if (mounted && picked != null) setState(() => _cover = picked);
    } catch (_) {
      if (mounted) setState(() => _error = context.l10n.publishedCoverInvalid);
    } finally {
      if (mounted) setState(() => _pickingCover = false);
    }
  }

  Widget _notice(String message, IconData icon, Color surface, Color ink) =>
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: ink),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: SafraTypography.secondary.copyWith(color: ink),
              ),
            ),
          ],
        ),
      );

  Widget _section(String title, IconData icon, List<Widget> fields) =>
      AgencyCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: SafraColors.primary),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(title, style: SafraTypography.sectionHeading),
                ),
              ],
            ),
            const SizedBox(height: SafraSpacing.md),
            for (var index = 0; index < fields.length; index++) ...[
              if (index > 0) const SizedBox(height: SafraSpacing.md),
              fields[index],
            ],
          ],
        ),
      );

  Widget _subheading(String label) => Text(
    label,
    style: SafraTypography.body.copyWith(fontWeight: FontWeight.w600),
  );

  Widget _input(_TripField field) {
    final key = ValueKey(field.apiName);
    final label = field.label(context);
    final enabled = _enabled(field);
    return switch (field) {
      _TripField.departure || _TripField.returning => OutlinedButton(
        key: key,
        onPressed: enabled ? () => _pickInstant(field) : null,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          alignment: AlignmentDirectional.centerStart,
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_month_outlined,
              size: 20,
              color: enabled ? SafraColors.primary : SafraColors.muted,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: SafraTypography.caption),
                  const SizedBox(height: 2),
                  Text(
                    _display(field, _values[field]!),
                    style: SafraTypography.body.copyWith(
                      color: enabled ? SafraColors.ink : SafraColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            if (enabled)
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                size: 20,
                color: SafraColors.muted,
              ),
          ],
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
                if (value != null) _editField(field, value);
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
        onChanged: (value) => _editField(field, value),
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
    if (_busy || _pickingCover || _offline || !_form.currentState!.validate()) {
      return;
    }
    FocusScope.of(context).unfocus();
    final l10n = context.l10n;
    final changes = {
      for (final entry in _values.entries)
        if (entry.value.trim() != _original[entry.key]!.trim())
          entry.key: entry.value.trim(),
    };
    final pointChanges = [
      if (_departurePoint != _trip.departureCoordinates)
        (
          'departure',
          l10n.tripMapDeparture,
          _trip.departureCoordinates,
          _departurePoint,
        ),
      if (_destinationPoint != _trip.destinationCoordinates)
        (
          'destination',
          l10n.tripMapDestination,
          _trip.destinationCoordinates,
          _destinationPoint,
        ),
    ];
    final start = DateTime.parse(_values[_TripField.departure]!);
    final end = DateTime.parse(_values[_TripField.returning]!);
    final cover = _cover;
    final error = changes.isEmpty && pointChanges.isEmpty && cover == null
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
              if (changes.isNotEmpty || pointChanges.isNotEmpty)
                Text(l10n.publishedTripNotify),
              if (cover != null) Text(l10n.publishedCoverReview),
              for (final entry in changes.entries)
                Padding(
                  padding: const EdgeInsets.only(top: SafraSpacing.md),
                  child: Text(
                    '${entry.key.label(context)}\n'
                    '${l10n.publishedTripPrevious(_display(entry.key, _original[entry.key]!))}\n'
                    '${l10n.publishedTripUpdatedValue(_display(entry.key, entry.value))}',
                  ),
                ),
              for (final (_, label, previous, updated) in pointChanges)
                Padding(
                  padding: const EdgeInsets.only(top: SafraSpacing.md),
                  child: Text(
                    '$label\n'
                    '${l10n.publishedTripPrevious(previous == null ? l10n.tripMapNoPin : l10n.tripMapProvided)}\n'
                    '${l10n.publishedTripUpdatedValue(updated == null ? l10n.tripMapNoPin : (previous == null ? l10n.tripMapProvided : l10n.tripMapAdjusted))}',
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
      final repository = ref.read(agencyRepositoryProvider);
      final fields = <String, Object?>{
        for (final entry in changes.entries) entry.key.apiName: entry.value,
        for (final (name, _, _, updated) in pointChanges)
          ...tripCoordinateFields(name, updated),
      };
      if (cover == null) {
        await repository.updatePublishedTripDetails(
          _trip.id,
          widget.details.revision,
          fields,
        );
      } else {
        await repository.updatePublishedTripWithCover(
          _trip.id,
          widget.details.revision,
          fields,
          bytes: cover.bytes,
          filename: cover.filename,
          mimeType: cover.mimeType,
          replaceCoverId: widget.details.cover?.fileId,
          onSendProgress: (sent, total) {
            if (mounted && total > 0) {
              setState(() => _uploadProgress = sent / total);
            }
          },
        );
      }
      if (!mounted) return;
      ref.invalidate(agencyTripsProvider);
      ref.invalidate(agencyCoverProvider(_trip.id));
      ref.invalidate(tripDetailsProvider(_trip.id));
      ref.invalidate(exploreTripsProvider);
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
          'TRIP_COVER_ALREADY_EXISTS' => l10n.publishedTripConflict,
          'TRIP_STATE_CONFLICT' => l10n.publishedTripIneligible,
          'TRIP_CHECKIN_STARTED' => l10n.publishedTripOperationsLocked,
          'TRIP_DATE_INVALID' => l10n.publishedTripDateInvalid,
          'FILE_TYPE_NOT_ALLOWED' ||
          'FILE_TOO_LARGE' => l10n.publishedCoverInvalid,
          'FILE_UPLOAD_FAILED' ||
          'FILE_METADATA_PERSIST_FAILED' => l10n.publishedCoverUploadFailed,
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
          _uploadProgress = null;
        });
      }
    }
  }
}
