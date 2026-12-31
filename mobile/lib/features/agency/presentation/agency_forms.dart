import '../../../l10n/translation_lookup.dart';
import '../../../l10n/ui_translation.dart';
import '../../../l10n/localized_text.dart';
import '../../../l10n/l10n.dart';

import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/widgets/feedback/async_state_widgets.dart';

import '../../../core/theme/safra_spacing.dart';
import '../../../data/models/trip_coordinates.dart';
import '../../trip_details/location_picker.dart';
import '../../../data/repositories/geocoding_repository.dart';
import '../agency_catalogs.dart';
import '../agency_models.dart';
import '../agency_trip_price.dart';

// Domestic expeditions use the Algeria calendar regardless of the device zone.
const _algeriaOffset = Duration(hours: 1);

DateTime _calendarDate(DateTime instant) {
  final local = instant.toUtc().add(_algeriaOffset);
  return DateTime.utc(local.year, local.month, local.day);
}

int expeditionDurationDays(DateTime start, DateTime end) =>
    _calendarDate(end).difference(_calendarDate(start)).inDays + 1;

class AgencyTripFormData {
  const AgencyTripFormData({
    required this.title,
    required this.description,
    required this.categoryCode,
    required this.departureWilayaCode,
    required this.departureCity,
    required this.departureLocation,
    required this.destinationWilayaCode,
    required this.destinationCity,
    required this.destinationLocation,
    this.departureCoordinates,
    this.destinationCoordinates,
    this.clearDepartureCoordinates = false,
    this.clearDestinationCoordinates = false,
    required this.startsAt,
    required this.endsAt,
    required this.price,
    required this.capacity,
    required this.allowCompanions,
    required this.maxParticipants,
    required this.includedServices,
    required this.excludedServices,
    this.scheduleDescription,
    this.requirementsDescription,
  });

  final String title;
  final String description;
  final String categoryCode;
  final String departureWilayaCode;
  final String departureCity;
  final String departureLocation;
  final String destinationWilayaCode;
  final String destinationCity;
  final String destinationLocation;
  final TripCoordinates? departureCoordinates;
  final TripCoordinates? destinationCoordinates;
  final bool clearDepartureCoordinates;
  final bool clearDestinationCoordinates;
  final DateTime? startsAt;
  final DateTime? endsAt;
  int? get durationDays => startsAt == null || endsAt == null
      ? null
      : expeditionDurationDays(startsAt!, endsAt!);
  final String price;
  final int capacity;
  final bool allowCompanions;
  final int maxParticipants;
  final List<String> includedServices;
  final List<String> excludedServices;
  final String? scheduleDescription;
  final String? requirementsDescription;

  Map<String, dynamic> toJson() => {
    'title': title.trim(),
    'description': description.trim(),
    'category_code': categoryCode,
    'departure_wilaya_code': departureWilayaCode,
    'departure_city': departureCity.trim(),
    'departure_location': departureLocation.trim(),
    'destination_wilaya_code': destinationWilayaCode,
    'destination_city': destinationCity.trim(),
    'destination_location': destinationLocation.trim(),
    if (departureCoordinates != null || clearDepartureCoordinates)
      ...tripCoordinateFields('departure', departureCoordinates),
    if (destinationCoordinates != null || clearDestinationCoordinates)
      ...tripCoordinateFields('destination', destinationCoordinates),
    if (startsAt != null) 'starts_at': startsAt!.toUtc().toIso8601String(),
    if (endsAt != null) 'ends_at': endsAt!.toUtc().toIso8601String(),
    if (durationDays != null) 'duration_days': durationDays,
    'price_per_person_dzd': price.trim(),
    'capacity': capacity,
    'allow_companions': allowCompanions,
    'max_participants_per_reservation': maxParticipants,
    'included_services': includedServices,
    'excluded_services': excludedServices,
    'schedule_description': scheduleDescription?.trim().isEmpty == true
        ? null
        : scheduleDescription?.trim(),
    'requirements_description': requirementsDescription?.trim().isEmpty == true
        ? null
        : requirementsDescription?.trim(),
  };
}

class AgencyTripEditorForm extends StatefulWidget {
  const AgencyTripEditorForm({
    this.trip,
    this.agency,
    this.initialPrice,
    this.initialCapacity,
    required this.onSubmit,
    this.onSaved,
    this.onDirtyChanged,
    super.key,
  });

  final AgencyTrip? trip;
  final AgencyProfile? agency;
  final String? initialPrice;
  final int? initialCapacity;
  final Future<void> Function(AgencyTripFormData data) onSubmit;
  final VoidCallback? onSaved;
  final ValueChanged<bool>? onDirtyChanged;

  @override
  AgencyTripEditorFormState createState() => AgencyTripEditorFormState();
}

class AgencyTripEditorFormState extends State<AgencyTripEditorForm> {
  final _formKey = GlobalKey<FormState>();
  final _priceFieldKey = GlobalKey();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _departureCity;
  late final TextEditingController _departureLocation;
  late final TextEditingController _destinationCity;
  late final TextEditingController _destinationLocation;
  late final TextEditingController _price;
  String? _initialPriceText;
  TripPriceError? _priceError;
  late final TextEditingController _capacity;
  late final TextEditingController _schedule;
  late final TextEditingController _requirements;
  late final TextEditingController _included;
  late final TextEditingController _excluded;
  String? _departureWilaya;
  String? _destinationWilaya;
  TripCoordinates? _departurePoint;
  TripCoordinates? _destinationPoint;
  final _needsPin = <String>{};
  void _invalidatePin(String label) {
    if (label == 'Departure' && _departurePoint != null) {
      _departurePoint = null;
      _needsPin.add(label);
    } else if (label == 'Destination' && _destinationPoint != null) {
      _destinationPoint = null;
      _needsPin.add(label);
    }
  }

  String? _category;
  DateTime? _startsAt;
  DateTime? _endsAt;
  bool _allowCompanions = false;
  int _maxParticipants = 1;
  List<AgencyCatalogOption> _wilayas = const [];
  List<AgencyCatalogOption> _categories = const [];
  bool _loadingCatalogs = true;
  bool _submitting = false;
  bool _submitted = false;
  bool _dirty = false;

  void _setDirty(bool value) {
    if (_dirty == value) return;
    _dirty = value;
    widget.onDirtyChanged?.call(value);
  }

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    _title = TextEditingController(text: trip?.title);
    _description = TextEditingController(text: trip?.description);
    _departureCity = TextEditingController(text: trip?.departureCity);
    _departureLocation = TextEditingController(text: trip?.departureLocation);
    _destinationCity = TextEditingController(text: trip?.destinationCity);
    _destinationLocation = TextEditingController(
      text: trip?.destinationLocation,
    );
    _initialPriceText = trip?.price ?? widget.initialPrice;
    _price = TextEditingController(text: _initialPriceText);
    _capacity = TextEditingController(
      text: (trip?.capacity ?? widget.initialCapacity)?.toString(),
    );
    _schedule = TextEditingController(text: trip?.scheduleDescription);
    _requirements = TextEditingController(text: trip?.requirementsDescription);
    _included = TextEditingController(text: trip?.includedServices.join('\n'));
    _excluded = TextEditingController(text: trip?.excludedServices.join('\n'));
    _departureWilaya = trip?.departureWilayaCode;
    _destinationWilaya = trip?.destinationWilayaCode;
    _departurePoint = trip?.departureCoordinates;
    _destinationPoint = trip?.destinationCoordinates;
    _category = trip?.categoryCode;
    _startsAt = trip?.startsAt;
    _endsAt = trip?.endsAt;
    if (_startsAt != null && _endsAt != null) {
      final startDate = _calendarDate(_startsAt!);
      final endDate = _calendarDate(_endsAt!);
      if (endDate.isBefore(startDate)) {
        _endsAt = null;
      }
    }
    _allowCompanions = trip?.allowCompanions ?? false;
    _maxParticipants = trip?.maxParticipantsPerReservation ?? 1;
    _loadCatalogs();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final original = widget.trip?.price ?? widget.initialPrice;
    if (original != null && _price.text == _initialPriceText) {
      final localized = Localizations.localeOf(context).languageCode == 'fr'
          ? original.replaceFirst('.', ',')
          : original;
      if (_price.text != localized) _price.text = localized;
      _initialPriceText = localized;
    }
  }

  Future<void> _loadCatalogs() async {
    try {
      final result = await Future.wait([loadWilayas(), loadTripCategories()]);
      if (!mounted) return;
      setState(() {
        _wilayas = result[0];
        _categories = result[1];
        _loadingCatalogs = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingCatalogs = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _description,
      _departureCity,
      _departureLocation,
      _destinationCity,
      _destinationLocation,
      _price,
      _capacity,
      _schedule,
      _requirements,
      _included,
      _excluded,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  // Keep the form fields mounted when the save button is in view.
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LocalizedText(
            widget.trip == null ? 'Create a new trip' : 'Edit trip',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: SafraSpacing.sm),
          LocalizedText(
            'Complete the trip information before publishing. Drafts can be updated later.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: SafraSpacing.section),
          _field(_title, 'Trip title', requiredField: true),
          const SizedBox(height: SafraSpacing.lg),
          _field(_description, 'Description', requiredField: true, maxLines: 4),
          const SizedBox(height: SafraSpacing.lg),
          if (_loadingCatalogs)
            const LinearProgressIndicator()
          else ...[
            _dropdown(
              'Category',
              _category,
              _categories,
              (value) => setState(() => _category = value),
            ),
            const SizedBox(height: SafraSpacing.lg),
          ],
          _routeEndpoint(departure: true),
          const SizedBox(height: SafraSpacing.lg),
          _routeEndpoint(departure: false),
          const SizedBox(height: SafraSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _priceField(context)),
              const SizedBox(width: SafraSpacing.sm),
              Expanded(
                child: _field(
                  _capacity,
                  'Capacity',
                  requiredField: true,
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: SafraSpacing.lg),
          Row(
            children: [
              Expanded(child: _dateButton(isStart: true)),
              const SizedBox(width: SafraSpacing.sm),
              Expanded(child: _dateButton(isStart: false)),
            ],
          ),
          const SizedBox(height: SafraSpacing.lg),
          InputDecorator(
            isEmpty: false,
            decoration: InputDecoration(
              labelText: translateUi(context, 'Duration in days'),
              helperText: translateUi(
                context,
                'Calculated automatically, including both dates.',
              ),
              errorText: _dateError == null
                  ? null
                  : translateUi(context, _dateError!),
            ),
            child: LocalizedText(
              _startsAt == null || _endsAt == null
                  ? 'Select start and end dates'
                  : _dateError == null
                  ? '$_durationDays'
                  : '—',
            ),
          ),
          const SizedBox(height: SafraSpacing.lg),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const LocalizedText('Allow companions'),
            subtitle: const LocalizedText(
              'Let a traveler register additional participants.',
            ),
            value: _allowCompanions,
            onChanged: _submitting
                ? null
                : (value) {
                    setState(() {
                      _allowCompanions = value;
                      if (!value) _maxParticipants = 1;
                    });
                    _setDirty(true);
                  },
          ),
          if (_allowCompanions) ...[
            const SizedBox(height: SafraSpacing.sm),
            DropdownButtonFormField<int>(
              initialValue: _maxParticipants,
              decoration: InputDecoration(
                labelText: translateUi(
                  context,
                  'Maximum participants per reservation',
                ),
              ),
              items: List.generate(10, (index) => index + 1)
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: LocalizedText('$value participants'),
                    ),
                  )
                  .toList(),
              onChanged: _submitting
                  ? null
                  : (value) {
                      setState(() => _maxParticipants = value ?? 1);
                      _setDirty(true);
                    },
            ),
          ],
          const SizedBox(height: SafraSpacing.lg),
          _field(_schedule, 'Schedule details', maxLines: 3),
          const SizedBox(height: SafraSpacing.lg),
          _field(_requirements, 'Requirements', maxLines: 3),
          if (widget.trip != null) ...[
            const SizedBox(height: SafraSpacing.lg),
            _field(
              _included,
              'Included services',
              maxLines: 3,
              helperText: context.l10n.expeditionOneServicePerLine,
            ),
            const SizedBox(height: SafraSpacing.lg),
            _field(
              _excluded,
              'Not included',
              maxLines: 3,
              helperText: context.l10n.expeditionOneServicePerLine,
            ),
          ],
          const SizedBox(height: SafraSpacing.section),
          FilledButton(
            onPressed: _submitting
                ? null
                : () async {
                    if (await save() && mounted) widget.onSaved?.call();
                  },
            child: _submitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : LocalizedText(
                    widget.trip == null ? 'Create draft' : 'Save changes',
                  ),
          ),
        ],
      ),
    ),
  );

  Widget _priceField(BuildContext context) => TextFormField(
    key: _priceFieldKey,
    controller: _price,
    enabled: !_submitting,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: context.l10n.uiPriceDzd,
      errorMaxLines: 4,
      errorText: switch (_priceError) {
        TripPriceError.required => context.l10n.tripPriceRequired,
        TripPriceError.format => context.l10n.tripPriceFormat,
        TripPriceError.negative => context.l10n.tripPriceNegative,
        TripPriceError.tooLarge => context.l10n.tripPriceTooLarge,
        null => null,
      },
    ),
    onChanged: (_) {
      _setDirty(true);
      if (_priceError != null) setState(() => _priceError = null);
    },
  );

  Widget _routeEndpoint({required bool departure}) {
    final label = departure ? 'Departure' : 'Destination';
    final selected = departure ? _departureWilaya : _destinationWilaya;
    final city = departure ? _departureCity : _destinationCity;
    final location = departure ? _departureLocation : _destinationLocation;
    void editAddress() => setState(() => _invalidatePin(label));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LocalizedText(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: SafraSpacing.sm),
        _dropdown(
          '$label Wilaya',
          selected,
          _wilayas,
          (value) => setState(() {
            if (value != selected) _invalidatePin(label);
            if (departure) {
              _departureWilaya = value;
            } else {
              _destinationWilaya = value;
            }
          }),
        ),
        const SizedBox(height: SafraSpacing.sm),
        _field(city, '$label city', requiredField: true, onEdit: editAddress),
        const SizedBox(height: SafraSpacing.sm),
        _field(
          location,
          '$label location',
          requiredField: true,
          onEdit: editAddress,
        ),
        TripLocationPinField(
          key: ValueKey(departure ? 'departure-pin' : 'destination-pin'),
          title: departure
              ? context.l10n.mapDepartTitle
              : context.l10n.mapDestTitle,
          hint: LocationHint(
            code: selected,
            city: city.text,
            address: location.text,
          ),
          wilayas: _wilayas,
          agency: departure ? widget.agency : null,
          point: departure ? _departurePoint : _destinationPoint,
          needsReview: _needsPin.contains(label),
          onChanged: _submitting
              ? null
              : (MapPlace? place) {
                  setState(() {
                    _needsPin.remove(label);
                    if (departure) {
                      _departurePoint = place?.point;
                      if (place != null) _departureWilaya = place.wilayaCode;
                    } else {
                      _destinationPoint = place?.point;
                      if (place != null) _destinationWilaya = place.wilayaCode;
                    }
                    if (place != null) {
                      city.text = place.city;
                      location.text = place.label;
                    }
                  });
                  _setDirty(true);
                },
        ),
      ],
    );
  }

  Widget _dropdown(
    String label,
    String? value,
    List<AgencyCatalogOption> options,
    ValueChanged<String?> onChanged,
  ) => DropdownButtonFormField<String>(
    isExpanded: true,
    initialValue: options.any((option) => option.code == value) ? value : null,
    decoration: InputDecoration(labelText: translateUi(context, label)),
    validator: (selected) =>
        selected == null ? translateVisibleUi(context, 'Select $label') : null,
    items: options
        .map(
          (option) => DropdownMenuItem(
            value: option.code,
            child: LocalizedText(
              '${option.code} · ${option.localizedLabel(context)}',
            ),
          ),
        )
        .toList(),
    onChanged: _submitting
        ? null
        : (value) {
            onChanged(value);
            _setDirty(true);
          },
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool requiredField = false,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? helperText,
    VoidCallback? onEdit,
  }) => TextFormField(
    controller: controller,
    enabled: !_submitting,
    onChanged: (_) {
      onEdit?.call();
      _setDirty(true);
    },
    maxLines: maxLines,
    keyboardType: keyboardType,
    decoration: InputDecoration(
      labelText: translateUi(context, label),
      helperText: helperText,
    ),
    validator: requiredField
        ? (value) => value == null || value.trim().isEmpty
              ? translateVisibleUi(context, 'Enter $label')
              : null
        : null,
  );

  int? get _durationDays {
    final start = _startsAt;
    final end = _endsAt;
    if (start == null || end == null || end.isBefore(start)) return null;
    return expeditionDurationDays(start, end);
  }

  String? get _dateError {
    if (widget.trip != null &&
        widget.trip!.startsAt == null &&
        _startsAt == null &&
        _endsAt == null) {
      return null;
    }
    if (_startsAt == null || _endsAt == null) {
      return _submitted ? 'Both start and end dates are required.' : null;
    }
    if (_endsAt!.isBefore(_startsAt!)) {
      return 'End date must not be before the start date.';
    }
    if (_durationDays! > 365) return 'Expeditions cannot exceed 365 days.';
    return null;
  }

  Widget _dateButton({required bool isStart}) {
    final instant = isStart ? _startsAt : _endsAt;
    final date = instant == null ? null : _calendarDate(instant);
    final label = isStart ? 'Starts' : 'Ends';
    return OutlinedButton.icon(
      onPressed: _submitting
          ? null
          : () async {
              final today = _calendarDate(DateTime.now());
              // Keep dates on existing drafts selectable even after their start.
              final original = isStart
                  ? widget.trip?.startsAt
                  : widget.trip?.endsAt;
              final originalDate = original == null
                  ? today
                  : _calendarDate(original);
              var first = originalDate.isBefore(today) ? originalDate : today;
              if (!isStart && _startsAt != null) {
                final start = _calendarDate(_startsAt!);
                if (start.isAfter(first) || widget.trip != null) first = start;
              }
              var initial = date ?? first;
              if (initial.isBefore(first)) initial = first;
              final limit = today.add(const Duration(days: 730));
              final picked = await showDatePicker(
                context: context,
                firstDate: first,
                lastDate: initial.isAfter(limit) ? initial : limit,
                initialDate: initial,
              );
              if (!mounted || picked == null) return;
              final day = DateTime.utc(picked.year, picked.month, picked.day);
              if (day == date) return;
              final midnight = day.subtract(_algeriaOffset);
              setState(() {
                if (isStart) {
                  _startsAt = midnight;
                } else {
                  // A same-day end can coincide with a pre-existing timed departure.
                  final start = _startsAt;
                  _endsAt = start != null && _calendarDate(start) == day
                      ? start
                      : midnight;
                }
              });
              _setDirty(true);
            },
      icon: const Icon(Icons.calendar_today_outlined),
      label: LocalizedText(
        date == null
            ? label
            : '$label: ${Localizations.localeOf(context).languageCode == 'en' ? '${date.day}/${date.month}/${date.year}' : MaterialLocalizations.of(context).formatShortDate(date)}',
      ),
    );
  }

  Future<bool> save() async {
    if (_submitting) return false;
    final (amount: price, :error) = parseTripPrice(
      _price.text,
      Localizations.localeOf(context).languageCode,
    );
    setState(() {
      _submitted = true;
      _priceError = error;
    });
    final valid = _formKey.currentState!.validate();
    if (price == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final field = _priceFieldKey.currentContext;
        if (field != null) {
          Scrollable.ensureVisible(
            field,
            duration: const Duration(milliseconds: 250),
          );
        }
      });
      return false;
    }
    final startsAt = _startsAt;
    final endsAt = _endsAt;
    if (!valid || _dateError != null) {
      return false;
    }
    final category = _category;
    final departureWilaya = _departureWilaya;
    final destinationWilaya = _destinationWilaya;
    if (category == null ||
        departureWilaya == null ||
        destinationWilaya == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SafraFeedback.warning('Select a category and both Wilayas.'),
      );
      return false;
    }
    final capacity = int.tryParse(_capacity.text);
    if (capacity == null || capacity < 1) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SafraFeedback.warning(context.l10n.uiEnterValidCapacity));
      return false;
    }
    setState(() => _submitting = true);
    try {
      await widget.onSubmit(
        AgencyTripFormData(
          title: _title.text,
          description: _description.text,
          categoryCode: category,
          departureWilayaCode: departureWilaya,
          departureCity: _departureCity.text,
          departureLocation: _departureLocation.text,
          destinationWilayaCode: destinationWilaya,
          destinationCity: _destinationCity.text,
          destinationLocation: _destinationLocation.text,
          departureCoordinates:
              _departurePoint == widget.trip?.departureCoordinates
              ? null
              : _departurePoint,
          destinationCoordinates:
              _destinationPoint == widget.trip?.destinationCoordinates
              ? null
              : _destinationPoint,
          clearDepartureCoordinates:
              widget.trip?.departureCoordinates != null &&
              _departurePoint == null,
          clearDestinationCoordinates:
              widget.trip?.destinationCoordinates != null &&
              _destinationPoint == null,
          startsAt: startsAt,
          endsAt: endsAt,
          price: price,
          capacity: capacity,
          allowCompanions: _allowCompanions,
          maxParticipants: _maxParticipants,
          includedServices: _services(
            _included.text,
            widget.trip?.includedServices,
          ),
          excludedServices: _services(
            _excluded.text,
            widget.trip?.excludedServices,
          ),
          scheduleDescription: _schedule.text,
          requirementsDescription: _requirements.text,
        ),
      );
      if (!mounted) return false;
      _setDirty(false);
      return true;
    } on ApiException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SafraFeedback.error(error.message));
      }
      return false;
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  List<String> _services(String input, List<String>? original) {
    if (original != null && input == original.join('\n')) return original;
    return [
      for (final line in input.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
  }
}
