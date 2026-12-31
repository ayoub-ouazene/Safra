import '../trip_details/location_picker.dart';
import '../agency/agency_catalogs.dart';
import '../../data/repositories/geocoding_repository.dart';
import '../../l10n/translation_lookup.dart';
import '../../l10n/localized_text.dart';
import '../../l10n/l10n.dart';
import '../../l10n/catalog_labels.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/network/api_config.dart';
import '../../core/theme/safra_colors.dart';
import '../../core/theme/safra_spacing.dart';
import '../../core/theme/safra_typography.dart';
import '../../data/models/trip_models.dart';
import '../../providers/api_providers.dart';
import '../../providers/reservation_providers.dart';
import '../../core/widgets/safra_page_header.dart';
import '../../core/widgets/safra_surface_card.dart';
import '../../core/widgets/language_setting_tile.dart';
import '../../core/widgets/offline_banner.dart';
import '../../core/network/connectivity_service.dart';
import '../../core/storage/offline_cache_service.dart';
import '../../providers/offline_cache_providers.dart';
import '../../app/startup_splash.dart';
import 'remote_trip_card.dart';

class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({
    super.key,
    this.initialFilters = const {},
    this.guestMode = false,
  });

  final Map<String, String> initialFilters;
  final bool guestMode;

  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  Timer? _departureTimer;
  List<Map<String, String>> _wilayas = const [];
  String? _departureCode;
  String? _destinationCode;
  String? _categoryCode;
  int? _durationDays;
  String? _minPrice;
  String? _maxPrice;
  MapPlace? _reference;
  String _sortBy = 'starts_soon';
  int _offset = 0;
  final List<TripSearchResult> _items = [];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  bool _retryReset = false;
  String? _error;
  int _generation = 0;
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
    _departureCode = widget.initialFilters['departure'];
    _destinationCode = widget.initialFilters['destination'];
    _categoryCode = widget.initialFilters['category'];
    _durationDays = int.tryParse(widget.initialFilters['duration'] ?? '');
    _minPrice = widget.initialFilters['min_price_dzd'];
    _maxPrice = widget.initialFilters['max_price_dzd'];
    _searchController.text = widget.initialFilters['query'] ?? '';
    _sortBy = _safeSort(widget.initialFilters['sort_by']);
    _loadWilayas();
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
      _reference = null;
      _searchController.text = widget.initialFilters['query'] ?? '';
      _loadTrips(reset: true);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _departureTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadWilayas() async {
    try {
      final raw = await rootBundle.loadString('assets/data/wilayas.json');
      final json = jsonDecode(raw) as Map<String, dynamic>;
      if (!mounted) return;
      setState(() {
        _wilayas = (json['wilayas'] as List<dynamic>)
            .map((item) => Map<String, String>.from(item as Map))
            .toList(growable: false);
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'The wilaya catalog could not be loaded.');
      }
    }
  }

  Future<void> _loadTrips({
    required bool reset,
    bool keepVisible = false,
  }) async {
    if (!ApiConfig.useApi) {
      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = 'Live trip service is not enabled. Start the backend and enable API mode.';
        _items.clear();
      });
      markStartupContentReady(ref, context);
      return;
    }
    if (!reset && (_loading || _loadingMore || !_hasMore)) return;
    if (reset) _departureTimer?.cancel();
    final generation = reset ? ++_generation : _generation;
    final offset = reset ? 0 : _offset;
    final query = _searchController.text.trim();
    final sortBy = _sortBy;
    setState(() {
      if (reset) {
        if (!keepVisible) {
          _items.clear();
          _total = 0;
          _hasMore = false;
          _offset = 0;
        }
        _loading = true;
      } else {
        _loadingMore = true;
      }
      _error = null;
    });
    try {
      final page = await ref
          .read(tripsRepositoryProvider)
          .listPublicTrips(
            query: query.isEmpty ? null : query,
            departureWilayaCode: _departureCode,
            destinationWilayaCode: _destinationCode,
            categoryCode: _categoryCode,
            durationDays: _durationDays,
            minPriceDzd: _minPrice,
            maxPriceDzd: _maxPrice,
            sortBy: sortBy,
            reference: _reference?.point,
            availableOnly: false,
            excludeJoined: !widget.guestMode,
            futureOnly: true,
            limit: 20,
            offset: offset,
          );
      if (!mounted || generation != _generation) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(
          page.items.where(
            (item) => item.trip.startsAt.isAfter(DateTime.now()),
          ),
        );
        _total = page.total;
        _offset = page.offset + page.items.length;
        _hasMore = page.hasMore;
        _loading = false;
        _loadingMore = false;
      });
    } on OfflineCacheMiss {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _retryReset = reset;
        _error = 'offline_cache_miss';
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        _retryReset = reset;
        _error = 'Could not load trips. Check your connection and retry.';
      });
    } finally {
      if (mounted && generation == _generation && !_loading) {
        _scheduleDepartureRefresh();
        markStartupContentReady(ref, context);
      }
    }
  }

  void _scheduleDepartureRefresh() {
    _departureTimer?.cancel();
    if (_items.isEmpty) return;
    final next = _items
        .map((item) => item.trip.startsAt)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final delay = next.difference(DateTime.now());
    _departureTimer = Timer(
      delay > Duration.zero
          ? delay + const Duration(milliseconds: 100)
          : Duration.zero,
      () {
        if (!mounted) return;
        setState(() {
          _items.removeWhere(
            (item) => !item.trip.startsAt.isAfter(DateTime.now()),
          );
        });
        _loadTrips(reset: true, keepVisible: true);
      },
    );
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    ++_generation;
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => _loadTrips(reset: true),
    );
  }

  Future<void> _chooseReference() async {
    final result = await Navigator.of(context).push<MapPlace>(
      MaterialPageRoute(
        builder: (context) => LocationPicker(
          title: context.l10n.mapReference,
          point: _reference?.point,
          referenceOnly: true,
          wilayas: [
            for (final w in _wilayas)
              AgencyCatalogOption(
                code: w['code']!,
                label: w['name']!,
                labelFr: w['nameFr'],
                labelAr: w['nameAr'],
              ),
          ],
        ),
      ),
    );
    if (!mounted || result == null) return;
    _debounce?.cancel();
    setState(() {
      _reference = result;
      _sortBy = 'nearest';
    });
    await _loadTrips(reset: true);
  }

  Future<void> _chooseWilaya({required bool departure}) async {
    if (_wilayas.length != 58) {
      setState(
        () => _error = 'The local Wilaya catalog is unavailable or incomplete.',
      );
      return;
    }
    final selected = await showModalBottomSheet<Map<String, String>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheet) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: _WilayaPicker(wilayas: _wilayas),
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (departure) {
        _departureCode = selected['code'];
      } else {
        _destinationCode = selected['code'];
      }
    });
    _loadTrips(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(connectionStatusProvider, (before, after) {
      if (_sortBy == 'nearest' &&
          after == SafraConnection.online &&
          (before == SafraConnection.offline ||
              before == SafraConnection.backendUnavailable)) {
        _loadTrips(reset: true);
      }
    });
    if (!widget.guestMode) {
      ref.listen(myReservationsProvider, (previous, next) async {
        final before = previous?.valueOrNull
            ?.where(
              (r) =>
                  r.status == 'confirmed' ||
                  r.status == 'cancellation_requested',
            )
            .map((r) => r.tripId)
            .toSet();
        final after = next.valueOrNull
            ?.where(
              (r) =>
                  r.status == 'confirmed' ||
                  r.status == 'cancellation_requested',
            )
            .map((r) => r.tripId)
            .toSet();
        if (after != null &&
            (before == null ||
                before.length != after.length ||
                !before.containsAll(after)) &&
            !_loading) {
          await ref.read(offlineCacheProvider).invalidateCollections([
            'public_trips',
          ], discardSaved: false);
          if (mounted && !_loading) {
            _loadTrips(reset: true, keepVisible: true);
          }
        }
      });
    }
    ref.listen<int>(cacheCollectionRevisionProvider('public_trips'), (_, _) {
      if (!_manualRefresh && !_loading && mounted) {
        _loadTrips(reset: true, keepVisible: true);
      }
    });
    return Scaffold(
      appBar: SafraPageAppBar(
        title: 'Explore Algeria',
        showBack: widget.guestMode,
        onBack: widget.guestMode
            ? () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).maybePop();
                } else {
                  context.go('/');
                }
              }
            : null,
      ),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: _tripList(),
          ),
        ),
      ),
    );
  }

  Widget _tripList() {
    final joined = widget.guestMode
        ? const <String>{}
        : (ref.watch(myReservationsProvider).valueOrNull ?? [])
              .where(
                (r) =>
                    r.status == 'confirmed' ||
                    r.status == 'cancellation_requested',
              )
              .map((r) => r.tripId)
              .toSet();
    final visibleItems = _items
        .where((item) => !joined.contains(item.trip.id))
        .toList();
    final visibleTotal = (_total - (_items.length - visibleItems.length)).clamp(
      0,
      _total,
    );
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 300 &&
            _error == null &&
            _hasMore &&
            !_loadingMore &&
            !_loading) {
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
            if (widget.guestMode) ...[
              const LanguageSettingTile(),
              SafraSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.uiTravelAgency,
                      style: SafraTypography.cardTitle,
                    ),
                    const SizedBox(height: 6),
                    Text(context.l10n.guestAgencyFeatures),
                    TextButton(
                      onPressed: () => context.push(
                        '/auth-method?mode=register&role=agency',
                      ),
                      child: Text(context.l10n.guestAgencyRegister),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE8F4EF), Color(0xFFF5F8F0)],
                  ),
                  border: Border.all(color: const Color(0xFFD3E8DD)),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                      ),
                      child: const Icon(
                        Icons.explore_outlined,
                        color: SafraColors.primary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.l10n.guestBrowseHint,
                        style: SafraTypography.secondary.copyWith(
                          color: SafraColors.successText,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => context.push('/auth-method?mode=signin'),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: Text(
                            context.l10n.guestSignIn,
                            style: SafraTypography.caption.copyWith(
                              color: SafraColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            ListenableBuilder(
              listenable: ref.read(connectivityServiceProvider),
              builder: (context, _) =>
                  !ref.read(connectivityServiceProvider).showingSavedData
                  ? const SizedBox.shrink()
                  : Text(
                      _sortBy == 'nearest' ? context.l10n.mapOffline : 'Offline results include only previously loaded pages and searches.',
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
                  onPressed: () => context.push(
                    widget.guestMode ? '/guest/filters' : '/traveler/filters',
                  ),
                  icon: const Icon(Icons.tune),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: ListenableBuilder(
                    listenable: ref.read(connectivityServiceProvider),
                    builder: (context, _) => LocalizedText(
                      !ref.read(connectivityServiceProvider).showingSavedData
                          ? (visibleTotal == 1
                                ? '1 trip'
                                : '$visibleTotal trips')
                          : context.l10n.integrationSavedTripCount(
                              visibleItems.length,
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
                      if (value == 'nearest') {
                        _chooseReference();
                        return;
                      }
                      _debounce?.cancel();
                      setState(() {
                        _sortBy = value;
                        _reference = null;
                      });
                      _loadTrips(reset: true);
                    },
                    items: [
                      DropdownMenuItem(
                        value: 'nearest',
                        child: Text(
                          context.l10n.mapNearest,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const DropdownMenuItem(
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
            if (_sortBy == 'nearest') ...[
              Text(
                context.l10n.mapReferenceHint,
                style: SafraTypography.caption,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.location_on_outlined),
                title: Text(
                  _reference?.label ?? context.l10n.mapSelected,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(context.l10n.mapReferenceChange),
                onTap: _chooseReference,
                trailing: IconButton(
                  tooltip: context.l10n.mapReferenceClear,
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    setState(() {
                      _reference = null;
                      _sortBy = 'starts_soon';
                    });
                    _loadTrips(reset: true);
                  },
                ),
              ),
            ],
            if (_minPrice != null && _maxPrice != null)
              LocalizedText(
                'Published trip prices: $_minPrice to $_maxPrice DZD',
                style: SafraTypography.caption,
              ),
            const SizedBox(height: 12),
            if (_loading && _items.isEmpty)
              SizedBox(
                height: (MediaQuery.sizeOf(context).height * .48).clamp(
                  220.0,
                  520.0,
                ),
                child: const Center(child: CircularProgressIndicator()),
              )
            else if (_items.isEmpty && _error == 'offline_cache_miss')
              SafraOfflineEmptyCard(onRetry: () => _loadTrips(reset: true))
            else if (_items.isEmpty && _error != null)
              Column(
                children: [
                  LocalizedText(_error!, style: SafraTypography.secondary),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () => _loadTrips(reset: true),
                    child: const LocalizedText('Retry'),
                  ),
                ],
              )
            else if (visibleItems.isEmpty)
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
              ...visibleItems.map(
                (result) => Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: RemoteTripCard(
                    result: result,
                    guestMode: widget.guestMode,
                  ),
                ),
              ),
              if (_loadingMore)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                ),
            ],
            if (_items.isNotEmpty && _error != null)
              OutlinedButton(
                onPressed: () =>
                    _loadTrips(reset: _retryReset, keepVisible: true),
                child: const LocalizedText('Retry'),
              ),
          ],
        ),
      ),
    );
  }

  String _wilayaLabel(String? code, String fallback) {
    if (code == null) return fallback;
    for (final item in _wilayas) {
      if (item['code'] == code) {
        return '${item['code']}  -  ${wilayaName(context, item)}';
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
  final List<Map<String, String>> wilayas;

  @override
  State<_WilayaPicker> createState() => _WilayaPickerState();
}

class _WilayaPickerState extends State<_WilayaPicker> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final matches = widget.wilayas
        .where(
          (item) =>
              '${item['code']} ${item['name']} ${item['nameFr']} ${item['nameAr']}'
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
                      '${wilaya['code']}  -  ${wilayaName(context, wilaya)}',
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
