import 'dart:async';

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
import '../trips/trip.dart';
import 'booking.dart';
import 'bookings_repository.dart';

class BookingRequestScreen extends ConsumerStatefulWidget {
  const BookingRequestScreen({
    required this.tripId,
    this.initialGrams,
    super.key,
  });

  final String tripId;
  final int? initialGrams;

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
  late bool _editingWeight;
  String? _selectedOptionId;
  Timer? _quoteTimer;
  int _quoteRequest = 0;
  String? _quoteKey;
  int? _quotedAmountCents;
  bool _quoteLoading = false;
  bool _quoteFailed = false;

  @override
  void initState() {
    super.initState();
    _editingWeight = widget.initialGrams == null;
    if (widget.initialGrams case final grams?) {
      _gramsController.text = '$grams';
    }
  }

  @override
  void dispose() {
    _quoteTimer?.cancel();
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

  void _scheduleQuote(Trip trip, TripLuggageOption? option, int? grams) {
    final optionId = option?.id;
    final key = optionId == null || grams == null
        ? null
        : '${trip.id}:$optionId:$grams';
    if (key == _quoteKey) return;

    _quoteKey = key;
    _quoteTimer?.cancel();
    _quoteRequest++;
    _quotedAmountCents = null;
    _quoteFailed = false;
    if (key == null || optionId == null || !option!.supports(grams!)) {
      _quoteLoading = false;
      return;
    }

    _quoteLoading = true;
    final request = _quoteRequest;
    _quoteTimer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final amount = await ref
            .read(tripsRepositoryProvider)
            .quoteOption(trip.id, optionId, grams);
        if (!mounted || request != _quoteRequest) return;
        setState(() {
          _quotedAmountCents = amount;
          _quoteLoading = false;
        });
      } on ApiFailure {
        _markQuoteFailed(request);
      } on FormatException {
        _markQuoteFailed(request);
      }
    });
  }

  void _markQuoteFailed(int request) {
    if (!mounted || request != _quoteRequest) return;
    setState(() {
      _quoteFailed = true;
      _quoteLoading = false;
    });
  }

  Future<void> _submit() async {
    final strings = AppLocalizations.of(context);
    final user = ref.read(authControllerProvider).value;
    if (user != null && user.identityStatus != 'VERIFIED') {
      _showMessage(strings.bookingIdentityNotice);
      return;
    }
    final trip = widget.initialGrams == null
        ? ref.read(tripDetailProvider(widget.tripId)).value
        : ref
              .read(
                tripDetailForWeightProvider((
                  widget.tripId,
                  widget.initialGrams!,
                )),
              )
              .value;
    final option = trip == null ? null : _selectedOption(trip);
    final grams = int.tryParse(_gramsController.text.trim());
    if (trip == null || option == null || option.id == null || grams == null) {
      _showMessage(strings.luggageOptionUnavailable);
      return;
    }
    if (!option.supports(grams)) {
      if (_editingWeight) {
        _formKey.currentState?.validate();
      } else {
        _showMessage(
          strings.invalidBookingWeight(
            (_optionCapacityGrams(option) / 1_000).toStringAsFixed(1),
          ),
        );
      }
      return;
    }
    if (_quotedAmountCents == null || _quoteLoading) {
      _showMessage(strings.bookingQuoteUnavailable);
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
              luggageOptionId: option.id!,
              grams: grams,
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
      ref.invalidate(myBookingsProvider);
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

  TripLuggageOption? _selectedOption(Trip trip) {
    final available = trip.luggageOptions
        .where((option) => option.isAvailable)
        .toList(growable: false);
    if (available.isEmpty) return null;
    for (final id in [
      _selectedOptionId,
      widget.initialGrams == null
          ? trip.startingPriceOptionId
          : trip.searchPriceOptionId,
      trip.startingPriceOptionId,
    ]) {
      if (id == null) continue;
      for (final option in available) {
        if (option.id == id) return option;
      }
    }
    return available.first;
  }

  int _optionCapacityGrams(TripLuggageOption option) =>
      option.pricingMode == 'FULL'
      ? option.maxGrams ?? 0
      : option.remainingGrams ?? 0;

  String _luggageOptionLabel(
    AppLocalizations strings,
    TripLuggageOption option,
  ) {
    final type = switch (option.luggageType) {
      'HOLD' => strings.holdLuggage,
      'CABIN' => strings.cabinLuggage,
      'BACKPACK' => strings.backpackLuggage,
      _ => option.luggageType,
    };
    final mode = option.pricingMode == 'FULL'
        ? strings.fullLuggageOption
        : strings.perKiloLuggageOption;
    return '$type · $mode';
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
    final trip = widget.initialGrams == null
        ? ref.watch(tripDetailProvider(widget.tripId))
        : ref.watch(
            tripDetailForWeightProvider((widget.tripId, widget.initialGrams!)),
          );
    final user = ref.watch(authControllerProvider).value;
    final verified = user?.identityStatus == 'VERIFIED';
    final locale = Localizations.localeOf(context).toLanguageTag();
    final languageCode = Localizations.localeOf(context).languageCode;
    final loadedTrip = trip.asData?.value;
    final loadedOption = loadedTrip == null
        ? null
        : _selectedOption(loadedTrip);
    final loadedGrams = int.tryParse(_gramsController.text.trim());
    if (loadedTrip != null) {
      _scheduleQuote(loadedTrip, loadedOption, loadedGrams);
    }
    final quoteReady =
        loadedOption?.id != null &&
        loadedGrams != null &&
        loadedOption!.supports(loadedGrams) &&
        _quotedAmountCents != null &&
        !_quoteLoading;

    return Scaffold(
      appBar: AppBar(title: Text(strings.bookingSummaryTitle)),
      bottomNavigationBar: loadedTrip == null
          ? null
          : _buildRequestFooter(
              strings,
              (user == null || verified) && quoteReady,
            ),
      body: trip.when(
        loading: () => Center(
          child: Semantics(
            label: strings.loading,
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (_, _) => Center(
          child: TextButton(
            onPressed: () {
              if (widget.initialGrams == null) {
                ref.invalidate(tripDetailProvider(widget.tripId));
              } else {
                ref.invalidate(
                  tripDetailForWeightProvider((
                    widget.tripId,
                    widget.initialGrams!,
                  )),
                );
              }
            },
            child: Text(strings.retry),
          ),
        ),
        data: (trip) {
          final selectedOption = _selectedOption(trip);
          final availableOptions = trip.luggageOptions
              .where((option) => option.isAvailable && option.id != null)
              .toList(growable: false);
          return Center(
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
                        DropdownButtonFormField<String>(
                          key: const Key('booking-luggage-option'),
                          initialValue: selectedOption?.id,
                          decoration: InputDecoration(
                            labelText: strings.bookingLuggageOption,
                          ),
                          items: availableOptions
                              .map(
                                (option) => DropdownMenuItem(
                                  value: option.id!,
                                  child: Text(
                                    _luggageOptionLabel(strings, option),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                          onChanged: availableOptions.isEmpty
                              ? null
                              : (value) =>
                                    setState(() => _selectedOptionId = value),
                          validator: (value) => value == null
                              ? strings.luggageOptionUnavailable
                              : null,
                        ),
                        const SizedBox(height: 16),
                        _buildWeightEditor(strings, selectedOption, locale),
                        const SizedBox(height: 20),
                        _buildPriceSummary(strings, locale),
                        const SizedBox(height: 20),
                        Text(
                          strings.parcelItems,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        for (var index = 0; index < _parcels.length; index++)
                          _buildParcelForm(
                            strings,
                            index,
                            selectedOption != null &&
                                selectedOption.luggageType != 'HOLD',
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
          );
        },
      ),
    );
  }

  Widget _buildWeightEditor(
    AppLocalizations strings,
    TripLuggageOption? option,
    String locale,
  ) {
    final maxGrams = option == null ? 0 : _optionCapacityGrams(option);
    if (!_editingWeight) {
      return Row(
        children: [
          Expanded(
            child: Text(
              '${strings.bookingWeight}: '
              '${NumberFormat.decimalPattern(locale).format(widget.initialGrams! / 1_000)} kg',
            ),
          ),
          TextButton(
            key: const Key('modify-booking-weight'),
            onPressed: () => setState(() => _editingWeight = true),
            child: Text(strings.modify),
          ),
        ],
      );
    }

    return TextFormField(
      key: const Key('booking-grams'),
      controller: _gramsController,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      decoration: InputDecoration(labelText: strings.parcelWeightGrams),
      onChanged: (_) => setState(() {}),
      validator: (value) {
        final grams = int.tryParse(value?.trim() ?? '');
        return grams == null || grams <= 0 || grams > maxGrams
            ? strings.invalidBookingWeight(
                (maxGrams / 1_000).toStringAsFixed(1),
              )
            : null;
      },
    );
  }

  Widget _buildPriceSummary(AppLocalizations strings, String locale) {
    return Card(
      key: const Key('booking-price-summary'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_quoteLoading)
              const LinearProgressIndicator(key: Key('booking-quote-loading')),
            if (_quoteFailed) Text(strings.bookingQuoteUnavailable),
            Text(
              _quotedAmountCents == null
                  ? '—'
                  : _formatCurrency(_quotedAmountCents!, locale),
              key: const Key('booking-total-price'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(strings.bookingNoPayment),
          ],
        ),
      ),
    );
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
                      : Text(strings.reserveBooking),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildParcelForm(
    AppLocalizations strings,
    int index,
    bool batteriesAllowed,
  ) {
    final parcel = _parcels[index];
    final categories = [
      'CLOTHING',
      'BOOKS',
      'ELECTRONICS',
      'TOYS',
      'PERSONAL_EFFECTS',
      'OTHER',
      if (batteriesAllowed) 'BATTERIES',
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
