import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../common/identity_requirement_notice.dart';
import '../core/api_failure.dart';
import 'booking.dart';
import 'bookings_repository.dart';
import '../trips/geo_city_catalog.dart';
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
    if (action != 'accept') {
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
      }
      if (!mounted) return;
      setState(() {
        _additionalBookings.clear();
        _nextPage = 2;
      });
      ref.invalidate(bookingsPageProvider);
      ref.invalidate(myTripsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(strings.bookingUpdated)));
      }
    } catch (error) {
      if (mounted) {
        final message =
            action == 'accept' && error is ApiFailure && error.statusCode == 403
            ? strings.acceptRequiresBothVerified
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
              return _BookingCard(
                booking: booking,
                received: widget.received,
                currentUserVerified: verified,
                actionPending: _pendingBookingId == booking.id,
                onAction: (action) => _performAction(booking, action),
              );
            },
          ),
        );
      },
    );
  }
}

class _BookingCard extends ConsumerWidget {
  const _BookingCard({
    required this.booking,
    required this.received,
    required this.currentUserVerified,
    required this.actionPending,
    required this.onAction,
  });

  final Booking booking;
  final bool received;
  final bool currentUserVerified;
  final bool actionPending;
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final cityCatalog = ref.watch(geoCityCatalogProvider).value;
    final languageCode = Localizations.localeOf(context).languageCode;
    final date = DateFormat.yMMMd(locale)
        .format(booking.trip.departureAt.toLocal());
    final amount = NumberFormat.currency(
      locale: locale,
      symbol: '€',
    ).format(booking.declaredValueCents / 100);
    final status = _statusLabel(strings, booking.status);
    final canDecide = received && booking.status == 'REQUESTED';
    final canCancel =
        booking.status == 'REQUESTED' || booking.status == 'ACCEPTED';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '${cityCatalog?.formatCity(booking.trip.originCityId, booking.trip.originCity, languageCode) ?? booking.trip.originCity} → '
              '${cityCatalog?.formatCity(booking.trip.destinationCityId, booking.trip.destinationCity, languageCode) ?? booking.trip.destinationCity}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(strings.tripDate(date)),
            Text(
              strings.bookingSummary(
                (booking.grams / 1000).toStringAsFixed(1),
                amount,
              ),
            ),
            Text('${strings.bookingStatus}: $status'),
            const Divider(height: 24),
            Text(
              '${strings.recipient}: ${booking.recipient.name}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (booking.recipient.email != null) Text(booking.recipient.email!),
            if (booking.recipient.phone != null) Text(booking.recipient.phone!),
            const SizedBox(height: 8),
            for (final item in booking.items)
              Text(
                '${item.description} · ${_categoryLabel(strings, item.category)} '
                '· ${NumberFormat.currency(locale: locale, symbol: '€').format(item.declaredValueCents / 100)}',
              ),
            if (canDecide && !currentUserVerified) ...[
              const SizedBox(height: 12),
              IdentityRequirementNotice(
                message: strings.acceptRequiresBothVerified,
              ),
            ],
            if (canDecide || canCancel) ...[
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
                  if (canCancel)
                    OutlinedButton(
                      key: Key('cancel-booking-${booking.id}'),
                      onPressed: actionPending
                          ? null
                          : () => onAction('cancel'),
                      child: Text(strings.cancelBooking),
                    ),
                ],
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
}
