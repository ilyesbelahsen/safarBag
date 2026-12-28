import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import 'geo_city_catalog.dart';
import 'trip.dart';
import 'trip_search_query.dart';
import 'trips_repository.dart';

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
        grams: widget.query.grams,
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
      body: firstPage.when(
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
          if (page.trips.isEmpty && _additionalTrips.isEmpty) {
            return _EmptyResults(
              title: strings.noTrips,
              description: strings.noTripsDescription,
            );
          }
          final trips = [...page.trips, ..._additionalTrips];
          final hasMore = _additionalTrips.isEmpty
              ? page.hasMore
              : _nextPage - 1 < page.totalPages;
          return ListView.separated(
            key: const Key('trip-results'),
            padding: const EdgeInsets.all(16),
            itemCount:
                trips.length + (hasMore || _loadMoreError != null ? 1 : 0),
            separatorBuilder: (context, index) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index < trips.length) {
                return TripCard(trip: trips[index]);
              }
              if (_loadMoreError != null) {
                return _SearchError(
                  message: strings.genericError,
                  onRetry: () => _loadMore(hasMore),
                );
              }
              return Center(
                child: TextButton(
                  onPressed: _loadingMore ? null : () => _loadMore(hasMore),
                  child: _loadingMore
                      ? const CircularProgressIndicator()
                      : Text(strings.loadMore),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class TripCard extends ConsumerWidget {
  const TripCard({required this.trip, super.key});

  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
    final languageCode = Localizations.localeOf(context).languageCode;
    final date = DateFormat.yMMMd(locale).format(trip.departureAt.toLocal());
    final capacity = (trip.remainingGrams / 1_000).toStringAsFixed(1);
    final price = NumberFormat.currency(
      locale: locale,
      symbol: '€',
    ).format(trip.pricePerKgCents / 100);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.pushNamed(
          'tripDetail',
          pathParameters: {'tripId': trip.id},
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.flight_takeoff, color: Color(0xFFE8603C)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${cityCatalog?.formatCity(trip.originCityId, trip.originCity, languageCode) ?? trip.originCity} → '
                      '${cityCatalog?.formatCity(trip.destinationCityId, trip.destinationCity, languageCode) ?? trip.destinationCity}',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              const SizedBox(height: 12),
              Text(strings.tripDate(date)),
              const SizedBox(height: 6),
              Text(strings.remainingCapacity('$capacity kg')),
              const SizedBox(height: 6),
              Text(strings.pricePerKg(price)),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({required this.title, required this.description});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.luggage_outlined, size: 48),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(description, textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class _SearchError extends StatelessWidget {
  const _SearchError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          TextButton(
            onPressed: onRetry,
            child: Text(AppLocalizations.of(context).retry),
          ),
        ],
      ),
    ),
  );
}
