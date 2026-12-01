import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../providers/api_providers.dart';

class FilterPage extends ConsumerStatefulWidget {
  const FilterPage({super.key});

  @override
  ConsumerState<FilterPage> createState() => _FilterPageState();
}

class _FilterPageState extends ConsumerState<FilterPage> {
  List<Map<String, dynamic>> _wilayas = const [];
  List<String> _categories = const [];
  String? _departure;
  String? _destination;
  String? _category;
  int? _duration;
  String _sort = 'starts_soon';
  double _floor = 0;
  double _ceiling = 0;
  RangeValues? _prices;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        rootBundle.loadString('assets/data/wilayas.json'),
        rootBundle.loadString('assets/data/trip_categories.json'),
      ]);
      final wilayas =
          (jsonDecode(results[0]) as Map<String, dynamic>)['wilayas']
              as List<dynamic>;
      final categories =
          (jsonDecode(results[1]) as Map<String, dynamic>)['categories']
              as List<dynamic>;
      final page = await ref
          .read(tripsRepositoryProvider)
          .listPublicTrips(limit: 1);
      if (!mounted) return;
      final floor = double.tryParse(page.minPriceDzd ?? '') ?? 0;
      final ceiling = double.tryParse(page.maxPriceDzd ?? '') ?? floor;
      setState(() {
        _wilayas = wilayas.cast<Map<String, dynamic>>();
        _categories = categories
            .map((entry) => (entry as Map<String, dynamic>)['code'] as String)
            .toList();
        _floor = floor;
        _ceiling = ceiling;
        _prices = RangeValues(floor, ceiling);
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error =
              'Unable to load trip filters. Check your connection and retry.';
        });
      }
    }
  }

  String _wilayaLabel(String? code) {
    if (code == null) return 'Any wilaya';
    for (final item in _wilayas) {
      if (item['code'] == code) return '${item['code']} · ${item['name']}';
    }
    return code;
  }

  Future<void> _pickWilaya({required bool departure}) async {
    final choice = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(sheetContext).height * .72,
          child: Column(
            children: [
              ListTile(
                title: Text(
                  departure ? 'Departure wilaya' : 'Destination wilaya',
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    ListTile(
                      title: const Text('Any wilaya'),
                      onTap: () => Navigator.pop(sheetContext, ''),
                    ),
                    for (final item in _wilayas)
                      ListTile(
                        title: Text('${item['code']} · ${item['name']}'),
                        onTap: () =>
                            Navigator.pop(sheetContext, item['code'] as String),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() {
      if (departure) {
        _departure = choice.isEmpty ? null : choice;
      } else {
        _destination = choice.isEmpty ? null : choice;
      }
    });
  }

  void _apply() {
    final prices = _prices;
    context.go(
      Uri(
        path: '/traveler',
        queryParameters: {
          if (_departure != null) 'departure': _departure,
          if (_destination != null) 'destination': _destination,
          if (_category != null) 'category': _category,
          if (_duration != null) 'duration': '$_duration',
          if (_floor < _ceiling && prices != null && prices.start > _floor)
            'min_price_dzd': prices.start.toStringAsFixed(2),
          if (_floor < _ceiling && prices != null && prices.end < _ceiling)
            'max_price_dzd': prices.end.toStringAsFixed(2),
          'sort_by': _sort,
        },
      ).toString(),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          SafraSpacing.screen,
          12,
          SafraSpacing.screen,
          24,
        ),
        children: [
          const SafraPageHeader(title: 'Filter Trips', showBack: true),
          const SizedBox(height: 20),
          if (_loading)
            SizedBox(
              height: (MediaQuery.sizeOf(context).height * .55).clamp(
                240.0,
                560.0,
              ),
              child: const Center(child: CircularProgressIndicator()),
            )
          else if (_error != null) ...[
            Text(_error!, style: SafraTypography.secondary),
            OutlinedButton(onPressed: _load, child: const Text('Retry')),
          ] else ...[
            Text('Where to begin', style: SafraTypography.sectionHeading),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Departure wilaya'),
              subtitle: Text(_wilayaLabel(_departure)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _pickWilaya(departure: true),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Destination wilaya'),
              subtitle: Text(_wilayaLabel(_destination)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _pickWilaya(departure: false),
            ),
            const SizedBox(height: 16),
            Text('Category', style: SafraTypography.sectionHeading),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _category == null,
                  onSelected: (_) => setState(() => _category = null),
                ),
                for (final category in _categories)
                  ChoiceChip(
                    label: Text(
                      category[0].toUpperCase() + category.substring(1),
                    ),
                    selected: _category == category,
                    onSelected: (_) => setState(() => _category = category),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Duration', style: SafraTypography.sectionHeading),
            Wrap(
              spacing: 8,
              children: [
                for (final duration in <int?>[null, 1, 2, 3, 4, 5, 7])
                  ChoiceChip(
                    label: Text(duration == null ? 'Any' : '$duration days'),
                    selected: _duration == duration,
                    onSelected: (_) => setState(() => _duration = duration),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Price per person', style: SafraTypography.sectionHeading),
            if (_ceiling > _floor) ...[
              RangeSlider(
                values: _prices!,
                min: _floor,
                max: _ceiling,
                labels: RangeLabels(
                  '${_prices!.start.toStringAsFixed(0)} DZD',
                  '${_prices!.end.toStringAsFixed(0)} DZD',
                ),
                onChanged: (range) => setState(() => _prices = range),
              ),
              Text(
                '${_prices!.start.toStringAsFixed(0)} – ${_prices!.end.toStringAsFixed(0)} DZD',
                style: SafraTypography.secondary,
              ),
            ] else
              Text(
                'No price range available yet',
                style: SafraTypography.secondary,
              ),
            const SizedBox(height: 20),
            Text('Sort Trips', style: SafraTypography.sectionHeading),
            DropdownButtonFormField<String>(
              key: ValueKey(_sort),
              initialValue: _sort,
              items: const [
                DropdownMenuItem(
                  value: 'starts_soon',
                  child: Text('Soonest departure'),
                ),
                DropdownMenuItem(
                  value: 'price_low_to_high',
                  child: Text('Price: low to high'),
                ),
                DropdownMenuItem(
                  value: 'price_high_to_low',
                  child: Text('Price: high to low'),
                ),
                DropdownMenuItem(
                  value: 'most_available',
                  child: Text('Most available'),
                ),
              ],
              onChanged: (sort) {
                if (sort != null) setState(() => _sort = sort);
              },
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _apply,
              child: const Text('Apply filters'),
            ),
            TextButton(
              onPressed: () => setState(() {
                _departure = null;
                _destination = null;
                _category = null;
                _duration = null;
                _sort = 'starts_soon';
                _prices = RangeValues(_floor, _ceiling);
              }),
              child: const Text('Reset all filters'),
            ),
          ],
        ],
      ),
    ),
  );
}
