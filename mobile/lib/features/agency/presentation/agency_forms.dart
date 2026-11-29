import 'package:flutter/material.dart';

import '../../../core/theme/safra_spacing.dart';
import '../agency_catalogs.dart';
import '../agency_models.dart';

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
    required this.startsAt,
    required this.endsAt,
    required this.durationDays,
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
  final DateTime startsAt;
  final DateTime endsAt;
  final int durationDays;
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
    'starts_at': startsAt.toUtc().toIso8601String(),
    'ends_at': endsAt.toUtc().toIso8601String(),
    'duration_days': durationDays,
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
  const AgencyTripEditorForm({this.trip, required this.onSubmit, super.key});

  final AgencyTrip? trip;
  final Future<void> Function(AgencyTripFormData data) onSubmit;

  @override
  State<AgencyTripEditorForm> createState() => _AgencyTripEditorFormState();
}

class _AgencyTripEditorFormState extends State<AgencyTripEditorForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _departureCity;
  late final TextEditingController _departureLocation;
  late final TextEditingController _destinationCity;
  late final TextEditingController _destinationLocation;
  late final TextEditingController _price;
  late final TextEditingController _capacity;
  late final TextEditingController _duration;
  late final TextEditingController _schedule;
  late final TextEditingController _requirements;
  String? _departureWilaya;
  String? _destinationWilaya;
  String? _category;
  DateTime? _startsAt;
  DateTime? _endsAt;
  bool _allowCompanions = false;
  int _maxParticipants = 1;
  List<AgencyCatalogOption> _wilayas = const [];
  List<AgencyCatalogOption> _categories = const [];
  bool _loadingCatalogs = true;
  bool _submitting = false;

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
    _price = TextEditingController(text: trip?.price);
    _capacity = TextEditingController(text: trip?.capacity.toString());
    _duration = TextEditingController(text: trip?.durationDays.toString());
    _schedule = TextEditingController(text: trip?.scheduleDescription);
    _requirements = TextEditingController(text: trip?.requirementsDescription);
    _departureWilaya = trip?.departureWilayaCode;
    _destinationWilaya = trip?.destinationWilayaCode;
    _category = trip?.categoryCode;
    _startsAt = trip?.startsAt;
    _endsAt = trip?.endsAt;
    _allowCompanions = trip?.allowCompanions ?? false;
    _maxParticipants = trip?.maxParticipantsPerReservation ?? 1;
    _loadCatalogs();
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
      _duration,
      _schedule,
      _requirements,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            widget.trip == null ? 'Create a new trip' : 'Edit trip',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: SafraSpacing.sm),
          Text(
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
          _locationSection(
            'Departure',
            _departureWilaya,
            _departureCity,
            _departureLocation,
            (value) => setState(() => _departureWilaya = value),
          ),
          const SizedBox(height: SafraSpacing.lg),
          _locationSection(
            'Destination',
            _destinationWilaya,
            _destinationCity,
            _destinationLocation,
            (value) => setState(() => _destinationWilaya = value),
          ),
          const SizedBox(height: SafraSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _field(
                  _price,
                  'Price (DZD)',
                  requiredField: true,
                  keyboardType: TextInputType.number,
                ),
              ),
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
              Expanded(
                child: _dateButton(
                  'Starts',
                  _startsAt,
                  (value) => setState(() => _startsAt = value),
                ),
              ),
              const SizedBox(width: SafraSpacing.sm),
              Expanded(
                child: _dateButton(
                  'Ends',
                  _endsAt,
                  (value) => setState(() => _endsAt = value),
                ),
              ),
            ],
          ),
          const SizedBox(height: SafraSpacing.lg),
          _field(
            _duration,
            'Duration in days',
            requiredField: true,
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: SafraSpacing.lg),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow companions'),
            subtitle: const Text(
              'Let a traveler register additional participants.',
            ),
            value: _allowCompanions,
            onChanged: (value) => setState(() {
              _allowCompanions = value;
              if (!value) _maxParticipants = 1;
            }),
          ),
          if (_allowCompanions) ...[
            const SizedBox(height: SafraSpacing.sm),
            DropdownButtonFormField<int>(
              initialValue: _maxParticipants,
              decoration: const InputDecoration(
                labelText: 'Maximum participants per reservation',
              ),
              items: List.generate(10, (index) => index + 1)
                  .map(
                    (value) => DropdownMenuItem(
                      value: value,
                      child: Text('$value participants'),
                    ),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _maxParticipants = value ?? 1),
            ),
          ],
          const SizedBox(height: SafraSpacing.lg),
          _field(_schedule, 'Schedule details', maxLines: 3),
          const SizedBox(height: SafraSpacing.lg),
          _field(_requirements, 'Requirements', maxLines: 3),
          const SizedBox(height: SafraSpacing.section),
          FilledButton(
            onPressed: _submitting ? null : _submit,
            child: _submitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(widget.trip == null ? 'Create draft' : 'Save changes'),
          ),
        ],
      ),
    );
  }

  Widget _locationSection(
    String label,
    String? selected,
    TextEditingController city,
    TextEditingController location,
    ValueChanged<String?> onChanged,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      const SizedBox(height: SafraSpacing.sm),
      _dropdown('$label Wilaya', selected, _wilayas, onChanged),
      const SizedBox(height: SafraSpacing.sm),
      _field(city, '$label city', requiredField: true),
      const SizedBox(height: SafraSpacing.sm),
      _field(location, '$label location', requiredField: true),
    ],
  );

  Widget _dropdown(
    String label,
    String? value,
    List<AgencyCatalogOption> options,
    ValueChanged<String?> onChanged,
  ) => DropdownButtonFormField<String>(
    initialValue: options.any((option) => option.code == value) ? value : null,
    decoration: InputDecoration(labelText: label),
    validator: (selected) => selected == null ? 'Select $label' : null,
    items: options
        .map(
          (option) => DropdownMenuItem(
            value: option.code,
            child: Text('${option.code} · ${option.label}'),
          ),
        )
        .toList(),
    onChanged: onChanged,
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool requiredField = false,
    int maxLines = 1,
    TextInputType? keyboardType,
  }) => TextFormField(
    controller: controller,
    maxLines: maxLines,
    keyboardType: keyboardType,
    decoration: InputDecoration(labelText: label),
    validator: requiredField
        ? (value) =>
              value == null || value.trim().isEmpty ? 'Enter $label' : null
        : null,
  );

  Widget _dateButton(
    String label,
    DateTime? value,
    ValueChanged<DateTime> onChanged,
  ) => OutlinedButton.icon(
    onPressed: () async {
      final picked = await showDatePicker(
        context: context,
        firstDate: DateTime.now(),
        lastDate: DateTime.now().add(const Duration(days: 730)),
        initialDate: value ?? DateTime.now(),
      );
      if (picked != null) onChanged(picked);
    },
    icon: const Icon(Icons.calendar_today_outlined),
    label: Text(
      value == null ? label : '${value.day}/${value.month}/${value.year}',
    ),
  );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final startsAt = _startsAt;
    final endsAt = _endsAt;
    if (startsAt == null || endsAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select start and end dates.')),
      );
      return;
    }
    if (endsAt.isBefore(startsAt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('End date must not be before the start date.'),
        ),
      );
      return;
    }
    final category = _category;
    final departureWilaya = _departureWilaya;
    final destinationWilaya = _destinationWilaya;
    if (category == null ||
        departureWilaya == null ||
        destinationWilaya == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a category and both Wilayas.')),
      );
      return;
    }
    final duration = int.tryParse(_duration.text);
    final capacity = int.tryParse(_capacity.text);
    final price = double.tryParse(_price.text.replaceAll(',', ''));
    if (duration == null ||
        duration < 1 ||
        capacity == null ||
        capacity < 1 ||
        price == null ||
        price < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter valid duration, capacity, and price values.'),
        ),
      );
      return;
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
          startsAt: startsAt,
          endsAt: endsAt,
          durationDays: duration,
          price: price.toStringAsFixed(2),
          capacity: capacity,
          allowCompanions: _allowCompanions,
          maxParticipants: _maxParticipants,
          includedServices: const [],
          excludedServices: const [],
          scheduleDescription: _schedule.text,
          requirementsDescription: _requirements.text,
        ),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }
}
