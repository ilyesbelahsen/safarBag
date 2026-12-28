import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../auth/login_prompt.dart';
import '../common/guest_action_notice.dart';
import '../common/identity_requirement_notice.dart';
import '../core/api_failure.dart';
import '../trips/geo_city_catalog.dart';
import '../trips/trips_repository.dart';
import 'booking.dart';
import 'bookings_repository.dart';

class BookingRequestScreen extends ConsumerStatefulWidget {
  const BookingRequestScreen({required this.tripId, super.key});

  final String tripId;

  @override
  ConsumerState<BookingRequestScreen> createState() =>
      _BookingRequestScreenState();
}

class _BookingRequestScreenState extends ConsumerState<BookingRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _gramsController = TextEditingController();
  final _recipientNameController = TextEditingController();
  final _recipientEmailController = TextEditingController();
  final _recipientPhoneController = TextEditingController();
  final _messageController = TextEditingController();
  final List<_ParcelForm> _parcels = [_ParcelForm()];
  bool _submitting = false;
  String _paymentMethod = 'APPLE_PAY';

  @override
  void dispose() {
    _gramsController.dispose();
    _recipientNameController.dispose();
    _recipientEmailController.dispose();
    _recipientPhoneController.dispose();
    _messageController.dispose();
    for (final parcel in _parcels) {
      parcel.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = AppLocalizations.of(context);
    final user = ref.read(authControllerProvider).value;
    if (user != null && user.identityStatus != 'VERIFIED') {
      _showMessage(strings.bookingIdentityNotice);
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final items = _parcels
        .map(
          (parcel) => BookingParcelDraft(
            description: parcel.description.text.trim(),
            category: parcel.category,
            declaredValueCents: _parseCents(parcel.value.text.trim()),
          ),
        )
        .toList(growable: false);
    if (items.fold<int>(0, (sum, item) => sum + item.declaredValueCents) >
        30_000) {
      _showMessage(strings.declaredValueLimit);
      return;
    }
    if (user == null) {
      await requireSignIn(context, ref);
      return;
    }

    setState(() => _submitting = true);
    try {
      final booking = await ref
          .read(bookingsRepositoryProvider)
          .request(
            BookingRequestDraft(
              tripId: widget.tripId,
              grams: int.parse(_gramsController.text.trim()),
              items: items,
              recipient: BookingRecipient(
                name: _recipientNameController.text.trim(),
                email: _recipientEmailController.text.trim().isEmpty
                    ? null
                    : _recipientEmailController.text.trim().toLowerCase(),
                phone: _recipientPhoneController.text.trim().isEmpty
                    ? null
                    : _recipientPhoneController.text.trim(),
              ),
              message: _messageController.text.trim().isEmpty
                  ? null
                  : _messageController.text.trim(),
            ),
          );
      if (!mounted) return;
      ref.invalidate(bookingsPageProvider);
      ref.invalidate(activitySummaryProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            booking.status == 'ACCEPTED'
                ? strings.bookingInstantConfirmed
                : strings.bookingRequestSent,
          ),
        ),
      );
      context.go('/my-trips');
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is ApiFailure && error.statusCode == 403
              ? strings.bookingIdentityNotice
              : strings.bookingRequestFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  int _parseCents(String value) {
    final normalized = value.replaceAll(',', '.');
    final parts = normalized.split('.');
    final euros = int.parse(parts[0]);
    final cents = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
    return euros * 100 + cents;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _addParcel() {
    if (_parcels.length >= 20) return;
    setState(() => _parcels.add(_ParcelForm()));
  }

  void _removeParcel(int index) {
    if (_parcels.length <= 1) return;
    setState(() {
      _parcels.removeAt(index).dispose();
    });
  }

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

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final trip = ref.watch(tripDetailProvider(widget.tripId));
    final user = ref.watch(authControllerProvider).value;
    final verified = user?.identityStatus == 'VERIFIED';
    final locale = Localizations.localeOf(context).toLanguageTag();
    final languageCode = Localizations.localeOf(context).languageCode;
    final loadedTrip = trip.asData?.value;

    return Scaffold(
      appBar: AppBar(title: Text(strings.bookingSummaryTitle)),
      bottomNavigationBar: loadedTrip == null
          ? null
          : _buildRequestFooter(strings, user == null || verified),
      body: trip.when(
        loading: () => Center(
          child: Semantics(
            label: strings.loading,
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () => ref.invalidate(tripDetailProvider(widget.tripId)),
            child: Text(strings.retry),
          ),
        ),
        data: (trip) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  key: const Key('booking-trip-summary'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${ref.watch(geoCityCatalogProvider).value?.formatCity(trip.originCityId, trip.originCity, languageCode) ?? trip.originCity} → '
                          '${ref.watch(geoCityCatalogProvider).value?.formatCity(trip.destinationCityId, trip.destinationCity, languageCode) ?? trip.destinationCity}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat.yMMMd(locale).format(
                            (trip.departureLocalAt ??
                                trip.departureAt.toLocal()),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${strings.pricePerKgLabel}: '
                          '${_formatCurrency(trip.pricePerKgCents, locale)} / kg',
                        ),
                        if (trip.instantBooking) ...[
                          const SizedBox(height: 8),
                          Text(strings.instantBooking),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (user == null) ...[
                  GuestActionNotice(message: strings.guestBookingNotice),
                  const SizedBox(height: 12),
                ] else if (!verified) ...[
                  IdentityRequirementNotice(
                    message: strings.bookingIdentityNotice,
                  ),
                  const SizedBox(height: 12),
                ],
                Card(
                  color: const Color(0xFFF7F1EB),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(strings.prohibitedCategoriesNotice),
                  ),
                ),
                const SizedBox(height: 12),
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        key: const Key('booking-grams'),
                        controller: _gramsController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: strings.parcelWeightGrams,
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (value) {
                          final grams = int.tryParse(value?.trim() ?? '');
                          return grams == null ||
                                  grams <= 0 ||
                                  grams > trip.remainingGrams
                              ? strings.invalidBookingWeight(
                                  (trip.remainingGrams / 1000).toStringAsFixed(
                                    1,
                                  ),
                                )
                              : null;
                        },
                      ),
                      const SizedBox(height: 20),
                      Card(
                        key: const Key('booking-price-summary'),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.bookingTotalPrice,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatEstimatedPrice(
                                  trip.pricePerKgCents,
                                  locale,
                                ),
                                key: const Key('booking-total-price'),
                                style: Theme.of(context)
                                    .textTheme
                                    .headlineSmall,
                              ),
                              const SizedBox(height: 4),
                              Text(strings.bookingNoPayment),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        strings.parcelItems,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      for (var index = 0; index < _parcels.length; index++)
                        _buildParcelForm(
                          strings,
                          index,
                          trip.luggageType == 'CABIN',
                        ),
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton.icon(
                          onPressed: _parcels.length < 20 ? _addParcel : null,
                          icon: const Icon(Icons.add),
                          label: Text(strings.addParcel),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        strings.recipient,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      TextFormField(
                        key: const Key('recipient-name'),
                        controller: _recipientNameController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: strings.recipientName,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? strings.requiredField
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('recipient-email'),
                        controller: _recipientEmailController,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: strings.recipientEmailLabel,
                        ),
                        validator: (value) {
                          final email = value?.trim() ?? '';
                          if (email.isEmpty) {
                            return strings.recipientEmailRequired;
                          }
                          if (email.isNotEmpty &&
                              !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(email)) {
                            return strings.invalidEmail;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('recipient-phone'),
                        controller: _recipientPhoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: strings.recipientPhoneOptional,
                          helperText: strings.phoneInternationalFormat,
                        ),
                        validator: (value) {
                          final phone = value?.trim() ?? '';
                          if (phone.isNotEmpty &&
                              !RegExp(r'^\+[1-9]\d{7,14}$').hasMatch(phone)) {
                            return strings.invalidPhone;
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        key: const Key('booking-message'),
                        controller: _messageController,
                        maxLength: 2_000,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          labelText: strings.bookingOptionalMessage,
                          alignLabelWithHint: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int? _estimatedPriceCents(int pricePerKgCents) {
    final grams = int.tryParse(_gramsController.text.trim());
    if (grams == null || grams <= 0) return null;
    return (pricePerKgCents * grams + 500) ~/ 1_000;
  }

  String _formatEstimatedPrice(int pricePerKgCents, String locale) {
    final priceCents = _estimatedPriceCents(pricePerKgCents);
    if (priceCents == null) return '—';
    return _formatCurrency(priceCents, locale);
  }

  String _formatCurrency(int priceCents, String locale) {
    return NumberFormat.currency(
      locale: locale,
      symbol: '€',
    ).format(priceCents / 100);
  }

  Widget _buildRequestFooter(AppLocalizations strings, bool canSubmit) {
    return SafeArea(
      top: false,
      child: Material(
        elevation: 8,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  _paymentOption(
                    'APPLE_PAY',
                    strings.paymentApplePay,
                    Icons.phone_iphone,
                    const Key('payment-apple-pay'),
                  ),
                  const SizedBox(width: 8),
                  _paymentOption(
                    'CARD',
                    strings.paymentCard,
                    Icons.credit_card_outlined,
                    const Key('payment-bank-card'),
                  ),
                  const SizedBox(width: 8),
                  _paymentOption(
                    'PAYPAL',
                    strings.paymentPayPal,
                    Icons.account_balance_wallet_outlined,
                    const Key('payment-paypal'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('booking-submit'),
                  onPressed: !canSubmit || _submitting ? null : _submit,
                  child: _submitting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(strings.requestBooking),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paymentOption(String value, String label, IconData icon, Key key) {
    final selected = _paymentMethod == value;
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: OutlinedButton(
        key: key,
        onPressed: () => setState(() => _paymentMethod = value),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          side: BorderSide(
            color: selected ? colorScheme.primary : colorScheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildParcelForm(
    AppLocalizations strings,
    int index,
    bool cabinLuggage,
  ) {
    final parcel = _parcels[index];
    final categories = [
      'CLOTHING',
      'BOOKS',
      'ELECTRONICS',
      'TOYS',
      'PERSONAL_EFFECTS',
      'OTHER',
      if (cabinLuggage) 'BATTERIES',
    ];

    return Card(
      key: Key('parcel-item-$index'),
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${strings.parcelItem} ${index + 1}',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                if (_parcels.length > 1)
                  IconButton(
                    key: Key('remove-parcel-$index'),
                    tooltip: strings.removeParcel,
                    onPressed: () => _removeParcel(index),
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
            TextFormField(
              key: Key('parcel-description-$index'),
              controller: parcel.description,
              maxLength: 500,
              decoration: InputDecoration(labelText: strings.parcelDescription),
              validator: (value) => value == null || value.trim().isEmpty
                  ? strings.requiredField
                  : null,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: Key('parcel-category-$index'),
              initialValue: parcel.category,
              decoration: InputDecoration(labelText: strings.parcelCategory),
              items: categories
                  .map(
                    (category) => DropdownMenuItem(
                      value: category,
                      child: Text(_categoryLabel(strings, category)),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (value) {
                if (value != null) setState(() => parcel.category = value);
              },
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: Key('parcel-value-$index'),
              controller: parcel.value,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
              ],
              decoration: InputDecoration(
                labelText: strings.declaredValue,
                prefixText: '€ ',
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                return RegExp(r'^\d+(?:[,.]\d{1,2})?$').hasMatch(text)
                    ? null
                    : strings.invalidPrice;
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ParcelForm {
  final description = TextEditingController();
  final value = TextEditingController();
  String category = 'OTHER';

  void dispose() {
    description.dispose();
    value.dispose();
  }
}
