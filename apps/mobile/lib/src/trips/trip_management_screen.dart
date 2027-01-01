import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../auth/auth_controller.dart';
import '../common/app_badge.dart';
import '../common/app_route_summary.dart';
import '../common/app_state_view.dart';
import '../bookings/booking.dart';
import '../bookings/bookings_repository.dart';
import '../bookings/my_bookings_screen.dart' show BookingCard;
import '../core/api_failure.dart';
import '../theme/colors.dart';
import 'geo_city_catalog.dart';
import 'trip.dart';
import 'trips_repository.dart';
import '../theme/spacing.dart';

class TripManagementScreen extends ConsumerStatefulWidget {
  const TripManagementScreen({required this.tripId, this.bookingId, super.key});

  final String tripId;
  final String? bookingId;

  @override
  ConsumerState<TripManagementScreen> createState() =>
      _TripManagementScreenState();
}

class _TripManagementScreenState extends ConsumerState<TripManagementScreen> {
  static const _activeBookingStatuses = {
    'REQUESTED',
    'ACCEPTED',
    'PAID',
    'PICKED_UP',
    'DELIVERED',
    'TRANSFERRED',
    'CLOSED',
    'DISPUTED',
  };
  static const _pickedUpStatuses = {
    'PICKED_UP',
    'DELIVERED',
    'TRANSFERRED',
    'CLOSED',
    'DISPUTED',
  };

  String? _pendingBookingId;
  bool _cancellingTrip = false;

  void _refresh() {
    ref.invalidate(myTripDetailProvider(widget.tripId));
    ref.invalidate(myTripsProvider);
    ref.invalidate(myBookingsProvider);
    ref.invalidate(bookingDetailProvider);
    ref.invalidate(activitySummaryProvider);
  }

  Future<void> _performBookingAction(Booking booking, String action) async {
    final strings = AppLocalizations.of(context);
    String? refusalReason;
    if (action == 'refuse-inspection') {
      refusalReason = await _askRefusalReason();
      if (refusalReason == null || !mounted) return;
    } else if (action == 'cancel' || action == 'reject') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            action == 'reject' ? strings.rejectBooking : strings.cancelBooking,
          ),
          content: Text(
            action == 'reject'
                ? strings.rejectBookingConfirmation
                : strings.cancelBookingConfirmation,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.keepBooking),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                action == 'reject'
                    ? strings.rejectBooking
                    : strings.cancelBooking,
              ),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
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

  Future<String?> _askRefusalReason() {
    final strings = AppLocalizations.of(context);
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.refuseAtInspection),
        content: TextField(
          controller: controller,
          maxLength: 1_000,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(labelText: strings.refusalReason),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () {
              final reason = controller.text.trim();
              if (reason.isNotEmpty) Navigator.pop(context, reason);
            },
            child: Text(strings.confirm),
          ),
        ],
      ),
    ).whenComplete(controller.dispose);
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiFailure && error.statusCode == 409
                  ? strings.bookingActionConflict
                  : strings.genericError,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _pendingBookingId = null);
    }
  }

  Future<void> _cancelTrip(Trip trip, List<Booking> bookings) async {
    final strings = AppLocalizations.of(context);
    final concernedPeople = bookings
        .where(
          (booking) =>
              booking.status == 'REQUESTED' ||
              booking.status == 'ACCEPTED' ||
              booking.status == 'PAID',
        )
        .map((booking) => booking.sender?.id ?? booking.id)
        .toSet()
        .length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.cancelTrip),
        content: Text(strings.tripCancellationPeople(concernedPeople)),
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

    setState(() => _cancellingTrip = true);
    try {
      final result = await ref.read(tripsRepositoryProvider).cancel(trip.id);
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.tripCancelledPeople(result.affectedPeople)),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ApiFailure && error.statusCode == 409
                  ? strings.tripCannotCancelPickedUp
                  : strings.genericError,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cancellingTrip = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookingId = widget.bookingId;
    if (bookingId != null) {
      final booking = ref.watch(bookingDetailProvider(bookingId));
      return Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).tripDetails)),
        body: booking.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ManagementError(
            onRetry: () => ref.invalidate(bookingDetailProvider(bookingId)),
          ),
          data: (value) {
            final strings = AppLocalizations.of(context);
            final user = ref.watch(authControllerProvider).value;
            final received = value.trip.traveler?.id == user?.id;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                BookingCard(
                  booking: value,
                  received: received,
                  currentUserVerified: user?.identityStatus == 'VERIFIED',
                  actionPending: _pendingBookingId == value.id,
                  cancelLabel: received
                      ? strings.cancelBooking
                      : strings.cancel,
                  cancelAtBottom: !received,
                  onAction: (action) => _performBookingAction(value, action),
                  onConfirmDelivery: (code) => _confirmDelivery(value, code),
                  onOpenDispute: (reason) => _openDispute(value, reason),
                ),
              ],
            );
          },
        ),
      );
    }

    final trip = ref.watch(myTripDetailProvider(widget.tripId));
    final bookings = ref.watch(myBookingsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).tripDetails)),
      body: trip.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ManagementError(
          onRetry: () => ref.invalidate(myTripDetailProvider(widget.tripId)),
        ),
        data: (value) => bookings.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _ManagementError(
            onRetry: () => ref.invalidate(myBookingsProvider),
          ),
          data: (page) {
            final tripBookings = page.received
                .where((booking) => booking.tripId == value.id)
                .toList(growable: false);
            final hasActiveBookings = tripBookings.any(
              (booking) => _activeBookingStatuses.contains(booking.status),
            );
            final hasPickedUpParcel = tripBookings.any(
              (booking) => _pickedUpStatuses.contains(booking.status),
            );
            return _TravelerTripPage(
              trip: value,
              bookings: tripBookings,
              hasActiveBookings: hasActiveBookings,
              hasPickedUpParcel: hasPickedUpParcel,
              cancellationPending: _cancellingTrip,
              onCancel: () => _cancelTrip(value, tripBookings),
              onEdit: () async {
                await context.pushNamed(
                  'editTrip',
                  pathParameters: {'tripId': value.id},
                );
                if (mounted) _refresh();
              },
              onBookingAction: _performBookingAction,
              onConfirmDelivery: _confirmDelivery,
              onOpenDispute: _openDispute,
              pendingBookingId: _pendingBookingId,
            );
          },
        ),
      ),
    );
  }
}

class _TravelerTripPage extends ConsumerWidget {
  const _TravelerTripPage({
    required this.trip,
    required this.bookings,
    required this.hasActiveBookings,
    required this.hasPickedUpParcel,
    required this.cancellationPending,
    required this.onCancel,
    required this.onEdit,
    required this.onBookingAction,
    required this.onConfirmDelivery,
    required this.onOpenDispute,
    required this.pendingBookingId,
  });

  final Trip trip;
  final List<Booking> bookings;
  final bool hasActiveBookings;
  final bool hasPickedUpParcel;
  final bool cancellationPending;
  final VoidCallback onCancel;
  final VoidCallback onEdit;
  final Future<void> Function(Booking, String) onBookingAction;
  final void Function(Booking, String) onConfirmDelivery;
  final void Function(Booking, String) onOpenDispute;
  final String? pendingBookingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final languageCode = Localizations.localeOf(context).languageCode;
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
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
    final timeFormat = DateFormat.Hm(locale);
    final dateFormat = DateFormat.yMMMd(locale);
    final status = switch (trip.status) {
      'DRAFT' => strings.tripStatusDraft,
      'PUBLISHED' => strings.tripStatusPublished,
      'CANCELLED' => strings.tripStatusCancelled,
      'COMPLETED' => strings.tripStatusCompleted,
      'PAUSED' => strings.tripStatusPaused,
      _ => strings.tripStatusUnknown,
    };
    final isPast = trip.departureAt.isBefore(DateTime.now());
    final canManageTrip = !isPast && trip.status != 'CANCELLED';
    final canCancel = trip.status == 'PUBLISHED' && !hasPickedUpParcel;

    return Scaffold(
      bottomNavigationBar: canManageTrip
          ? SafeArea(
              top: false,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.background,
                  boxShadow: [AppShadows.floating],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          key: const Key('edit-trip'),
                          onPressed: trip.status == 'PUBLISHED' ? onEdit : null,
                          child: Text(strings.editTrip),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          key: const Key('cancel-trip'),
                          onPressed: !canCancel || cancellationPending
                              ? null
                              : onCancel,
                          child: cancellationPending
                              ? const CircularProgressIndicator()
                              : Text(strings.cancelTrip),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _TripInfoRow(
                    label: strings.travelDate,
                    value: trip.departureLocalAt == null
                        ? strings.notSpecified
                        : dateFormat.format(trip.departureLocalAt!),
                  ),
                  AppRouteSummary(
                    departureTime: _time(
                      trip.departureLocalAt,
                      timeFormat,
                      strings,
                    ),
                    origin: origin,
                    arrivalTime: trip.arrivalLocalAt == null
                        ? null
                        : _time(trip.arrivalLocalAt, timeFormat, strings),
                    destination: destination,
                  ),
                  _TripInfoRow(
                    label: strings.flightNumberLabel,
                    value: trip.flightNumber ?? strings.notSpecified,
                  ),
                  if (trip.status != 'PUBLISHED')
                    AppBadge(label: Text('${strings.tripStatus}: $status')),
                  _TripInfoRow(
                    label: strings.instantBooking,
                    value: trip.instantBooking
                        ? strings.enabled
                        : strings.disabled,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.luggageType,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  for (final option in trip.luggageOptions)
                    _TripInfoRow(
                      label: _luggageTypeLabel(strings, option.luggageType),
                      value: _optionSummary(option, strings, locale),
                    ),
                ],
              ),
            ),
          ),
          if (canManageTrip && hasPickedUpParcel) ...[
            const SizedBox(height: 12),
            Text(strings.tripCannotCancelPickedUp),
          ],
          if (canManageTrip && hasActiveBookings) ...[
            const SizedBox(height: 12),
            Text(strings.tripLockedFieldsExplanation),
          ],
          if (bookings.isEmpty) ...[
            const SizedBox(height: 20),
            Text(strings.noLuggageReserved),
          ] else ...[
            const SizedBox(height: 20),
            Text(
              strings.tripRequestsAndBookings,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            for (final booking in bookings) ...[
              BookingCard(
                booking: booking,
                received: true,
                showNewRequest: booking.status == 'REQUESTED',
                showTripContext: false,
                currentUserVerified:
                    ref.watch(authControllerProvider).value?.identityStatus ==
                    'VERIFIED',
                actionPending: pendingBookingId == booking.id,
                onAction: (action) => onBookingAction(booking, action),
                onConfirmDelivery: (code) => onConfirmDelivery(booking, code),
                onOpenDispute: (reason) => onOpenDispute(booking, reason),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
    );
  }

  static String _time(
    DateTime? dateTime,
    DateFormat format,
    AppLocalizations strings,
  ) => dateTime == null ? strings.notSpecified : format.format(dateTime);

  static String _optionSummary(
    TripLuggageOption option,
    AppLocalizations strings,
    String locale,
  ) {
    final currency = NumberFormat.currency(locale: locale, symbol: '€');
    if (option.pricingMode == 'FULL') {
      final max = NumberFormat.decimalPattern(locale)
          .format((option.maxGrams ?? 0) / 1_000);
      final price = currency.format((option.pricePerBagCents ?? 0) / 100);
      return '${strings.completeLabel} · ${strings.maxWeightSummary(max)} · $price · '
          '${option.isBooked ? strings.luggageOptionReserved : strings.luggageOptionAvailable}';
    }
    final remaining = NumberFormat.decimalPattern(locale)
        .format((option.remainingGrams ?? 0) / 1_000);
    final price = currency.format((option.pricePerKgCents ?? 0) / 100);
    return '${strings.remainingWeightSummary(remaining)} · $price / ${strings.kilogramsUnit}';
  }

  static String _luggageTypeLabel(AppLocalizations strings, String type) =>
      switch (type) {
        'HOLD' => strings.holdLuggage,
        'CABIN' => strings.cabinLuggage,
        'BACKPACK' => strings.backpackLuggage,
        _ => type,
      };
}

class _TripInfoRow extends StatelessWidget {
  const _TripInfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

class _ManagementError extends StatelessWidget {
  const _ManagementError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AppStateView(
      icon: AppIcons.error,
      message: strings.genericError,
      action: TextButton(onPressed: onRetry, child: Text(strings.retry)),
    );
  }
}
