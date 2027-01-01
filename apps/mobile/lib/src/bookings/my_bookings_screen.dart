import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../common/app_badge.dart';
import '../common/app_icons.dart';
import '../common/app_route_summary.dart';
import '../theme/spacing.dart';
import '../trips/public_traveler_summary.dart';
import 'booking_luggage_display.dart';
import '../common/identity_requirement_notice.dart';
import '../core/api_failure.dart';
import 'booking.dart';
import 'bookings_repository.dart';
import '../trips/geo_city_catalog.dart';
import '../trips/public_traveler_avatar.dart';
import '../trips/trips_repository.dart';

class MyBookingsScreen extends StatelessWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Material(
            color: Theme.of(context).colorScheme.surface,
            child: TabBar(
              tabs: [
                Tab(text: strings.sentBookings),
                Tab(text: strings.receivedBookings),
              ],
            ),
          ),
          const Expanded(
            child: TabBarView(
              children: [
                _BookingsListTab(received: false),
                _BookingsListTab(received: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingsListTab extends ConsumerStatefulWidget {
  const _BookingsListTab({required this.received});

  final bool received;

  @override
  ConsumerState<_BookingsListTab> createState() => _BookingsListTabState();
}

class _BookingsListTabState extends ConsumerState<_BookingsListTab> {
  final List<Booking> _additionalBookings = [];
  bool _loadingMore = false;
  String? _pendingBookingId;
  int _nextPage = 2;

  Future<void> _loadMore(BookingPage firstPage) async {
    if (_loadingMore || !firstPage.hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final next = await ref.read(
        bookingsPageProvider(
          BookingPageKey(received: widget.received, page: _nextPage),
        ).future,
      );
      if (mounted) {
        setState(() {
          _additionalBookings.addAll(next.bookings);
          _nextPage = next.page + 1;
        });
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).genericError)),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _performAction(Booking booking, String action) async {
    final strings = AppLocalizations.of(context);
    if (action == 'reject' ||
        action == 'cancel' ||
        action == 'pickup' ||
        action == 'resend-code') {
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
      }
      if (!mounted) return;
      _refreshAfterBookingChange();
      final message = switch (action) {
        'pickup' => strings.pickupConfirmed,
        'resend-code' => strings.deliveryCodeSent,
        _ => strings.bookingUpdated,
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      if (mounted) {
        if (action == 'pickup') _refreshAfterBookingChange();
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
      _refreshAfterBookingChange();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.deliveryConfirmed)));
    } catch (error) {
      if (mounted) {
        ref.invalidate(bookingsPageProvider);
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
      _refreshAfterBookingChange();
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

  void _refreshAfterBookingChange() {
    setState(() {
      _additionalBookings.clear();
      _nextPage = 2;
    });
    ref.invalidate(bookingsPageProvider);
    ref.invalidate(myBookingsProvider);
    ref.invalidate(myTripsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final verified =
        ref.watch(authControllerProvider).value?.identityStatus == 'VERIFIED';
    final firstPage = ref.watch(
      bookingsPageProvider(BookingPageKey(received: widget.received, page: 1)),
    );

    return firstPage.when(
      loading: () => Center(
        child: Semantics(
          label: strings.loading,
          child: const CircularProgressIndicator(),
        ),
      ),
      error: (_, _) => Center(
        child: TextButton(
          onPressed: () => ref.invalidate(
            bookingsPageProvider(
              BookingPageKey(received: widget.received, page: 1),
            ),
          ),
          child: Text(strings.retry),
        ),
      ),
      data: (page) {
        final bookings = [...page.bookings, ..._additionalBookings];
        if (bookings.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                widget.received
                    ? strings.noReceivedBookings
                    : strings.noSentBookings,
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        final hasMore = _additionalBookings.isEmpty
            ? page.hasMore
            : _nextPage - 1 < page.totalPages;
        return RefreshIndicator(
          onRefresh: () async {
            setState(() {
              _additionalBookings.clear();
              _nextPage = 2;
            });
            ref.invalidate(
              bookingsPageProvider(
                BookingPageKey(received: widget.received, page: 1),
              ),
            );
          },
          child: ListView.separated(
            key: Key(
              widget.received ? 'received-bookings-list' : 'sent-bookings-list',
            ),
            padding: const EdgeInsets.all(16),
            itemCount: bookings.length + (hasMore ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              if (index == bookings.length) {
                return Center(
                  child: TextButton(
                    onPressed: _loadingMore ? null : () => _loadMore(page),
                    child: _loadingMore
                        ? const CircularProgressIndicator()
                        : Text(strings.loadMoreBookings),
                  ),
                );
              }
              final booking = bookings[index];
              return BookingCard(
                booking: booking,
                received: widget.received,
                roleLabel: widget.received
                    ? strings.travelerRole
                    : strings.senderRole,
                showNewRequest:
                    widget.received && booking.status == 'REQUESTED',
                currentUserVerified: verified,
                actionPending: _pendingBookingId == booking.id,
                onAction: (action) => _performAction(booking, action),
                onConfirmDelivery: (code) => _confirmDelivery(booking, code),
                onOpenDispute: (reason) => _openDispute(booking, reason),
              );
            },
          ),
        );
      },
    );
  }
}

class BookingCard extends ConsumerWidget {
  const BookingCard({
    super.key,
    required this.booking,
    required this.received,
    required this.currentUserVerified,
    required this.actionPending,
    required this.onAction,
    required this.onConfirmDelivery,
    required this.onOpenDispute,
    this.roleLabel,
    this.showNewRequest = false,
    this.showTripContext = true,
    this.cancelLabel,
    this.cancelAtBottom = false,
    this.showDisputeAction = true,
  });

  final Booking booking;
  final bool received;
  final bool currentUserVerified;
  final bool actionPending;
  final ValueChanged<String> onAction;
  final ValueChanged<String> onConfirmDelivery;
  final ValueChanged<String> onOpenDispute;
  final String? roleLabel;
  final bool showNewRequest;
  final bool showTripContext;
  final String? cancelLabel;
  final bool cancelAtBottom;
  final bool showDisputeAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
    final languageCode = Localizations.localeOf(context).languageCode;
    final amount = NumberFormat.currency(
      locale: locale,
      symbol: '€',
    ).format(booking.declaredValueCents / 100);
    final currency = NumberFormat.currency(locale: locale, symbol: '€');
    final travelerPayoutCents =
        booking.transportAmountCents ??
        (booking.totalAmountCents != null && booking.serviceFeeCents != null
            ? booking.totalAmountCents! - booking.serviceFeeCents!
            : null);
    final status = _statusLabel(strings, booking.status);
    final canDecide = received && booking.status == 'REQUESTED';
    final canPickup = received && booking.status == 'ACCEPTED';
    final canRefuseInspection = received && booking.status == 'ACCEPTED';
    final canCancel =
        booking.status == 'REQUESTED' || booking.status == 'ACCEPTED';
    final canOpenDispute = showDisputeAction && booking.status == 'PICKED_UP';
    final attemptsRemaining = booking.delivery?.attemptsRemaining ?? 15;
    final sendsRemaining = booking.delivery?.sendsRemaining ?? 10;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (roleLabel != null || showNewRequest)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (roleLabel case final label?) AppBadge(label: Text(label)),
                  if (showNewRequest)
                    AppBadge(
                      label: Text(strings.newBookingRequest),
                      tone: AppBadgeTone.newItem,
                    ),
                ],
              ),
            const SizedBox(height: 8),
            if (showTripContext) ...[
              AppRouteSummary(
                departureTime: DateFormat.Hm(locale)
                    .format(booking.trip.departureAt.toLocal()),
                origin:
                    cityCatalog?.formatCity(
                      booking.trip.originCityId,
                      booking.trip.originCity,
                      languageCode,
                    ) ??
                    booking.trip.originCity,
                arrivalTime: null,
                destination:
                    cityCatalog?.formatCity(
                      booking.trip.destinationCityId,
                      booking.trip.destinationCity,
                      languageCode,
                    ) ??
                    booking.trip.destinationCity,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                strings.tripDate(
                  DateFormat.yMMMd(locale)
                      .format(booking.trip.departureAt.toLocal()),
                ),
              ),
            ],
            if (received)
              Text(
                travelerPayoutCents == null
                    ? strings.notSpecified
                    : currency.format(travelerPayoutCents / 100),
                key: Key('booking-traveler-payout-${booking.id}'),
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              )
            else
              Text(
                strings.bookingSummary(
                  bookingLuggageSummary(booking, strings, locale),
                  amount,
                ),
              ),
            if (received)
              for (final luggage in bookingLuggageDescriptions(
                booking,
                strings,
                locale,
              ))
                Text(luggage),
            AppBadge(
              label: Text('${strings.bookingStatus}: $status'),
              tone: _bookingBadgeTone(booking.status),
            ),
            if (!received && booking.totalAmountCents != null)
              Text(
                '${strings.bookingTotalPrice}: ${currency.format(booking.totalAmountCents! / 100)}',
              ),
            if (booking.inspectionRefusalReason != null)
              Text(
                '${strings.refusalReason}: '
                '${booking.inspectionRefusalReason}',
              ),
            const Divider(height: 24),
            for (final item in booking.items)
              Text(
                '${item.description} · ${_categoryLabel(strings, item.category)} '
                '· ${NumberFormat.currency(locale: locale, symbol: '€').format(item.declaredValueCents / 100)}',
              ),
            if (canPickup && booking.recipient?.email == null) ...[
              const SizedBox(height: 12),
              Text(strings.pickupRequiresRecipientEmail),
            ],
            if (received && booking.status == 'PICKED_UP') ...[
              const SizedBox(height: 12),
              _DeliveryCodeControls(
                booking: booking,
                attemptsRemaining: attemptsRemaining,
                sendsRemaining: sendsRemaining,
                actionPending: actionPending,
                onConfirmDelivery: onConfirmDelivery,
                onResendCode: () => onAction('resend-code'),
              ),
            ],
            if (canDecide && !currentUserVerified) ...[
              const SizedBox(height: 12),
              IdentityRequirementNotice(
                message: strings.acceptRequiresBothVerified,
              ),
            ],
            if (canDecide ||
                (canCancel && !cancelAtBottom) ||
                canPickup ||
                canRefuseInspection ||
                canOpenDispute ||
                booking.status == 'DELIVERED') ...[
              const SizedBox(height: 12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                children: [
                  if (canDecide)
                    FilledButton(
                      key: Key('accept-booking-${booking.id}'),
                      onPressed: !currentUserVerified || actionPending
                          ? null
                          : () => onAction('accept'),
                      child: actionPending
                          ? const CircularProgressIndicator()
                          : Text(strings.acceptBooking),
                    ),
                  if (canDecide)
                    OutlinedButton(
                      key: Key('reject-booking-${booking.id}'),
                      onPressed: actionPending
                          ? null
                          : () => onAction('reject'),
                      child: Text(strings.rejectBooking),
                    ),
                  if (canPickup)
                    FilledButton(
                      key: Key('pickup-booking-${booking.id}'),
                      onPressed:
                          booking.recipient?.email == null || actionPending
                          ? null
                          : () => onAction('pickup'),
                      child: actionPending
                          ? const CircularProgressIndicator()
                          : Text(strings.confirmPickup),
                    ),
                  if (canRefuseInspection)
                    OutlinedButton(
                      key: Key('refuse-inspection-booking-${booking.id}'),
                      onPressed: actionPending
                          ? null
                          : () => onAction('refuse-inspection'),
                      child: Text(strings.refuseAtInspection),
                    ),
                  if (canCancel && !cancelAtBottom)
                    OutlinedButton(
                      key: Key('cancel-booking-${booking.id}'),
                      onPressed: actionPending
                          ? null
                          : () => onAction('cancel'),
                      child: Text(cancelLabel ?? strings.cancelBooking),
                    ),
                  if (canOpenDispute)
                    OutlinedButton(
                      key: Key('open-dispute-${booking.id}'),
                      onPressed: actionPending
                          ? null
                          : () => _showDisputeDialog(context, strings),
                      child: Text(strings.openDispute),
                    ),
                  if (booking.status == 'DELIVERED')
                    OutlinedButton.icon(
                      key: Key('review-booking-${booking.id}'),
                      onPressed: () => context.pushNamed(
                        'writeReview',
                        pathParameters: {'bookingId': booking.id},
                      ),
                      icon: const Icon(AppIcons.star),
                      label: Text(strings.reviewBooking),
                    ),
                ],
              ),
            ],
            if (booking.recipient case final recipient?) ...[
              const Divider(height: 24),
              Text(
                strings.recipient,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(recipient.name),
              if (recipient.email != null) Text(recipient.email!),
              if (recipient.phone != null) Text(recipient.phone!),
            ],
            if (!received)
              if (booking.trip.traveler case final traveler?) ...[
                const Divider(height: 24),
                PublicTravelerSummary(traveler: traveler),
              ],
            if (received)
              if (booking.sender case final sender?) ...[
                const Divider(height: 24),
                InkWell(
                  key: Key('booking-sender-profile-${booking.id}'),
                  onTap: () => context.pushNamed(
                    'publicTraveler',
                    pathParameters: {'travelerId': sender.id},
                  ),
                  child: Row(
                    children: [
                      PublicTravelerAvatar(
                        travelerId: sender.id,
                        firstName: sender.firstName,
                        radius: AppSpacing.avatarStandardRadius,
                        photoAvailable: sender.profilePhotoAvailable,
                        identityVerified: sender.identityVerified,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sender.firstName ?? strings.senderRole),
                            Text(
                              sender.identityVerified
                                  ? strings.verificationVerified
                                  : strings.verificationUnverified,
                            ),
                            if (sender.description?.isNotEmpty == true)
                              Text(
                                sender.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                      Icon(AppIcons.forward(context)),
                    ],
                  ),
                ),
              ],
            if (canCancel && cancelAtBottom) ...[
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: OutlinedButton(
                  key: Key('cancel-booking-${booking.id}'),
                  onPressed: actionPending ? null : () => onAction('cancel'),
                  child: Text(cancelLabel ?? strings.cancel),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _statusLabel(AppLocalizations strings, String status) =>
      switch (status) {
        'REQUESTED' => strings.bookingStatusRequested,
        'ACCEPTED' => strings.bookingStatusAccepted,
        'REJECTED' => strings.bookingStatusRejected,
        'REFUSED_AT_INSPECTION' => strings.bookingStatusRefusedAtInspection,
        'EXPIRED' => strings.bookingStatusExpired,
        'CANCELLED' => strings.bookingStatusCancelled,
        'PAID' => strings.bookingStatusPaid,
        'PICKED_UP' => strings.bookingStatusPickedUp,
        'DELIVERED' => strings.bookingStatusDelivered,
        'TRANSFERRED' => strings.bookingStatusTransferred,
        'CLOSED' => strings.bookingStatusClosed,
        'DISPUTED' => strings.bookingStatusDisputed,
        'REFUNDED' => strings.bookingStatusRefunded,
        _ => status,
      };

  String _categoryLabel(AppLocalizations strings, String category) =>
      switch (category) {
        'CLOTHING' => strings.categoryClothing,
        'BOOKS' => strings.categoryBooks,
        'ELECTRONICS' => strings.categoryElectronics,
        'TOYS' => strings.categoryToys,
        'PERSONAL_EFFECTS' => strings.categoryPersonalEffects,
        'BATTERIES' => strings.categoryBatteries,
        _ => strings.categoryOther,
      };

  Future<void> _showDisputeDialog(
    BuildContext context,
    AppLocalizations strings,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) =>
          _BookingDisputeDialog(bookingId: booking.id, strings: strings),
    );
    if (reason != null) onOpenDispute(reason);
  }
}

AppBadgeTone _bookingBadgeTone(String status) => switch (status) {
  'REQUESTED' => AppBadgeTone.warning,
  'ACCEPTED' || 'PAID' || 'PICKED_UP' => AppBadgeTone.success,
  'REJECTED' || 'CANCELLED' || 'REFUSED_AT_INSPECTION' => AppBadgeTone.error,
  _ => AppBadgeTone.neutral,
};

class _BookingDisputeDialog extends StatefulWidget {
  const _BookingDisputeDialog({required this.bookingId, required this.strings});

  final String bookingId;
  final AppLocalizations strings;

  @override
  State<_BookingDisputeDialog> createState() => _BookingDisputeDialogState();
}

class _BookingDisputeDialogState extends State<_BookingDisputeDialog> {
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
      title: Text(strings.openDispute),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: Key('dispute-reason-${widget.bookingId}'),
          controller: _controller,
          maxLength: 1000,
          maxLines: 4,
          decoration: InputDecoration(
            labelText: strings.disputeReason,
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
          key: Key('submit-dispute-${widget.bookingId}'),
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.pop(context, _controller.text.trim());
            }
          },
          child: Text(strings.openDispute),
        ),
      ],
    );
  }
}

class _DeliveryCodeControls extends StatefulWidget {
  const _DeliveryCodeControls({
    required this.booking,
    required this.attemptsRemaining,
    required this.sendsRemaining,
    required this.actionPending,
    required this.onConfirmDelivery,
    required this.onResendCode,
  });

  final Booking booking;
  final int attemptsRemaining;
  final int sendsRemaining;
  final bool actionPending;
  final ValueChanged<String> onConfirmDelivery;
  final VoidCallback onResendCode;

  @override
  State<_DeliveryCodeControls> createState() => _DeliveryCodeControlsState();
}

class _DeliveryCodeControlsState extends State<_DeliveryCodeControls> {
  final _codeController = TextEditingController();

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    if (widget.attemptsRemaining == 0) {
      return Text(strings.deliveryAttemptsExhausted);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextFormField(
          key: Key('delivery-code-${widget.booking.id}'),
          controller: _codeController,
          onChanged: (_) => setState(() {}),
          keyboardType: TextInputType.number,
          maxLength: 6,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(labelText: strings.deliveryCodeLabel),
        ),
        FilledButton(
          key: Key('verify-delivery-code-${widget.booking.id}'),
          onPressed: widget.actionPending || _codeController.text.length != 6
              ? null
              : () => widget.onConfirmDelivery(_codeController.text),
          child: Text(strings.verifyDeliveryCode),
        ),
        if (widget.sendsRemaining > 0)
          OutlinedButton(
            key: Key('resend-delivery-code-${widget.booking.id}'),
            onPressed: widget.actionPending ? null : widget.onResendCode,
            child: Text(strings.sendNewDeliveryCode),
          )
        else
          Text(strings.deliverySendsExhausted),
      ],
    );
  }
}
