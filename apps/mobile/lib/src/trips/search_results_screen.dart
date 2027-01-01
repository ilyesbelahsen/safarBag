import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:convert';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../common/app_route_summary.dart';
import '../common/app_search_summary_bar.dart';
import '../common/app_state_view.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import 'geo_city_catalog.dart';
import 'trip.dart';
import 'trip_search_query.dart';
import 'trips_repository.dart';
import 'public_traveler_avatar.dart';

class SearchResultsScreen extends ConsumerStatefulWidget {
  const SearchResultsScreen({required this.query, super.key});

  final TripSearchQuery query;

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  final List<Trip> _additionalTrips = [];
  Object? _loadMoreError;
  bool _loadingMore = false;
  int _nextPage = 2;

  Future<void> _loadMore(bool hasMore) async {
    if (_loadingMore || !hasMore) return;
    setState(() {
      _loadingMore = true;
      _loadMoreError = null;
    });
    try {
      final pageQuery = TripSearchQuery(
        originCityId: widget.query.originCityId,
        destinationCityId: widget.query.destinationCityId,
        date: widget.query.date,
        mode: widget.query.mode,
        grams: widget.query.grams,
        luggageTypes: widget.query.luggageTypes,
        luggageSelections: widget.query.luggageSelections,
        page: _nextPage,
      );
      final page = await ref.read(tripSearchProvider(pageQuery).future);
      if (mounted) {
        setState(() {
          _additionalTrips.addAll(page.trips);
          _nextPage = page.page + 1;
        });
      }
    } catch (error) {
      if (mounted) setState(() => _loadMoreError = error);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final firstPage = ref.watch(tripSearchProvider(widget.query));

    return Scaffold(
      appBar: AppBar(title: Text(strings.searchResults)),
      body: Column(
        children: [
          _SearchSummaryBanner(
            query: widget.query,
            onTap: () {
              final query = TripSearchQuery(
                originCityId: widget.query.originCityId,
                destinationCityId: widget.query.destinationCityId,
                date: widget.query.date,
                mode: widget.query.mode,
                grams: widget.query.grams,
                luggageTypes: widget.query.luggageTypes,
                luggageSelections: widget.query.luggageSelections,
              );
              context.goNamed(
                'home',
                queryParameters: query.toQueryParameters(),
              );
            },
          ),
          Expanded(
            child: firstPage.when(
              loading: () => Center(
                child: Semantics(
                  label: strings.loading,
                  child: const CircularProgressIndicator(),
                ),
              ),
              error: (_, _) => _SearchError(
                message: strings.genericError,
                onRetry: () => ref.invalidate(tripSearchProvider(widget.query)),
              ),
              data: (page) {
                final trips = [...page.trips, ..._additionalTrips];
                final hasMore = _additionalTrips.isEmpty
                    ? page.hasMore
                    : _nextPage - 1 < page.totalPages;
                if (trips.isEmpty) {
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(
                        strings.tripCountFound(page.total.toString()),
                        key: const Key('trip-results-count'),
                      ),
                      const SizedBox(height: 16),
                      _EmptyResults(
                        title: strings.noTrips,
                        description: strings.noTripsDescription,
                        onModify: () => context.goNamed(
                          'home',
                          queryParameters: widget.query.toQueryParameters(),
                        ),
                      ),
                    ],
                  );
                }
                return ListView.separated(
                  key: const Key('trip-results'),
                  padding: const EdgeInsets.all(16),
                  itemCount:
                      trips.length +
                      1 +
                      (hasMore || _loadMoreError != null ? 1 : 0),
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Text(
                        strings.tripCountFound(page.total.toString()),
                        key: const Key('trip-results-count'),
                      );
                    }
                    final tripIndex = index - 1;
                    if (tripIndex < trips.length) {
                      return TripCard(
                        trip: trips[tripIndex],
                        grams: widget.query.grams,
                        luggageTypes:
                            widget.query.mode == TripSearchMode.fullBag
                            ? widget.query.luggageTypes
                            : null,
                        luggageSelections: widget.query.luggageSelections,
                      );
                    }
                    if (_loadMoreError != null) {
                      return _SearchError(
                        message: strings.genericError,
                        onRetry: () => _loadMore(hasMore),
                      );
                    }
                    return Center(
                      child: TextButton(
                        onPressed: _loadingMore
                            ? null
                            : () => _loadMore(hasMore),
                        child: _loadingMore
                            ? const CircularProgressIndicator()
                            : Text(strings.loadMore),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchSummaryBanner extends ConsumerWidget {
  const _SearchSummaryBanner({required this.query, required this.onTap});

  final TripSearchQuery query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final languageCode = Localizations.localeOf(context).languageCode;
    final catalog = ref.watch(geoCityCatalogProvider).value;
    final origin =
        catalog?.formatCity(query.originCityId, '', languageCode) ??
        query.originCityId.toString();
    final destination =
        catalog?.formatCity(query.destinationCityId, '', languageCode) ??
        query.destinationCityId.toString();
    final selectedDate = query.date == null
        ? null
        : DateTime(query.date!.year, query.date!.month, query.date!.day);
    final today = DateUtils.dateOnly(DateTime.now());
    final dateLabel = selectedDate == null
        ? strings.anyDate
        : DateUtils.isSameDay(selectedDate, today.add(const Duration(days: 1)))
        ? strings.tomorrow
        : DateUtils.isSameDay(selectedDate, today)
        ? strings.today
        : DateFormat.yMMMd(locale).format(selectedDate);
    final criteria = query.luggageSelections != null
        ? query.luggageSelections!
              .map((selection) {
                final type = _luggageTypeLabel(strings, selection.luggageType);
                if (selection.mode == LuggageSelectionMode.full) {
                  return '$type ${strings.luggageComplete.toLowerCase()}';
                }
                final weight = NumberFormat.decimalPattern(locale)
                    .format(selection.grams! / 1_000);
                return '$type $weight ${strings.kilogramsUnit}';
              })
              .join(' · ')
        : query.mode == TripSearchMode.weight
        ? strings.searchWeightSummary(
            (query.grams! / 1_000).toStringAsFixed(1),
            strings.kilogramsUnit,
          )
        : strings.searchFullBagSummary(
            query.luggageTypes
                .map((type) => _luggageTypeLabel(strings, type))
                .join(', '),
          );

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        0,
      ),
      child: AppSearchSummaryBar(
        key: const Key('search-summary-banner'),
        summary: strings.searchSummary(
          origin,
          destination,
          dateLabel,
          criteria,
        ),
        onTap: onTap,
      ),
    );
  }
}

class TripCard extends ConsumerWidget {
  const TripCard({
    required this.trip,
    this.grams,
    this.luggageTypes,
    this.luggageSelections,
    super.key,
  });

  final Trip trip;
  final int? grams;
  final List<String>? luggageTypes;
  final List<TripLuggageSelection>? luggageSelections;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
    final languageCode = Localizations.localeOf(context).languageCode;
    final currency = NumberFormat.currency(locale: locale, symbol: '€');
    final priceCents =
        grams == null && luggageTypes == null && luggageSelections == null
        ? trip.startingPriceCents
        : trip.searchPriceCents;
    final formattedPrice = priceCents == null
        ? '—'
        : currency.format(priceCents / 100);
    final price =
        grams == null && luggageTypes == null && luggageSelections == null
        ? strings.fromPrice(formattedPrice)
        : formattedPrice;
    final luggageOptions = trip.luggageOptions
        .where((option) => option.isAvailable)
        .map((option) {
          final label = _luggageTypeLabel(strings, option.luggageType);
          final weightGrams = option.pricingMode == 'FULL'
              ? option.maxGrams
              : option.remainingGrams;
          if (weightGrams == null) return label;
          final weight = NumberFormat.decimalPattern(locale)
              .format(weightGrams / 1_000);
          final capacity = option.pricingMode == 'FULL'
              ? strings.maxWeightSummary(weight)
              : strings.remainingWeightSummary(weight);
          return '$label · $capacity';
        })
        .join(' · ');

    final traveler = trip.traveler;
    final departure = trip.departureLocalAt;
    final arrival = trip.arrivalLocalAt;
    final origin =
        cityCatalog?.formatCity(
          trip.originCityId,
          trip.originCity,
          languageCode,
        ) ??
        trip.originCity;
    final destination =
        cityCatalog?.formatCity(
          trip.destinationCityId,
          trip.destinationCity,
          languageCode,
        ) ??
        trip.destinationCity;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushNamed(
          'tripDetail',
          pathParameters: {'tripId': trip.id},
          queryParameters: luggageSelections != null
              ? {
                  'luggage': jsonEncode(
                    luggageSelections!
                        .map((selection) => selection.toJson())
                        .toList(),
                  ),
                }
              : {
                  if (grams != null) 'grams': '$grams',
                  if (luggageTypes != null)
                    'luggageTypes': luggageTypes!.join(','),
                },
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  price,
                  maxLines: 1,
                  textAlign: TextAlign.start,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(color: AppColors.accent),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              AppRouteSummary(
                departureTime: departure == null
                    ? strings.notSpecified
                    : DateFormat.Hm(locale).format(departure),
                origin: origin,
                arrivalTime: arrival == null
                    ? null
                    : DateFormat.Hm(locale).format(arrival),
                destination: destination,
              ),
              if (departure != null) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  DateFormat.yMMMd(locale).format(departure),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              if (luggageOptions.isNotEmpty) Text(luggageOptions),
              const Divider(height: 24),
              if (traveler != null)
                InkWell(
                  key: Key('trip-traveler-${trip.id}'),
                  onTap: () => context.push('/travelers/${traveler.id}'),
                  child: Row(
                    children: [
                      PublicTravelerAvatar(
                        travelerId: traveler.id,
                        firstName: traveler.firstName,
                        radius: AppSpacing.avatarStandardRadius,
                        photoAvailable: traveler.profilePhotoAvailable,
                        identityVerified: traveler.identityVerified,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              traveler.firstName ??
                                  strings.travelerNameUnavailable,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            if (traveler.rating != null &&
                                traveler.reviewCount > 0)
                              Row(
                                key: Key('trip-traveler-rating-${trip.id}'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    AppIcons.star,
                                    size: 16,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    NumberFormat(
                                      '0.0',
                                      locale,
                                    ).format(traveler.rating),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              )
                            else
                              Text(
                                strings.newTraveler,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

String _luggageTypeLabel(AppLocalizations strings, String type) =>
    switch (type) {
      'HOLD' => strings.holdLuggage,
      'CABIN' => strings.cabinLuggage,
      'BACKPACK' => strings.backpackLuggage,
      _ => type,
    };

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({
    required this.title,
    required this.description,
    required this.onModify,
  });

  final String title;
  final String description;
  final VoidCallback onModify;

  @override
  Widget build(BuildContext context) => AppStateView(
    icon: AppIcons.luggage,
    title: title,
    message: description,
    action: OutlinedButton(
      onPressed: onModify,
      child: Text(AppLocalizations.of(context).modifyLuggageSearch),
    ),
  );
}

class _SearchError extends StatelessWidget {
  const _SearchError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AppStateView(
    icon: AppIcons.error,
    message: message,
    action: TextButton(
      onPressed: onRetry,
      child: Text(AppLocalizations.of(context).retry),
    ),
  );
}
