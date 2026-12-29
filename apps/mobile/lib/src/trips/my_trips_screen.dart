import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../bookings/booking.dart';
import '../bookings/bookings_repository.dart';
import '../bookings/my_bookings_screen.dart' show BookingCard;
import '../core/api_failure.dart';
import 'geo_city_catalog.dart';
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
  String? _pendingBookingId;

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

  Future<void> _performBookingAction(Booking booking, String action) async {
    final strings = AppLocalizations.of(context);
    String? refusalReason;
    if (action == 'reject' ||
        action == 'cancel' ||
        action == 'pickup' ||
        action == 'resend-code' ||
        action == 'refuse-inspection') {
      if (action == 'refuse-inspection') {
        refusalReason = await showDialog<String>(
          context: context,
          builder: (context) => _InspectionRefusalDialog(strings: strings),
        );
        if (refusalReason == null || !mounted) return;
      } else {
        final title = switch (action) {
          'reject' => strings.rejectBooking,
          'cancel' => strings.cancelBooking,
          'pickup' => strings.confirmPickup,
          _ => strings.sendNewDeliveryCode,
        };
        final message = switch (action) {
          'reject' => strings.rejectBookingConfirmation,
          'cancel' => strings.cancelBookingConfirmation,
          'pickup' => strings.confirmPickupAfterInspection,
          _ => strings.resendDeliveryCodeConfirmation,
        };
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(strings.keepBooking),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(title),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
      }
    }

    setState(() => _pendingBookingId = booking.id);
    try {
      final repository = ref.read(bookingsRepositoryProvider);
      switch (action) {
        case 'accept':
          await repository.accept(booking.id);
        case 'reject':
          await repository.reject(booking.id);
        case 'cancel':
          await repository.cancel(booking.id);
        case 'pickup':
          await repository.confirmPickup(booking.id);
        case 'resend-code':
          await repository.resendDeliveryCode(booking.id);
        case 'refuse-inspection':
          await repository.refuseAtInspection(booking.id, refusalReason!);
      }
      if (!mounted) return;
      _refresh();
      final message = switch (action) {
        'pickup' => strings.pickupConfirmed,
        'resend-code' => strings.deliveryCodeSent,
        'refuse-inspection' => strings.inspectionRefusalSaved,
        _ => strings.bookingUpdated,
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (mounted) {
        if (action == 'pickup') _refresh();
        final message =
            action == 'accept' && error is ApiFailure && error.statusCode == 403
            ? strings.acceptRequiresBothVerified
            : error is ApiFailure && error.statusCode == 409
            ? strings.bookingActionConflict
            : error is ApiFailure && error.statusCode == 429
            ? strings.deliveryActionLimitReached
            : error is ApiFailure && error.statusCode == 503
            ? strings.deliveryEmailFailed
            : strings.genericError;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _pendingBookingId = null);
    }
  }

  Future<void> _confirmDelivery(Booking booking, String code) async {
    final strings = AppLocalizations.of(context);
    setState(() => _pendingBookingId = booking.id);
    try {
      await ref
          .read(bookingsRepositoryProvider)
          .confirmDelivery(booking.id, code);
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.deliveryConfirmed)));
    } catch (error) {
      if (mounted) {
        final message = error is ApiFailure && error.statusCode == 400
            ? strings.deliveryCodeInvalid
            : error is ApiFailure && error.statusCode == 429
            ? strings.deliveryActionLimitReached
            : error is ApiFailure && error.statusCode == 409
            ? strings.bookingActionConflict
            : strings.genericError;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _pendingBookingId = null);
    }
  }

  Future<void> _openDispute(Booking booking, String reason) async {
    final strings = AppLocalizations.of(context);
    setState(() => _pendingBookingId = booking.id);
    try {
      await ref
          .read(bookingsRepositoryProvider)
          .openDispute(booking.id, reason);
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.disputeOpened)));
    } catch (error) {
      if (mounted) {
        final message = error is ApiFailure && error.statusCode == 409
            ? strings.bookingActionConflict
            : strings.genericError;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    } finally {
      if (mounted) setState(() => _pendingBookingId = null);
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
            icon: const Icon(Icons.add),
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
                        pendingRequestsCount: page.receivedBookings
                            .where(
                              (booking) =>
                                  booking.tripId == trip.id &&
                                  booking.status == 'REQUESTED',
                            )
                            .length,
                        onChanged: _refresh,
                      ),
                      const SizedBox(height: 12),
                    ],
                    for (final booking in page.receivedBookings) ...[
                      BookingCard(
                        booking: booking,
                        received: true,
                        roleLabel: strings.travelerRole,
                        showNewRequest: booking.status == 'REQUESTED',
                        currentUserVerified:
                            ref
                                .watch(authControllerProvider)
                                .value
                                ?.identityStatus ==
                            'VERIFIED',
                        actionPending: _pendingBookingId == booking.id,
                        onAction: (action) =>
                            _performBookingAction(booking, action),
                        onConfirmDelivery: (code) =>
                            _confirmDelivery(booking, code),
                        onOpenDispute: (reason) =>
                            _openDispute(booking, reason),
                      ),
                      const SizedBox(height: 12),
                    ],
                    for (final booking in page.sentBookings) ...[
                      BookingCard(
                        booking: booking,
                        received: false,
                        roleLabel: strings.senderRole,
                        currentUserVerified: true,
                        actionPending: _pendingBookingId == booking.id,
                        onAction: (action) =>
                            _performBookingAction(booking, action),
                        onConfirmDelivery: (code) =>
                            _confirmDelivery(booking, code),
                        onOpenDispute: (reason) =>
                            _openDispute(booking, reason),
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
  const _MyTripCard({
    required this.trip,
    required this.pendingRequestsCount,
    required this.onChanged,
  });

  final Trip trip;
  final int pendingRequestsCount;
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
                          ? strings.luggageOptionUnavailable
                          : strings.maxWeightSummary(weight(option.maxGrams))
                    : strings.remainingWeightSummary(
                        weight(option.remainingGrams),
                      );
                return '${luggageTypeLabel(option.luggageType)} · $capacity';
              })
              .toList(growable: false);

    return Card(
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
                Chip(label: Text(strings.travelerRole)),
                if (widget.pendingRequestsCount > 0)
                  Badge(
                    label: Text(
                      widget.pendingRequestsCount == 1
                          ? strings.newBookingRequest
                          : '${strings.newBookingRequest} (${widget.pendingRequestsCount})',
                    ),
                  ),
              ],
            ),
            Text(
              '${cityCatalog?.formatCity(trip.originCityId, trip.originCity, languageCode) ?? trip.originCity} → '
              '${cityCatalog?.formatCity(trip.destinationCityId, trip.destinationCity, languageCode) ?? trip.destinationCity}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(strings.tripDate(departure)),
            for (final summary in luggageCapacitySummaries) Text(summary),
            Text('${strings.tripStatus}: $status'),
            if (trip.instantBooking) Text(strings.instantBooking),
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
  const _TripsMessage({required this.message, this.debugDetails, this.action});

  final String message;
  final String? debugDetails;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (debugDetails != null) ...[
            const SizedBox(height: 8),
            SelectableText(
              debugDetails!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}

class _InspectionRefusalDialog extends StatefulWidget {
  const _InspectionRefusalDialog({required this.strings});

  final AppLocalizations strings;

  @override
  State<_InspectionRefusalDialog> createState() =>
      _InspectionRefusalDialogState();
}

class _InspectionRefusalDialogState extends State<_InspectionRefusalDialog> {
  final _controller = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.refuseAtInspection),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('inspection-refusal-reason'),
          controller: _controller,
          maxLength: 1_000,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: strings.refusalReason,
            alignLabelWithHint: true,
          ),
          validator: (value) => value == null || value.trim().isEmpty
              ? strings.requiredField
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.keepBooking),
        ),
        FilledButton(
          key: const Key('submit-inspection-refusal'),
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.pop(context, _controller.text.trim());
            }
          },
          child: Text(strings.refuseAtInspection),
        ),
      ],
    );
  }
}
