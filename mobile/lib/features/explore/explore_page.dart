import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/l10n.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../data/repositories/trips_repository.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/network/connectivity_service.dart';
import '../../providers/offline_cache_providers.dart';
import '../agency/agency_catalog_cubit.dart';
import '../agency/agency_catalogs.dart';
import 'trip_explore_cubit.dart';
import 'remote_trip_card.dart';

class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({super.key, this.initialFilters = const {}});

  final Map<String, String> initialFilters;

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  late final TripExploreCubit _tripCubit;
  String? _departureCode;
  String? _destinationCode;
  String? _categoryCode;
  int? _durationDays;
  String? _minPrice;
  String? _maxPrice;
  String _sortBy = 'starts_soon';
  bool _manualRefresh = false;

  String _safeSort(String? sort) =>
      const {
        'starts_soon',
        'price_low_to_high',
        'price_high_to_low',
        'most_available',
      }.contains(sort)
      ? sort!
      : 'starts_soon';

  @override
  void initState() {
    super.initState();
    _tripCubit = TripExploreCubit(context.read<TripsRepository>());
    _departureCode = widget.initialFilters['departure'];
    _destinationCode = widget.initialFilters['destination'];
    _categoryCode = widget.initialFilters['category'];
    _durationDays = int.tryParse(widget.initialFilters['duration'] ?? '');
    _minPrice = widget.initialFilters['min_price_dzd'];
    _maxPrice = widget.initialFilters['max_price_dzd'];
    _searchController.text = widget.initialFilters['query'] ?? '';
    _sortBy = _safeSort(widget.initialFilters['sort_by']);
    _loadTrips(reset: true);
  }

  @override
  void didUpdateWidget(covariant ExplorePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialFilters.toString() !=
        widget.initialFilters.toString()) {
      _departureCode = widget.initialFilters['departure'];
      _destinationCode = widget.initialFilters['destination'];
      _categoryCode = widget.initialFilters['category'];
      _durationDays = int.tryParse(widget.initialFilters['duration'] ?? '');
      _minPrice = widget.initialFilters['min_price_dzd'];
      _maxPrice = widget.initialFilters['max_price_dzd'];
      _sortBy = _safeSort(widget.initialFilters['sort_by']);
      _searchController.text = widget.initialFilters['query'] ?? '';
      _loadTrips(reset: true);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _tripCubit.close();
    super.dispose();
  }

  Future<void> _loadTrips({required bool reset, bool keepVisible = false}) {
    _tripCubit.updateFilters(
      TripExploreFilters(
        query: _searchController.text.trim(),
        departureCode: _departureCode,
        destinationCode: _destinationCode,
        categoryCode: _categoryCode,
        durationDays: _durationDays,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        sortBy: _sortBy,
      ),
    );
    return _tripCubit.load(reset: reset, keepVisible: keepVisible);
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _tripCubit.cancelPendingLoad();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _loadTrips(reset: true),
    );
  }

  Future<void> _chooseWilaya({required bool departure}) async {
    final wilayas = context.read<AgencyCatalogCubit>().state.wilayas;
    if (wilayas.length != 58) {
      _tripCubit.showCatalogError(
        'The local Wilaya catalog is unavailable or incomplete.',
      );
      return;
    }
    final selected = await showModalBottomSheet<AgencyCatalogOption>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: _WilayaPicker(wilayas: wilayas),
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (departure) {
        _departureCode = selected.code;
      } else {
        _destinationCode = selected.code;
      }
    });
    _loadTrips(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(connectionStatusProvider);
    ref.listen<int>(cacheCollectionRevisionProvider('public_trips'), (_, _) {
      if (!_manualRefresh && !_tripCubit.state.isLoading && mounted) {
        _loadTrips(reset: true, keepVisible: true);
      }
    });
    return BlocProvider.value(
      value: _tripCubit,
      child: BlocBuilder<TripExploreCubit, TripExploreState>(
        builder: (context, exploreState) => Scaffold(
          appBar: const SafraPageAppBar(
            title: 'Explore Algeria',
            showBack: false,
          ),
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: _tripList(exploreState),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tripList(TripExploreState exploreState) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 300 &&
            exploreState.hasMore &&
            !exploreState.loadingMore &&
            !exploreState.isLoading) {
          _loadTrips(reset: false);
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: () async {
          _manualRefresh = true;
          try {
            await ref.read(offlineCacheProvider).invalidateCollections([
              'public_trips',
            ], discardSaved: false);
            if (mounted) await _loadTrips(reset: true, keepVisible: true);
          } finally {
            _manualRefresh = false;
          }
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            SafraSpacing.screen,
            12,
            SafraSpacing.screen,
            24,
          ),
          children: [
            const LocalizedText(
              'Trips published by travel agencies',
              style: SafraTypography.secondary,
            ),
            ListenableBuilder(
              listenable: ref
                  .read(connectivityServiceProvider)
                  .refreshListenable,
              builder: (context, _) =>
                  !ref.read(connectivityServiceProvider).showingSavedData
                  ? const SizedBox.shrink()
                  : const Text(
                      'Offline results include only previously loaded pages and searches.',
                      style: SafraTypography.caption,
                    ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                _LocationButton(
                  label: _wilayaLabel(_departureCode, 'Departure Wilaya'),
                  onTap: () => _chooseWilaya(departure: true),
                ),
                _LocationButton(
                  label: _wilayaLabel(_destinationCode, 'Any destination'),
                  onTap: () => _chooseWilaya(departure: false),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) => _loadTrips(reset: true),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: translateUi(
                        context,
                        'Search trips, places, or agencies',
                      ),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        tooltip: translateUi(context, 'Clear search'),
                        onPressed: () {
                          _searchController.clear();
                          _loadTrips(reset: true);
                        },
                        icon: const Icon(Icons.close),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  tooltip: translateUi(context, 'Filter trips'),
                  onPressed: () => context.push('/traveler/filters'),
                  icon: const Icon(Icons.tune),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ListenableBuilder(
                    listenable: ref
                        .read(connectivityServiceProvider)
                        .refreshListenable,
                    builder: (context, _) => LocalizedText(
                      !ref.read(connectivityServiceProvider).showingSavedData
                          ? (exploreState.total == 1
                                ? '1 trip'
                                : '${exploreState.total} trips')
                          : context.l10n.integrationSavedTripCount(
                              exploreState.items.length,
                            ),
                      style: SafraTypography.sectionHeading,
                    ),
                  ),
                ),
                SizedBox(
                  width: 132,
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: _sortBy,
                    onChanged: (value) {
                      if (value == null || value == _sortBy) return;
                      _debounce?.cancel();
                      setState(() => _sortBy = value);
                      _loadTrips(reset: true);
                    },
                    items: const [
                      DropdownMenuItem(
                        value: 'starts_soon',
                        child: LocalizedText('Soonest'),
                      ),
                      DropdownMenuItem(
                        value: 'price_low_to_high',
                        child: LocalizedText('Price ↑'),
                      ),
                      DropdownMenuItem(
                        value: 'price_high_to_low',
                        child: LocalizedText('Price ↓'),
                      ),
                      DropdownMenuItem(
                        value: 'most_available',
                        child: LocalizedText('Available'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_minPrice != null && _maxPrice != null)
              LocalizedText(
                'Published trip prices: $_minPrice to $_maxPrice DZD',
                style: SafraTypography.caption,
              ),
            const SizedBox(height: 12),
            if (exploreState.isLoading && exploreState.items.isEmpty)
              SizedBox(
                height: (MediaQuery.sizeOf(context).height * .48).clamp(
                  220.0,
                  520.0,
                ),
                child: const Center(child: CircularProgressIndicator()),
              )
            else if (exploreState.errorMessage == 'offline_cache_miss')
              SafraOfflineEmptyCard(onRetry: () => _loadTrips(reset: true))
            else if (exploreState.errorMessage != null)
              Column(
                children: [
                  LocalizedText(
                    exploreState.errorMessage!,
                    style: SafraTypography.secondary,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => _loadTrips(reset: true),
                    child: const LocalizedText('Retry'),
                  ),
                ],
              )
            else if (exploreState.items.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: LocalizedText(
                    'No trips match your search.',
                    style: SafraTypography.secondary,
                  ),
                ),
              )
            else ...[
              ...exploreState.items.map(
                (result) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: RemoteTripCard(
                    result: result,
                    offline: ref
                        .read(connectivityServiceProvider)
                        .showingSavedData,
                  ),
                ),
              ),
              if (exploreState.loadingMore)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  String _wilayaLabel(String? code, String fallback) {
    if (code == null) return fallback;
    for (final item in context.read<AgencyCatalogCubit>().state.wilayas) {
      if (item.code == code) {
        return '${item.code}  -  ${item.localizedLabel(context)}';
      }
    }
    return fallback;
  }
}

class _LocationButton extends StatelessWidget {
  const _LocationButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onTap,
    icon: const Icon(Icons.location_on_outlined, size: 18),
    label: LocalizedText(label),
    style: TextButton.styleFrom(
      foregroundColor: SafraColors.primary,
      padding: EdgeInsets.zero,
    ),
  );
}

class _WilayaPicker extends StatefulWidget {
  const _WilayaPicker({required this.wilayas});
  final List<AgencyCatalogOption> wilayas;

  @override
  State<_WilayaPicker> createState() => _WilayaPickerState();
}

class _WilayaPickerState extends State<_WilayaPicker> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final matches = widget.wilayas
        .where(
          (item) => '${item.code} ${item.label} ${item.labelFr} ${item.labelAr}'
              .toLowerCase()
              .contains(query.toLowerCase()),
        )
        .toList(growable: false);
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                onChanged: (value) => setState(() => query = value),
                decoration: InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: translateUi(context, 'Search 58 Wilayas'),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: matches.length,
                itemBuilder: (context, index) {
                  final wilaya = matches[index];
                  return ListTile(
                    title: LocalizedText(
                      '${wilaya.code}  -  ${wilaya.localizedLabel(context)}',
                    ),
                    onTap: () => Navigator.pop(context, wilaya),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
