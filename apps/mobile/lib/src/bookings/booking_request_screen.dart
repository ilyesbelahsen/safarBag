import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../auth/auth_controller.dart';
import '../auth/login_prompt.dart';
import '../common/app_route_summary.dart';
import '../common/guest_action_notice.dart';
import '../common/identity_requirement_notice.dart';
import '../core/api_failure.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../trips/geo_city_catalog.dart';
import '../trips/trips_repository.dart';
import '../trips/trip.dart';
import '../trips/trip_search_query.dart';
import 'booking.dart';
import 'bookings_repository.dart';

class BookingRequestScreen extends ConsumerStatefulWidget {
  const BookingRequestScreen({
    required this.tripId,
    this.initialGrams,
    this.initialLuggageSelections,
    super.key,
  });

  final String tripId;
  final int? initialGrams;
  final List<TripLuggageSelection>? initialLuggageSelections;

  @override
  ConsumerState<BookingRequestScreen> createState() =>
      _BookingRequestScreenState();
}

class _BookingRequestScreenState extends ConsumerState<BookingRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _recipientNameController = TextEditingController();
  final _recipientEmailController = TextEditingController();
  final _recipientPhoneController = TextEditingController();
  final _messageController = TextEditingController();
  late final List<TripLuggageSelection> _luggageSelections;
  late final Map<String, List<_ParcelForm>> _parcelsByType;
  bool _submitting = false;
  Timer? _quoteTimer;
  int _quoteRequest = 0;
  String? _quoteKey;
  int? _quotedAmountCents;
  bool _quoteLoading = false;
  bool _quoteFailed = false;

  @override
  void initState() {
    super.initState();
    _luggageSelections =
        widget.initialLuggageSelections ??
        (widget.initialGrams == null
            ? const []
            : [
                TripLuggageSelection(
                  luggageType: 'HOLD',
                  mode: LuggageSelectionMode.perKilo,
                  grams: widget.initialGrams,
                ),
              ]);
    _parcelsByType = {
      for (final selection in _luggageSelections)
        selection.luggageType: [_ParcelForm()],
    };
  }

  @override
  void dispose() {
    _quoteTimer?.cancel();
    _recipientNameController.dispose();
    _recipientEmailController.dispose();
    _recipientPhoneController.dispose();
    _messageController.dispose();
    for (final parcels in _parcelsByType.values) {
      for (final parcel in parcels) {
        parcel.dispose();
      }
    }
    super.dispose();
  }

  void _scheduleQuote(Trip trip) {
    final options = _optionsForSelections(trip);
    final key = options == null
        ? null
        : '${trip.id}:${_luggageSelections.map((selection) => '${selection.luggageType}:${selection.mode.name}:${selection.grams ?? 0}').join('|')}';
    if (key == _quoteKey) return;

    _quoteKey = key;
    _quoteTimer?.cancel();
    _quoteRequest++;
    _quotedAmountCents = null;
    _quoteFailed = false;
    if (key == null) {
      _quoteLoading = false;
      return;
    }

    _quoteLoading = true;
    final request = _quoteRequest;
    _quoteTimer = Timer(const Duration(milliseconds: 300), () async {
      try {
        final amount = await ref
            .read(tripsRepositoryProvider)
            .quoteLuggageBundle(trip.id, _luggageSelections);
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
    final locale = Localizations.localeOf(context).toLanguageTag();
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
    final options = trip == null ? null : _optionsForSelections(trip);
    if (trip == null || options == null || _luggageSelections.isEmpty) {
      _showMessage(strings.luggageOptionUnavailable);
      return;
    }
    if (_quotedAmountCents == null || _quoteLoading) {
      _showMessage(strings.bookingQuoteUnavailable);
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final lines = <BookingLuggageLineDraft>[];
    var declaredValueCents = 0;
    for (final selection in _luggageSelections) {
      final option = options[selection.luggageType]!;
      final items = _parcelsByType[selection.luggageType]!
          .map(
            (parcel) => BookingParcelDraft(
              description: parcel.description.text.trim(),
              category: parcel.category,
              declaredValueCents: _parseCents(parcel.value.text.trim()),
            ),
          )
          .toList(growable: false);
      declaredValueCents += items.fold<int>(
        0,
        (sum, item) => sum + item.declaredValueCents,
      );
      lines.add(
        BookingLuggageLineDraft(
          luggageOptionId: option.id!,
          luggageType: selection.luggageType,
          pricingMode: selection.mode == LuggageSelectionMode.full
              ? 'FULL'
              : 'PER_KILO',
          grams: selection.grams,
          items: items,
        ),
      );
    }
    if (declaredValueCents > 30_000) {
      _showMessage(strings.declaredValueLimit);
      return;
    }
    if (user == null) {
      await requireSignIn(context, ref);
      return;
    }

    var draft = BookingRequestDraft(
      tripId: widget.tripId,
      luggageLines: lines,
      expectedTotalAmountCents: _quotedAmountCents!,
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
    );
    setState(() => _submitting = true);
    try {
      late final Booking booking;
      try {
        booking = await ref.read(bookingsRepositoryProvider).request(draft);
      } on BookingPriceChanged catch (change) {
        if (!mounted) return;
        final amount = _formatCurrency(change.currentTotalAmountCents, locale);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: Text(strings.bookingPriceChanged(amount)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(strings.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(strings.confirmLuggageSelection),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        draft = draft.withExpectedTotal(change.currentTotalAmountCents);
        setState(() => _quotedAmountCents = change.currentTotalAmountCents);
        booking = await ref.read(bookingsRepositoryProvider).request(draft);
      }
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

  Map<String, TripLuggageOption>? _optionsForSelections(Trip trip) {
    if (_luggageSelections.isEmpty) return null;
    final options = <String, TripLuggageOption>{};
    for (final selection in _luggageSelections) {
      TripLuggageOption? match;
      for (final option in trip.luggageOptions) {
        final matches =
            option.isAvailable &&
            option.luggageType == selection.luggageType &&
            (selection.mode == LuggageSelectionMode.full
                ? option.pricingMode == 'FULL'
                : option.pricingMode == 'PER_KILO' &&
                      option.supports(selection.grams!));
        if (matches) {
          match = option;
          break;
        }
      }
      if (match?.id == null) return null;
      options[selection.luggageType] = match!;
    }
    return options;
  }

  String _luggageOptionLabel(
    AppLocalizations strings,
    TripLuggageOption option,
  ) {
    final type = _luggageTypeLabel(strings, option.luggageType);
    final mode = option.pricingMode == 'FULL'
        ? strings.fullLuggageOption
        : strings.perKiloLuggageOption;
    return '$type · $mode';
  }

  String _luggageTypeLabel(AppLocalizations strings, String type) =>
      switch (type) {
        'HOLD' => strings.holdLuggage,
        'CABIN' => strings.cabinLuggage,
        'BACKPACK' => strings.backpackLuggage,
        _ => type,
      };

  void _addParcel(String type) {
    final parcels = _parcelsByType[type]!;
    if (parcels.length >= 20) return;
    setState(() => parcels.add(_ParcelForm()));
  }

  void _removeParcel(String type, int index) {
    final parcels = _parcelsByType[type]!;
    if (parcels.length <= 1) return;
    setState(() {
      parcels.removeAt(index).dispose();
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
    final loadedOptions = loadedTrip == null
        ? null
        : _optionsForSelections(loadedTrip);
    if (loadedTrip != null) _scheduleQuote(loadedTrip);
    final quoteReady =
        loadedOptions != null && _quotedAmountCents != null && !_quoteLoading;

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
          final selectedOptions = _optionsForSelections(trip);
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
                          AppRouteSummary(
                            departureTime: trip.departureLocalAt == null
                                ? strings.notSpecified
                                : DateFormat.Hm(locale)
                                      .format(trip.departureLocalAt!),
                            origin:
                                ref
                                    .watch(geoCityCatalogProvider)
                                    .value
                                    ?.formatCity(
                                      trip.originCityId,
                                      trip.originCity,
                                      languageCode,
                                    ) ??
                                trip.originCity,
                            arrivalTime: trip.arrivalLocalAt == null
                                ? null
                                : DateFormat.Hm(locale)
                                      .format(trip.arrivalLocalAt!),
                            destination:
                                ref
                                    .watch(geoCityCatalogProvider)
                                    .value
                                    ?.formatCity(
                                      trip.destinationCityId,
                                      trip.destinationCity,
                                      languageCode,
                                    ) ??
                                trip.destinationCity,
                          ),
                          const SizedBox(height: AppSpacing.sm),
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
                    color: AppColors.elevated,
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
                        if (_luggageSelections.isEmpty)
                          Text(strings.luggageSelectionRequired),
                        _buildPriceSummary(strings, locale),
                        const SizedBox(height: 20),
                        for (final selection in _luggageSelections) ...[
                          Text(
                            '${_luggageTypeLabel(strings, selection.luggageType)} · '
                            '${selection.mode == LuggageSelectionMode.full ? strings.luggageComplete : '${NumberFormat.decimalPattern(locale).format(selection.grams! / 1_000)} kg'}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          if (selectedOptions?[selection.luggageType]
                              case final option?)
                            Text(_luggageOptionLabel(strings, option)),
                          Text(
                            strings.parcelItems,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          for (
                            var index = 0;
                            index <
                                _parcelsByType[selection.luggageType]!.length;
                            index++
                          )
                            _buildParcelForm(
                              strings,
                              selection.luggageType,
                              index,
                              selection.luggageType != 'HOLD',
                            ),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton.icon(
                              onPressed:
                                  _parcelsByType[selection.luggageType]!
                                          .length <
                                      20
                                  ? () => _addParcel(selection.luggageType)
                                  : null,
                              icon: const Icon(AppIcons.add),
                              label: Text(strings.addParcel),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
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
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.background,
          boxShadow: [AppShadows.floating],
        ),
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
    String luggageType,
    int index,
    bool batteriesAllowed,
  ) {
    final parcels = _parcelsByType[luggageType]!;
    final parcel = parcels[index];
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
      key: Key('parcel-item-$luggageType-$index'),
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
                if (parcels.length > 1)
                  IconButton(
                    key: Key('remove-parcel-$luggageType-$index'),
                    tooltip: strings.removeParcel,
                    onPressed: () => _removeParcel(luggageType, index),
                    icon: const Icon(AppIcons.delete),
                  ),
              ],
            ),
            TextFormField(
              key: Key('parcel-description-$luggageType-$index'),
              controller: parcel.description,
              maxLength: 500,
              decoration: InputDecoration(labelText: strings.parcelDescription),
              validator: (value) => value == null || value.trim().isEmpty
                  ? strings.requiredField
                  : null,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              key: Key('parcel-category-$luggageType-$index'),
              initialValue: parcel.category,
              isExpanded: true,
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
              key: Key('parcel-value-$luggageType-$index'),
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
