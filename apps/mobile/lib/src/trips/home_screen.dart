import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../auth/login_prompt.dart';
import '../settings/locale_controller.dart';
import '../theme/spacing.dart';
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
  final _dateController = TextEditingController();
  List<TripLuggageSelection> _luggageSelections = const [];
  GeoCity? _originCity;
  GeoCity? _destinationCity;
  DateTime? _travelDate;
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
      _luggageSelections =
          query.luggageSelections ??
          (query.grams != null
              ? [
                  TripLuggageSelection(
                    luggageType: 'HOLD',
                    mode: LuggageSelectionMode.perKilo,
                    grams: query.grams,
                  ),
                ]
              : query.luggageTypes
                    .map(
                      (type) => TripLuggageSelection(
                        luggageType: type,
                        mode: LuggageSelectionMode.full,
                      ),
                    )
                    .toList(growable: false));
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

  Future<void> _chooseLuggage() async {
    final selection = await context.push<List<TripLuggageSelection>>(
      '/luggage-search',
      extra: _luggageSelections,
    );
    if (selection != null && mounted) {
      setState(() => _luggageSelections = selection);
    }
  }

  Future<void> _search() async {
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid || _originCity == null || _destinationCity == null) return;

    if (_luggageSelections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).luggageSelectionRequired),
        ),
      );
      return;
    }
    final query = TripSearchQuery(
      originCityId: _originCity!.id,
      destinationCityId: _destinationCity!.id,
      mode:
          _luggageSelections.any(
            (selection) => selection.mode == LuggageSelectionMode.full,
          )
          ? TripSearchMode.fullBag
          : TripSearchMode.weight,
      date: _travelDate,
      luggageSelections: _luggageSelections,
    );
    await _searchWithQuery(query);
  }

  String _searchCriteriaLabel(
    AppLocalizations strings,
    List<TripLuggageSelection>? selections,
    TripSearchMode legacyMode,
    int? legacyGrams,
    List<String> legacyTypes,
    String locale,
  ) {
    if (selections != null) {
      return _selectionSummary(strings, selections, locale);
    }
    if (legacyMode == TripSearchMode.weight) {
      final weight = NumberFormat.decimalPattern(locale)
          .format((legacyGrams ?? 0) / 1_000);
      return strings.searchWeightSummary(weight, strings.kilogramsUnit);
    }
    final labels = legacyTypes
        .map((type) => _luggageTypeLabel(strings, type))
        .join(', ');
    return strings.searchFullBagSummary(labels);
  }

  String _selectionSummary(
    AppLocalizations strings,
    List<TripLuggageSelection> selections,
    String locale,
  ) => selections
      .map((selection) {
        final type = _luggageTypeLabel(strings, selection.luggageType);
        if (selection.mode == LuggageSelectionMode.full) {
          return '$type ${strings.luggageComplete.toLowerCase()}';
        }
        final weight = NumberFormat.decimalPattern(locale)
            .format(selection.grams! / 1_000);
        return '$type $weight ${strings.kilogramsUnit}';
      })
      .join(' · ');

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
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Card(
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
                      entry.luggageSelections,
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
                          SnackBar(
                            content: Text(strings.recentSearchSaveFailed),
                          ),
                        );
                      }
                    }
                  },
                  icon: const Icon(AppIcons.delete),
                ),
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
            icon: const Icon(AppIcons.languages),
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
            icon: const Icon(AppIcons.profile),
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
                      AppIcons.luggage,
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
                      icon: AppIcons.location,
                      city: _originCity,
                      onSelected: (city) => _originCity = city,
                    ),
                    const SizedBox(height: 12),
                    _cityField(
                      key: const Key('arrival-city'),
                      label: strings.arrivalCity,
                      icon: AppIcons.location,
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
                        prefixIcon: const Icon(AppIcons.calendar),
                        suffixIcon: _travelDate == null
                            ? null
                            : IconButton(
                                tooltip: strings.anyDate,
                                onPressed: () => setState(() {
                                  _travelDate = null;
                                  _dateController.clear();
                                }),
                                icon: const Icon(AppIcons.close),
                              ),
                      ),
                      controller: _dateController,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const Key('choose-search-luggage'),
                      onPressed: _chooseLuggage,
                      icon: const Icon(AppIcons.luggage),
                      label: Text(
                        _luggageSelections.isEmpty
                            ? strings.searchWhatToSend
                            : _selectionSummary(
                                strings,
                                _luggageSelections,
                                locale,
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      key: const Key('search-trips'),
                      onPressed: _search,
                      icon: const Icon(AppIcons.search),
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
