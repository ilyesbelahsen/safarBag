import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../core/api_failure.dart';
import 'trip.dart';
import 'trips_repository.dart';

class MyTripsScreen extends ConsumerWidget {
  const MyTripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final trips = ref.watch(myTripsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.myTrips),
        actions: [
          IconButton(
            tooltip: strings.publishTrip,
            onPressed: () => context.go('/publish-trip'),
            icon: const Icon(Icons.add),
          ),
        ],
      ),
      body: trips.when(
        loading: () => Center(
          child: Semantics(
            label: strings.loading,
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (_, _) => _TripsMessage(
          message: strings.genericError,
          action: TextButton(
            onPressed: () => ref.invalidate(myTripsProvider),
            child: Text(strings.retry),
          ),
        ),
        data: (items) => items.isEmpty
            ? _TripsMessage(
                message: strings.noMyTrips,
                action: ElevatedButton(
                  onPressed: () => context.go('/publish-trip'),
                  child: Text(strings.publishTrip),
                ),
              )
            : RefreshIndicator(
                onRefresh: () async => ref.invalidate(myTripsProvider),
                child: ListView.separated(
                  key: const Key('my-trips-list'),
                  padding: const EdgeInsets.all(16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _MyTripCard(
                    trip: items[index],
                    onChanged: () => ref.invalidate(myTripsProvider),
                  ),
                ),
              ),
      ),
    );
  }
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
    final locale = Localizations.localeOf(context).toLanguageTag();
    final departure = DateFormat.yMMMd(locale)
        .add_jm()
        .format(trip.departureAt.toLocal());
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
              '${trip.originCity} → ${trip.destinationCity}',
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
