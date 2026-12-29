import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/login_prompt.dart';
import '../settings/locale_controller.dart';
import 'city_picker_screen.dart';
import 'geo_city_catalog.dart';
import 'recent_searches.dart';
import 'trip_search_query.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({this.initialQuery, super.key});

  final TripSearchQuery? initialQuery;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _formKey = GlobalKey<FormState>();
  final _weightController = TextEditingController();
  final _dateController = TextEditingController();
  final Set<String> _selectedLuggageTypes = {'HOLD', 'CABIN', 'BACKPACK'};
  GeoCity? _originCity;
  GeoCity? _destinationCity;
  DateTime? _travelDate;
  TripSearchMode _searchMode = TripSearchMode.weight;
  TripSearchQuery? _appliedQuery;

  @override
  void initState() {
    super.initState();
    _applyInitialQuery(widget.initialQuery);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery) {
      _applyInitialQuery(widget.initialQuery);
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final initial = _travelDate == null
        ? ''
        : '?initial=${_travelDate!.toIso8601String().substring(0, 10)}';
    final selected = await context.push<DateTime>('/trip-date$initial');
    if (selected != null && mounted) {
      setState(() {
        _travelDate = selected;
        _dateController.text = DateFormat.yMMMd(
          Localizations.localeOf(context).toLanguageTag(),
        ).format(selected);
      });
    }
  }

  Future<void> _applyInitialQuery(TripSearchQuery? query) async {
    if (query == null || query == _appliedQuery) return;
    _appliedQuery = query;
    final catalog = await ref.read(geoCityCatalogProvider.future);
    if (!mounted || widget.initialQuery != query) return;
    setState(() {
      _originCity = catalog.cityById(query.originCityId);
      _destinationCity = catalog.cityById(query.destinationCityId);
      _travelDate = query.date == null
          ? null
          : DateTime(query.date!.year, query.date!.month, query.date!.day);
      _dateController.text = _travelDate == null
          ? ''
          : DateFormat.yMMMd(Localizations.localeOf(context).toLanguageTag())
                .format(_travelDate!);
      _searchMode = query.mode;
      _weightController.text = query.grams == null
          ? ''
          : (query.grams! / 1_000).toString();
      _selectedLuggageTypes
        ..clear()
        ..addAll(query.luggageTypes);
    });
  }

  Widget _cityField({
    required Key key,
    required String label,
    required IconData icon,
    required GeoCity? city,
    required ValueChanged<GeoCity> onSelected,
  }) => CitySelectorField(
    fieldKey: key,
    label: label,
    icon: icon,
    city: city,
    onSelected: (selected) => setState(() => onSelected(selected)),
  );

  Future<void> _search() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid || _originCity == null || _destinationCity == null) return;

    final grams = _searchMode == TripSearchMode.weight
        ? _parseKilograms(_weightController.text)
        : null;
    if (_searchMode == TripSearchMode.fullBag &&
        _selectedLuggageTypes.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).selectBagType)),
      );
      return;
    }
    final query = TripSearchQuery(
      originCityId: _originCity!.id,
      destinationCityId: _destinationCity!.id,
      mode: _searchMode,
      date: _travelDate,
      grams: grams,
      luggageTypes: _searchMode == TripSearchMode.fullBag
          ? _orderedLuggageTypes
          : const [],
    );
    await _searchWithQuery(query);
  }

  List<String> get _orderedLuggageTypes => const [
    'HOLD',
    'CABIN',
    'BACKPACK',
  ].where(_selectedLuggageTypes.contains).toList(growable: false);

  int? _parseKilograms(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(?:\.\d{1,3})?$').hasMatch(normalized)) return null;
    final parts = normalized.split('.');
    final kilograms = int.tryParse(parts[0]);
    final grams = parts.length == 1
        ? 0
        : int.tryParse(parts[1].padRight(3, '0'));
    if (kilograms == null || grams == null) return null;
    final totalGrams = kilograms * 1_000 + grams;
    return totalGrams > 0 && totalGrams <= 2_147_483_647 ? totalGrams : null;
  }

  String _searchCriteriaLabel(
    AppLocalizations strings,
    TripSearchMode mode,
    int? grams,
    List<String> luggageTypes,
    String locale,
  ) {
    if (mode == TripSearchMode.weight) {
      final weight = NumberFormat.decimalPattern(locale)
          .format((grams ?? 0) / 1_000);
      return strings.searchWeightSummary(weight, strings.kilogramsUnit);
    }
    final labels = luggageTypes
        .map((type) => _luggageTypeLabel(strings, type))
        .join(', ');
    return strings.searchFullBagSummary(labels);
  }

  String _luggageTypeLabel(AppLocalizations strings, String type) =>
      switch (type) {
        'HOLD' => strings.holdLuggage,
        'CABIN' => strings.cabinLuggage,
        'BACKPACK' => strings.backpackLuggage,
        _ => type,
      };

  Future<void> _searchWithQuery(TripSearchQuery query) async {
    try {
      await ref.read(recentSearchesProvider.notifier).record(query);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).recentSearchSaveFailed),
          ),
        );
      }
    }
    if (!mounted) return;
    context.goNamed(
      'searchResults',
      queryParameters: query.toQueryParameters(),
    );
  }

  Future<void> _openRecentSearch(RecentTripSearch entry) async {
    if (entry.isPastOn(DateTime.now())) {
      try {
        await ref.read(recentSearchesProvider.notifier).remove(entry);
      } catch (error) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).recentSearchSaveFailed,
              ),
            ),
          );
        }
      }
      return;
    }
    await _searchWithQuery(entry.toQuery());
  }

  Widget _recentSearchSection({
    required AppLocalizations strings,
    required List<RecentTripSearch> entries,
    required AsyncValue<GeoCityCatalog> catalogState,
    required String languageCode,
    required String locale,
  }) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final catalog = catalogState.value;
    if (catalog == null) {
      if (!catalogState.hasError) {
        return const Center(child: CircularProgressIndicator());
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(strings.genericError),
          TextButton(
            onPressed: () => ref.invalidate(geoCityCatalogProvider),
            child: Text(strings.retry),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                strings.recentSearchesTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton(
              key: const Key('recent-searches-clear'),
              onPressed: () async {
                try {
                  await ref.read(recentSearchesProvider.notifier).clear();
                } catch (error) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(strings.recentSearchSaveFailed)),
                    );
                  }
                }
              },
              child: Text(strings.clearRecentSearches),
            ),
          ],
        ),
        for (final entry in entries)
          Card(
            child: ListTile(
              key: Key('recent-search-${entry.storageKey}'),
              title: Text(
                '${catalog.formatCity(entry.originCityId, '', languageCode)}'
                ' → '
                '${catalog.formatCity(entry.destinationCityId, '', languageCode)}',
              ),
              subtitle: Text(
                strings.recentSearchDetails(
                  entry.date == null
                      ? strings.anyDate
                      : DateFormat.yMMMd(locale).format(entry.date!),
                  _searchCriteriaLabel(
                    strings,
                    entry.mode,
                    entry.grams,
                    entry.luggageTypes,
                    locale,
                  ),
                ),
              ),
              onTap: () => _openRecentSearch(entry),
              trailing: IconButton(
                key: Key('remove-recent-search-${entry.storageKey}'),
                tooltip: strings.removeRecentSearch,
                onPressed: () async {
                  try {
                    await ref
                        .read(recentSearchesProvider.notifier)
                        .remove(entry);
                  } catch (error) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(strings.recentSearchSaveFailed)),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final recentSearches = ref.watch(recentSearchesProvider);
    final cityCatalogState = ref.watch(geoCityCatalogProvider);
    final languageCode = Localizations.localeOf(context).languageCode;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.appName),
        actions: [
          PopupMenuButton<String>(
            key: const Key('guest-language-menu'),
            tooltip: strings.language,
            icon: const Icon(Icons.translate),
            onSelected: (languageCode) => ref
                .read(localeControllerProvider.notifier)
                .setLanguage(languageCode),
            itemBuilder: (context) => [
              PopupMenuItem(value: 'fr', child: Text(strings.french)),
              PopupMenuItem(value: 'ar', child: Text(strings.arabic)),
            ],
          ),
          IconButton(
            tooltip: strings.profileTitle,
            onPressed: () async {
              final signedIn = await requireSignIn(context, ref);
              if (!context.mounted || !signedIn) return;
              context.go('/profile');
            },
            icon: const Icon(Icons.person_outline),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.luggage_outlined,
                      size: 52,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      strings.searchTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 24),
                    _cityField(
                      key: const Key('departure-city'),
                      label: strings.departureCity,
                      icon: Icons.trip_origin,
                      city: _originCity,
                      onSelected: (city) => _originCity = city,
                    ),
                    const SizedBox(height: 12),
                    _cityField(
                      key: const Key('arrival-city'),
                      label: strings.arrivalCity,
                      icon: Icons.location_on_outlined,
                      city: _destinationCity,
                      onSelected: (city) => _destinationCity = city,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('travel-date'),
                      readOnly: true,
                      onTap: _chooseDate,
                      decoration: InputDecoration(
                        labelText: strings.travelDate,
                        hintText: strings.anyDate,
                        prefixIcon: const Icon(Icons.calendar_month_outlined),
                        suffixIcon: _travelDate == null
                            ? null
                            : IconButton(
                                tooltip: strings.anyDate,
                                onPressed: () => setState(() {
                                  _travelDate = null;
                                  _dateController.clear();
                                }),
                                icon: const Icon(Icons.close),
                              ),
                      ),
                      controller: _dateController,
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<TripSearchMode>(
                      key: const Key('trip-search-mode'),
                      showSelectedIcon: false,
                      segments: [
                        ButtonSegment(
                          value: TripSearchMode.weight,
                          label: Text(strings.searchByWeight),
                        ),
                        ButtonSegment(
                          value: TripSearchMode.fullBag,
                          label: Text(strings.searchFullBag),
                        ),
                      ],
                      selected: {_searchMode},
                      onSelectionChanged: (selection) => setState(() {
                        _searchMode = selection.single;
                      }),
                    ),
                    const SizedBox(height: 12),
                    if (_searchMode == TripSearchMode.weight)
                      TextFormField(
                        key: const Key('weight-kilograms'),
                        controller: _weightController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textDirection: ui.TextDirection.ltr,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                        ],
                        decoration: InputDecoration(
                          labelText: strings.searchWeightKg,
                          prefixIcon: const Icon(Icons.scale_outlined),
                        ),
                        validator: (value) =>
                            _parseKilograms(value ?? '') == null
                            ? strings.invalidWeight
                            : null,
                      )
                    else ...[
                      Text(
                        strings.chooseFullBagTypes,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      for (final type in const ['HOLD', 'CABIN', 'BACKPACK'])
                        CheckboxListTile(
                          key: Key('search-luggage-$type'),
                          contentPadding: EdgeInsets.zero,
                          value: _selectedLuggageTypes.contains(type),
                          title: Text(_luggageTypeLabel(strings, type)),
                          onChanged: (selected) => setState(() {
                            if (selected == true) {
                              _selectedLuggageTypes.add(type);
                            } else {
                              _selectedLuggageTypes.remove(type);
                            }
                          }),
                        ),
                    ],
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      key: const Key('search-trips'),
                      onPressed: _search,
                      icon: const Icon(Icons.search),
                      label: Text(strings.searchTrips),
                    ),
                    const SizedBox(height: 24),
                    if (recentSearches.hasError) ...[
                      Text(strings.recentSearchLoadFailed),
                      TextButton(
                        onPressed: () => ref.invalidate(recentSearchesProvider),
                        child: Text(strings.retry),
                      ),
                    ] else if (recentSearches.value case final entries?) ...[
                      _recentSearchSection(
                        strings: strings,
                        entries: entries,
                        catalogState: cityCatalogState,
                        languageCode: languageCode,
                        locale: locale,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
