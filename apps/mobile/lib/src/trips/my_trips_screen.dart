import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_badge.dart';
import '../common/app_icons.dart';
import '../common/app_route_summary.dart';
import '../common/app_state_view.dart';
import '../common/app_statistics_card.dart';
import '../theme/spacing.dart';
import '../bookings/booking.dart';
import '../bookings/booking_luggage_display.dart';
import '../bookings/bookings_repository.dart';
import '../core/api_failure.dart';
import 'geo_city_catalog.dart';
import 'public_traveler_avatar.dart';
import 'public_traveler_summary.dart';
import 'trip.dart';
import 'trips_repository.dart';

class MyJourneysPage {
  const MyJourneysPage({
    required this.trips,
    required this.sentBookings,
    required this.receivedBookings,
    required this.summary,
  });

  final List<Trip> trips;
  final List<Booking> sentBookings;
  final List<Booking> receivedBookings;
  final MyTripsSummary summary;
}

Future<T> _logJourneyLoad<T>(String source, Future<T> request) async {
  try {
    return await request;
  } catch (error, stackTrace) {
    final reason = _journeyFailureDetails(error);
    debugPrint('Failed to load $source: $reason\n$stackTrace');
    Error.throwWithStackTrace(error, stackTrace);
  }
}

String _journeyFailureDetails(Object error) => switch (error) {
  ApiFailure(:final statusCode, :final dioType, :final responseMessage) => [
    if (statusCode != null) 'HTTP $statusCode',
    if (statusCode == null && dioType != null) 'network ${dioType.name}',
    ?responseMessage,
  ].join('; '),
  FormatException(:final message) => message,
  _ => '${error.runtimeType}: $error',
};

final myJourneysProvider = FutureProvider.autoDispose
    .family<MyJourneysPage, TripListFilter>((ref, filter) async {
      final stopwatch = Stopwatch()..start();
      debugPrint('Loading journeys for filter=${filter.apiValue}');

      try {
        final (tripPage, bookings) = await (
          _logJourneyLoad(
            'GET me/trips filter=${filter.apiValue}',
            ref.watch(myTripsProvider(filter).future),
          ),
          _logJourneyLoad(
            'GET me/bookings/sent+received',
            ref.watch(myBookingsProvider.future),
          ),
        ).wait;
        final now = DateTime.now();
        final sent = _filterBookings(bookings.sent, filter, now);
        final received = _filterBookings(bookings.received, filter, now);
        debugPrint(
          'Loaded journeys filter=${filter.apiValue} '
          'trips=${tripPage.trips.length} sent=${sent.length} '
          'received=${received.length} durationMs=${stopwatch.elapsedMilliseconds}',
        );
        return MyJourneysPage(
          trips: tripPage.trips,
          sentBookings: sent,
          receivedBookings: received,
          summary: tripPage.summary,
        );
      } catch (error, stackTrace) {
        final reason = switch (error) {
          ApiFailure(
            :final statusCode,
            :final dioType,
            :final responseMessage,
          ) =>
            [
              if (statusCode != null) 'HTTP $statusCode',
              if (statusCode == null && dioType != null)
                'network ${dioType.name}',
              ?responseMessage,
            ].join('; '),
          FormatException(:final message) => message,
          _ => '${error.runtimeType}: $error',
        };
        debugPrint(
          'Failed to load journeys filter=${filter.apiValue} '
          'after ${stopwatch.elapsedMilliseconds}ms: $reason\n$stackTrace',
        );
        rethrow;
      }
    }, retry: noAutomaticApiRetry);

List<Booking> _filterBookings(
  List<Booking> bookings,
  TripListFilter filter,
  DateTime now,
) {
  const cancelledStatuses = {
    'REJECTED',
    'EXPIRED',
    'CANCELLED',
    'REFUSED_AT_INSPECTION',
    'REFUNDED',
  };
  return bookings
      .where((booking) {
        final isCancelled = cancelledStatuses.contains(booking.status);
        if (filter == TripListFilter.cancelled) return isCancelled;
        if (isCancelled) return false;
        return filter == TripListFilter.upcoming
            ? !booking.trip.departureAt.isBefore(now)
            : booking.trip.departureAt.isBefore(now);
      })
      .toList(growable: false);
}

class MyTripsScreen extends ConsumerStatefulWidget {
  const MyTripsScreen({super.key});

  @override
  ConsumerState<MyTripsScreen> createState() => _MyTripsScreenState();
}

class _MyTripsScreenState extends ConsumerState<MyTripsScreen> {
  TripListFilter _filter = TripListFilter.upcoming;
  final Set<String> _markedResponseIds = {};

  Future<void> _markResponsesSeen(List<Booking> bookings) async {
    final ids = bookings
        .where(
          (booking) =>
              booking.status != 'REQUESTED' &&
              _markedResponseIds.add(booking.id),
        )
        .map((booking) => booking.id)
        .toList(growable: false);
    if (ids.isEmpty) return;

    try {
      await ref.read(bookingsRepositoryProvider).markSentResponsesSeen(ids);
      ref.invalidate(activitySummaryProvider);
    } catch (_) {
      _markedResponseIds.removeAll(ids);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).genericError)),
        );
      }
    }
  }

  void _refresh() {
    ref.invalidate(myJourneysProvider(_filter));
    ref.invalidate(myTripsProvider);
    ref.invalidate(myBookingsProvider);
    ref.invalidate(bookingsPageProvider);
    ref.invalidate(activitySummaryProvider);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    ref.listen(myJourneysProvider(_filter), (_, next) {
      if (next.hasValue) {
        unawaited(_markResponsesSeen(next.value!.sentBookings));
      }
    });
    final journeys = ref.watch(myJourneysProvider(_filter));

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.myTrips),
        actions: [
          IconButton(
            tooltip: strings.publishTrip,
            onPressed: () => context.go('/publish-trip'),
            icon: const Icon(AppIcons.add),
          ),
        ],
      ),
      body: Column(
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
            child: journeys.when(
              loading: () => Center(
                child: Semantics(
                  label: strings.loading,
                  child: const CircularProgressIndicator(),
                ),
              ),
              error: (error, _) => _TripsMessage(
                message: strings.genericError,
                debugDetails: kDebugMode ? _journeyFailureDetails(error) : null,
                action: TextButton(
                  onPressed: () {
                    ref.invalidate(myTripsProvider(_filter));
                    ref.invalidate(myBookingsProvider);
                    ref.invalidate(myJourneysProvider(_filter));
                  },
                  child: Text(strings.retry),
                ),
              ),
              data: (page) => RefreshIndicator(
                onRefresh: () async {
                  ref.invalidate(myTripsProvider(_filter));
                  ref.invalidate(myBookingsProvider);
                  ref.invalidate(myJourneysProvider(_filter));
                },
                child: ListView(
                  key: const Key('my-trips-list'),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  children: [
                    _TripsSummary(summary: page.summary),
                    const SizedBox(height: 16),
                    if (page.trips.isEmpty &&
                        page.sentBookings.isEmpty &&
                        page.receivedBookings.isEmpty)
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
                      ),
                    for (final trip in page.trips) ...[
                      _MyTripCard(
                        trip: trip,
                        bookings: page.receivedBookings
                            .where((booking) => booking.tripId == trip.id)
                            .toList(growable: false),
                        isUpcoming: _filter == TripListFilter.upcoming,
                        onChanged: _refresh,
                      ),
                      const SizedBox(height: 12),
                    ],
                    for (final booking in page.sentBookings) ...[
                      _BookingJourneyCard(
                        booking: booking,
                        onChanged: _refresh,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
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

    return AppStatisticsCard(
      items: [
        AppStatistic(
          icon: AppIcons.wallet,
          label: strings.estimatedEarnings,
          value: earnings,
        ),
        AppStatistic(
          icon: AppIcons.plane,
          label: strings.tripsTotal,
          value: NumberFormat.decimalPattern(locale).format(summary.totalTrips),
        ),
      ],
    );
  }
}

class _MyTripCard extends ConsumerWidget {
  const _MyTripCard({
    required this.trip,
    required this.bookings,
    required this.isUpcoming,
    required this.onChanged,
  });

  final Trip trip;
  final List<Booking> bookings;
  final bool isUpcoming;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final trip = this.trip;
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
    final languageCode = Localizations.localeOf(context).languageCode;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final localDeparture = trip.departureLocalAt;
    final departureDate = localDeparture ?? trip.departureAt.toLocal();
    final departureTitle = _tripDateTitle(departureDate, locale);
    final pendingRequestsCount = bookings
        .where((booking) => booking.status == 'REQUESTED')
        .length;
    final bookers = <String, PublicTraveler>{};
    for (final booking in bookings) {
      final sender = booking.sender;
      if (sender != null) bookers.putIfAbsent(sender.id, () => sender);
    }
    final status = switch (trip.status) {
      'PUBLISHED' => strings.tripStatusPublished,
      'CANCELLED' => strings.tripStatusCancelled,
      'COMPLETED' => strings.tripStatusCompleted,
      'PAUSED' => strings.tripStatusPaused,
      _ => strings.tripStatusDraft,
    };
    String weight(int? grams) => ((grams ?? 0) / 1000).toStringAsFixed(1);
    String luggageTypeLabel(String type) => switch (type) {
      'HOLD' => strings.holdLuggage,
      'CABIN' => strings.cabinLuggage,
      'BACKPACK' => strings.backpackLuggage,
      _ => type,
    };
    final luggageCapacitySummaries = trip.luggageOptions.isEmpty
        ? [strings.remainingCapacity(weight(trip.remainingGrams))]
        : trip.luggageOptions
              .map((option) {
                final capacity = option.pricingMode == 'FULL'
                    ? option.isBooked
                          ? strings.luggageOptionReserved
                          : strings.maxWeightSummary(weight(option.maxGrams))
                    : strings.remainingWeightSummary(
                        weight(option.remainingGrams),
                      );
                return '${luggageTypeLabel(option.luggageType)} · $capacity';
              })
              .toList(growable: false);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('my-trip-card-${trip.id}'),
        onTap: () async {
          await context.pushNamed<void>(
            'journeyDetail',
            pathParameters: {'tripId': trip.id},
          );
          onChanged();
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  AppBadge(label: Text(strings.travelerRole)),
                  if (pendingRequestsCount > 0)
                    AppBadge(
                      label: Text(
                        pendingRequestsCount == 1
                            ? strings.newBookingRequest
                            : '${strings.newBookingRequest} ($pendingRequestsCount)',
                      ),
                      tone: AppBadgeTone.newItem,
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                departureTitle,
                key: Key('my-trip-date-${trip.id}'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.sm),
              AppRouteSummary(
                departureTime: localDeparture == null
                    ? strings.notSpecified
                    : DateFormat.Hm(locale).format(localDeparture),
                origin:
                    cityCatalog?.formatCity(
                      trip.originCityId,
                      trip.originCity,
                      languageCode,
                    ) ??
                    trip.originCity,
                arrivalTime: trip.arrivalLocalAt == null
                    ? null
                    : DateFormat.Hm(locale).format(trip.arrivalLocalAt!),
                destination:
                    cityCatalog?.formatCity(
                      trip.destinationCityId,
                      trip.destinationCity,
                      languageCode,
                    ) ??
                    trip.destinationCity,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final summary in luggageCapacitySummaries) ...[
                Text(summary),
                const SizedBox(height: AppSpacing.xs),
              ],
              if (!isUpcoming) ...[
                const SizedBox(height: AppSpacing.xs),
                AppBadge(
                  label: Text('${strings.tripStatus}: $status'),
                  tone: _tripBadgeTone(trip.status),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              if (bookings.isEmpty)
                Text(strings.noLuggageReserved)
              else if (bookers.isEmpty)
                Text(strings.luggageReserved)
              else
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final booker in bookers.values)
                      Semantics(
                        label:
                            booker.firstName ?? strings.travelerNameUnavailable,
                        child: PublicTravelerAvatar(
                          key: Key('my-trip-booker-${booker.id}'),
                          travelerId: booker.id,
                          firstName: booker.firstName,
                          radius: 18,
                          photoAvailable: booker.profilePhotoAvailable,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _tripDateTitle(DateTime date, String locale) {
    String capitalize(String value) => value.isEmpty
        ? value
        : '${value[0].toUpperCase()}${value.substring(1)}';

    final weekday = capitalize(DateFormat('EEE', locale).format(date));
    final day = DateFormat('dd', locale).format(date);
    final month = capitalize(DateFormat('MMM', locale).format(date));
    final year = DateFormat('yyyy', locale).format(date);
    return '$weekday $day $month $year';
  }
}

class _BookingJourneyCard extends ConsumerWidget {
  const _BookingJourneyCard({required this.booking, required this.onChanged});

  final Booking booking;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final catalog = ref.watch(geoCityCatalogProvider).value;
    final languageCode = Localizations.localeOf(context).languageCode;
    final date = DateFormat.yMMMd(locale)
        .format(booking.trip.departureAt.toLocal());
    final currency = NumberFormat.currency(locale: locale, symbol: '€');
    final declaredValue = currency.format(booking.declaredValueCents / 100);
    final price = currency.format((booking.totalAmountCents ?? 0) / 100);
    final status = switch (booking.status) {
      'REQUESTED' => strings.bookingStatusRequested,
      'ACCEPTED' => strings.bookingStatusAccepted,
      'REFUSED_AT_INSPECTION' => strings.bookingStatusRefusedAtInspection,
      'PAID' => strings.bookingStatusPaid,
      'PICKED_UP' => strings.bookingStatusPickedUp,
      'DELIVERED' => strings.bookingStatusDelivered,
      'TRANSFERRED' => strings.bookingStatusTransferred,
      'CLOSED' => strings.bookingStatusClosed,
      'REJECTED' => strings.bookingStatusRejected,
      'EXPIRED' => strings.bookingStatusExpired,
      'CANCELLED' => strings.bookingStatusCancelled,
      'DISPUTED' => strings.bookingStatusDisputed,
      'REFUNDED' => strings.bookingStatusRefunded,
      _ => booking.status,
    };
    final origin =
        catalog?.formatCity(
          booking.trip.originCityId,
          booking.trip.originCity,
          languageCode,
        ) ??
        booking.trip.originCity;
    final destination =
        catalog?.formatCity(
          booking.trip.destinationCityId,
          booking.trip.destinationCity,
          languageCode,
        ) ??
        booking.trip.destinationCity;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppBadge(label: Text(strings.senderRole)),
            const SizedBox(height: AppSpacing.md),
            if (booking.trip.traveler case final traveler?) ...[
              PublicTravelerSummary(traveler: traveler),
              const SizedBox(height: 8),
            ],
            AppRouteSummary(
              departureTime: DateFormat.Hm(locale)
                  .format(booking.trip.departureAt.toLocal()),
              origin: origin,
              arrivalTime: null,
              destination: destination,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(strings.tripDate(date)),
            const SizedBox(height: AppSpacing.xs),
            Text(
              strings.bookingSummary(
                bookingLuggageSummary(booking, strings, locale),
                declaredValue,
              ),
            ),
            if (booking.totalAmountCents != null)
              Text('${strings.bookingTotalPrice}: $price'),
            AppBadge(
              label: Text('${strings.bookingStatus}: $status'),
              tone: _journeyBookingBadgeTone(booking.status),
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(
                key: Key('booking-journey-more-${booking.id}'),
                onPressed: () async {
                  await context.pushNamed<void>(
                    'journeyDetail',
                    pathParameters: {'tripId': booking.tripId},
                    queryParameters: {'bookingId': booking.id},
                  );
                  onChanged();
                },
                child: Text(strings.viewMore),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TripsMessage extends StatelessWidget {
  const _TripsMessage({required this.message, this.debugDetails, this.action});

  final String message;
  final String? debugDetails;
  final Widget? action;

  @override
  Widget build(BuildContext context) => AppStateView(
    icon: debugDetails == null ? AppIcons.luggage : AppIcons.error,
    message: message,
    details: debugDetails == null
        ? null
        : SelectableText(
            debugDetails!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
    action: action,
  );
}

AppBadgeTone _tripBadgeTone(String status) => switch (status) {
  'PUBLISHED' => AppBadgeTone.success,
  'PAUSED' => AppBadgeTone.warning,
  'CANCELLED' => AppBadgeTone.error,
  _ => AppBadgeTone.neutral,
};

AppBadgeTone _journeyBookingBadgeTone(String status) => switch (status) {
  'REQUESTED' => AppBadgeTone.warning,
  'ACCEPTED' || 'PAID' || 'PICKED_UP' => AppBadgeTone.success,
  'REJECTED' || 'CANCELLED' || 'REFUSED_AT_INSPECTION' => AppBadgeTone.error,
  _ => AppBadgeTone.neutral,
};
