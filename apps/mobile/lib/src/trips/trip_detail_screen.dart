import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../common/guest_action_notice.dart';
import '../common/identity_requirement_notice.dart';
import '../core/api_failure.dart';
import 'geo_city_catalog.dart';
import 'trip.dart';
import 'trips_repository.dart';

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final trip = ref.watch(tripDetailProvider(tripId));

    return Scaffold(
      appBar: AppBar(title: Text(strings.tripDetails)),
      body: trip.when(
        loading: () => Center(
          child: Semantics(
            label: strings.loading,
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (error, _) => _DetailFailure(
          message: error is ApiFailure && error.statusCode == 404
              ? strings.notFound
              : strings.genericError,
          onRetry: () => ref.invalidate(tripDetailProvider(tripId)),
        ),
        data: (trip) => _TripDetail(trip: trip),
      ),
    );
  }
}

class _TripDetail extends ConsumerWidget {
  const _TripDetail({required this.trip});

  final Trip trip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final languageCode = Localizations.localeOf(context).languageCode;
    final user = ref.watch(authControllerProvider).value;
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
    final verified = user?.identityStatus == 'VERIFIED';
    final date = DateFormat.yMMMMd(locale).format(trip.departureAt.toLocal());
    final capacity = (trip.remainingGrams / 1_000).toStringAsFixed(1);
    final price = NumberFormat.currency(
      locale: locale,
      symbol: '€',
    ).format(trip.pricePerKgCents / 100);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.flight_takeoff, color: Color(0xFFE8603C)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${cityCatalog?.formatCity(trip.originCityId, trip.originCity, languageCode) ?? trip.originCity} → '
                        '${cityCatalog?.formatCity(trip.destinationCityId, trip.destinationCity, languageCode) ?? trip.destinationCity}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 32),
                _DetailRow(
                  label: strings.origin,
                  value:
                      cityCatalog?.formatCity(
                        trip.originCityId,
                        trip.originCity,
                        languageCode,
                      ) ??
                      trip.originCity,
                ),
                _DetailRow(
                  label: strings.destination,
                  value:
                      cityCatalog?.formatCity(
                        trip.destinationCityId,
                        trip.destinationCity,
                        languageCode,
                      ) ??
                      trip.destinationCity,
                ),
                _DetailRow(label: strings.travelDate, value: date),
                _DetailRow(label: strings.available, value: '$capacity kg'),
                _DetailRow(
                  label: strings.luggageType,
                  value: trip.luggageType == 'CABIN'
                      ? strings.cabinLuggage
                      : strings.holdLuggage,
                ),
                Text(
                  strings.pricePerKg(price),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                if (user == null) ...[
                  GuestActionNotice(message: strings.guestBookingNotice),
                  const SizedBox(height: 8),
                ] else if (!verified) ...[
                  IdentityRequirementNotice(
                    message: strings.bookingIdentityNotice,
                  ),
                  const SizedBox(height: 8),
                ],
                ElevatedButton.icon(
                  key: const Key('request-booking'),
                  onPressed: user == null || verified
                      ? () => context.pushNamed(
                          'bookingRequest',
                          pathParameters: {'tripId': trip.id},
                        )
                      : null,
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: Text(strings.requestBooking),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    ),
  );
}

class _DetailFailure extends StatelessWidget {
  const _DetailFailure({required this.message, required this.onRetry});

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
