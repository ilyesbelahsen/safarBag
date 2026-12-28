import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../bookings/my_bookings_screen.dart';
import '../core/api_failure.dart';
import 'geo_city_catalog.dart';
import 'trip.dart';
import 'trips_repository.dart';

class MyTripsScreen extends ConsumerWidget {
  const MyTripsScreen({this.initialTabIndex = 0, super.key});

  final int initialTabIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);

    return DefaultTabController(
      length: 2,
      initialIndex: initialTabIndex,
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.myTrips),
          actions: [
            IconButton(
              tooltip: strings.publishTrip,
              onPressed: () => context.go('/publish-trip'),
              icon: const Icon(Icons.add),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: strings.tripListTab),
              Tab(text: strings.myBookings),
            ],
          ),
        ),
        body: const TabBarView(children: [_MyTripsTab(), MyBookingsScreen()]),
      ),
    );
  }
}

class _MyTripsTab extends ConsumerStatefulWidget {
  const _MyTripsTab();

  @override
  ConsumerState<_MyTripsTab> createState() => _MyTripsTabState();
}

class _MyTripsTabState extends ConsumerState<_MyTripsTab> {
  TripListFilter _filter = TripListFilter.upcoming;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final trips = ref.watch(myTripsProvider(_filter));

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SegmentedButton<TripListFilter>(
              key: const Key('my-trips-filters'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: TripListFilter.upcoming,
                  label: Text(strings.upcomingTrips),
                ),
                ButtonSegment(
                  value: TripListFilter.past,
                  label: Text(strings.pastTrips),
                ),
                ButtonSegment(
                  value: TripListFilter.cancelled,
                  label: Text(strings.cancelledTrips),
                ),
              ],
              selected: {_filter},
              onSelectionChanged: (selection) =>
                  setState(() => _filter = selection.single),
            ),
          ),
        ),
        Expanded(
          child: trips.when(
            loading: () => Center(
              child: Semantics(
                label: strings.loading,
                child: const CircularProgressIndicator(),
              ),
            ),
            error: (_, _) => _TripsMessage(
              message: strings.genericError,
              action: TextButton(
                onPressed: () => ref.invalidate(myTripsProvider(_filter)),
                child: Text(strings.retry),
              ),
            ),
            data: (page) => RefreshIndicator(
              onRefresh: () async => ref.invalidate(myTripsProvider(_filter)),
              child: ListView(
                key: const Key('my-trips-list'),
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  _TripsSummary(summary: page.summary),
                  const SizedBox(height: 16),
                  if (page.trips.isEmpty)
                    _TripsMessage(
                      message: switch (_filter) {
                        TripListFilter.upcoming => strings.noUpcomingTrips,
                        TripListFilter.past => strings.noPastTrips,
                        TripListFilter.cancelled => strings.noCancelledTrips,
                      },
                      action: ElevatedButton(
                        onPressed: () => context.go('/home'),
                        child: Text(strings.searchNextTrip),
                      ),
                    )
                  else
                    for (final trip in page.trips) ...[
                      _MyTripCard(
                        trip: trip,
                        onChanged: () => ref.invalidate(myTripsProvider),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TripsSummary extends StatelessWidget {
  const _TripsSummary({required this.summary});

  final MyTripsSummary summary;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final earnings = NumberFormat.currency(
      locale: locale,
      symbol: '€',
    ).format(summary.estimatedEarningsCents / 100);

    return Row(
      children: [
        Expanded(
          child: _SummaryCard(
            label: strings.estimatedEarnings,
            value: earnings,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _SummaryCard(
            label: strings.tripsTotal,
            value: NumberFormat.decimalPattern(locale)
                .format(summary.totalTrips),
          ),
        ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    ),
  );
}

class _MyTripCard extends ConsumerStatefulWidget {
  const _MyTripCard({required this.trip, required this.onChanged});

  final Trip trip;
  final VoidCallback onChanged;

  @override
  ConsumerState<_MyTripCard> createState() => _MyTripCardState();
}

class _MyTripCardState extends ConsumerState<_MyTripCard> {
  bool _cancelling = false;

  Future<void> _cancel() async {
    final strings = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.cancelTrip),
        content: Text(strings.cancelTripConfirmation),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.keepTrip),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.cancelTrip),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _cancelling = true);
    try {
      await ref.read(tripsRepositoryProvider).cancel(widget.trip.id);
      if (!mounted) return;
      widget.onChanged();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.tripCancelled)));
    } catch (error) {
      if (mounted) {
        final message = error is ApiFailure && error.statusCode == 409
            ? strings.tripHasAcceptedBooking
            : strings.genericError;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final trip = widget.trip;
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
    final languageCode = Localizations.localeOf(context).languageCode;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final localDeparture = trip.departureLocalAt;
    final departure = localDeparture == null
        ? strings.notSpecified
        : DateFormat.yMMMd(locale).add_jm().format(localDeparture);
    final status = switch (trip.status) {
      'PUBLISHED' => strings.tripStatusPublished,
      'CANCELLED' => strings.tripStatusCancelled,
      'COMPLETED' => strings.tripStatusCompleted,
      'PAUSED' => strings.tripStatusPaused,
      _ => strings.tripStatusDraft,
    };
    final remaining = (trip.remainingGrams / 1000).toStringAsFixed(1);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${cityCatalog?.formatCity(trip.originCityId, trip.originCity, languageCode) ?? trip.originCity} → '
              '${cityCatalog?.formatCity(trip.destinationCityId, trip.destinationCity, languageCode) ?? trip.destinationCity}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(strings.tripDate(departure)),
            Text(strings.remainingCapacity('$remaining kg')),
            Text('${strings.tripStatus}: $status'),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => context.pushNamed(
                    'tripDetail',
                    pathParameters: {'tripId': trip.id},
                  ),
                  child: Text(strings.tripDetails),
                ),
                if (trip.status == 'PUBLISHED')
                  OutlinedButton(
                    key: Key('cancel-trip-${trip.id}'),
                    onPressed: _cancelling ? null : _cancel,
                    child: _cancelling
                        ? const CircularProgressIndicator()
                        : Text(strings.cancelTrip),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TripsMessage extends StatelessWidget {
  const _TripsMessage({required this.message, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}
