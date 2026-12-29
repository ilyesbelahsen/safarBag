import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../bookings/booking.dart';
import '../bookings/bookings_repository.dart';
import '../core/api_failure.dart';
import 'city_picker_screen.dart';
import 'geo_city_catalog.dart';
import 'trip.dart';
import 'trips_repository.dart';

class EditTripScreen extends ConsumerWidget {
  const EditTripScreen({required this.tripId, super.key});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trip = ref.watch(myTripDetailProvider(tripId));
    final bookings = ref.watch(myBookingsProvider);
    final strings = AppLocalizations.of(context);
    if (trip.isLoading || bookings.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editTrip)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (trip.hasError || bookings.hasError) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editTrip)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(strings.genericError),
              TextButton(
                onPressed: () {
                  ref.invalidate(myTripDetailProvider(tripId));
                  ref.invalidate(myBookingsProvider);
                },
                child: Text(strings.retry),
              ),
            ],
          ),
        ),
      );
    }
    final catalog = ref.watch(geoCityCatalogProvider);
    if (catalog.isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editTrip)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    if (catalog.hasError || catalog.value == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editTrip)),
        body: Center(child: Text(strings.genericError)),
      );
    }
    final tripBookings = bookings.requireValue.received
        .where((booking) => booking.tripId == tripId)
        .where((booking) => _isActiveBooking(booking.status))
        .toList(growable: false);
    return _EditTripForm(
      trip: trip.requireValue,
      catalog: catalog.requireValue,
      activeBookings: tripBookings,
    );
  }
}

bool _isActiveBooking(String status) => const {
  'REQUESTED',
  'ACCEPTED',
  'PAID',
  'PICKED_UP',
  'DELIVERED',
  'TRANSFERRED',
  'CLOSED',
  'DISPUTED',
}.contains(status);

class _TripOptionEditor {
  _TripOptionEditor(this.luggageType, TripLuggageOption? existing)
    : existingId = existing?.id,
      enabled = existing != null,
      pricingMode = existing?.pricingMode ?? 'PER_KILO' {
    if (existing == null) return;
    maxGrams.text = _weightText(existing.maxGrams);
    totalGrams.text = _weightText(existing.totalGrams);
    pricePerBag.text = _priceText(existing.pricePerBagCents);
    pricePerKg.text = _priceText(existing.pricePerKgCents);
  }

  final String luggageType;
  final String? existingId;
  bool enabled;
  String pricingMode;
  final maxGrams = TextEditingController();
  final totalGrams = TextEditingController();
  final pricePerBag = TextEditingController();
  final pricePerKg = TextEditingController();

  void dispose() {
    maxGrams.dispose();
    totalGrams.dispose();
    pricePerBag.dispose();
    pricePerKg.dispose();
  }

  static String _weightText(int? grams) => grams == null
      ? ''
      : (grams / 1_000).toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');

  static String _priceText(int? cents) =>
      cents == null ? '' : (cents / 100).toStringAsFixed(2);
}

class _EditTripForm extends ConsumerStatefulWidget {
  const _EditTripForm({
    required this.trip,
    required this.catalog,
    required this.activeBookings,
  });

  final Trip trip;
  final GeoCityCatalog catalog;
  final List<Booking> activeBookings;

  @override
  ConsumerState<_EditTripForm> createState() => _EditTripFormState();
}

class _EditTripFormState extends ConsumerState<_EditTripForm> {
  static final _flightPattern = RegExp(r'^[A-Z0-9]{2,3}\d{1,4}[A-Z]?$');
  static final _weightPattern = RegExp(r'^\d+(?:[,.]\d{1,3})?$');
  static final _pricePattern = RegExp(r'^\d+(?:[,.]\d{1,2})?$');
  static const _luggageTypes = ['HOLD', 'CABIN', 'BACKPACK'];

  final _formKey = GlobalKey<FormState>();
  final _flightNumber = TextEditingController();
  late final List<_TripOptionEditor> _options;
  late GeoCity? _origin;
  late GeoCity? _destination;
  late DateTime _departureDate;
  late DateTime _arrivalDate;
  TimeOfDay? _departureTime;
  TimeOfDay? _arrivalTime;
  late bool _instantBooking;
  bool _dirty = false;
  bool _saving = false;

  bool get _routeLocked => widget.activeBookings.isNotEmpty;

  Set<String> get _engagedOptionIds => widget.activeBookings
      .map((booking) => booking.luggageOptionId)
      .whereType<String>()
      .toSet();

  int _engagedWeight(String? optionId) => widget.activeBookings
      .where((booking) => booking.luggageOptionId == optionId)
      .fold(0, (total, booking) => total + booking.grams);

  int _maximumEngagedWeight(String? optionId) {
    var maximum = 0;
    for (final booking in widget.activeBookings) {
      if (booking.luggageOptionId == optionId && booking.grams > maximum) {
        maximum = booking.grams;
      }
    }
    return maximum;
  }

  @override
  void initState() {
    super.initState();
    final trip = widget.trip;
    _origin = widget.catalog.cityById(trip.originCityId ?? -1);
    _destination = widget.catalog.cityById(trip.destinationCityId ?? -1);
    final departure = trip.departureLocalAt ?? trip.departureAt.toLocal();
    final arrival =
        trip.arrivalLocalAt ?? departure.add(const Duration(hours: 2));
    _departureDate = DateUtils.dateOnly(departure);
    _arrivalDate = DateUtils.dateOnly(arrival);
    _departureTime = TimeOfDay.fromDateTime(departure);
    _arrivalTime = TimeOfDay.fromDateTime(arrival);
    _flightNumber.text = trip.flightNumber ?? '';
    _instantBooking = trip.instantBooking;
    _options = _luggageTypes
        .map(
          (type) => _TripOptionEditor(
            type,
            trip.luggageOptions
                .where((option) => option.luggageType == type)
                .firstOrNull,
          ),
        )
        .toList(growable: false);
  }

  @override
  void dispose() {
    _flightNumber.dispose();
    for (final option in _options) {
      option.dispose();
    }
    super.dispose();
  }

  DateTime? get _departureAt => _combine(_departureDate, _departureTime);
  DateTime? get _arrivalAt => _combine(_arrivalDate, _arrivalTime);

  DateTime? _combine(DateTime date, TimeOfDay? time) => time == null
      ? null
      : DateTime(date.year, date.month, date.day, time.hour, time.minute);

  String _normalizedFlightNumber(String value) =>
      value.trim().replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

  int? _parseGrams(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    if (!_weightPattern.hasMatch(normalized)) return null;
    final parts = normalized.split('.');
    final kilograms = int.tryParse(parts[0]);
    final grams = parts.length == 1
        ? 0
        : int.tryParse(parts[1].padRight(3, '0'));
    if (kilograms == null || grams == null) return null;
    final result = kilograms * 1_000 + grams;
    return result > 0 && result <= 2_147_483_647 ? result : null;
  }

  int? _parseCents(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    if (!_pricePattern.hasMatch(normalized)) return null;
    final parts = normalized.split('.');
    final euros = int.tryParse(parts[0]);
    final cents = parts.length == 1
        ? 0
        : int.tryParse(parts[1].padRight(2, '0'));
    if (euros == null || cents == null) return null;
    final amount = euros * 100 + cents;
    return amount <= 2_147_483_647 ? amount : null;
  }

  Future<void> _chooseDate({required bool arrival}) async {
    final current = arrival ? _arrivalDate : _departureDate;
    final selected = await context.push<DateTime>(
      '/trip-date?initial=${current.toIso8601String().substring(0, 10)}'
      '&allowPreviousDay=true',
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (arrival) {
        _arrivalDate = selected;
      } else {
        _departureDate = selected;
      }
      _dirty = true;
    });
  }

  Future<void> _chooseTime({required bool arrival}) async {
    final current = arrival ? _arrivalTime : _departureTime;
    final selected = await showTimePicker(
      context: context,
      initialTime: current ?? const TimeOfDay(hour: 12, minute: 0),
    );
    if (selected == null || !mounted) return;
    setState(() {
      if (arrival) {
        _arrivalTime = selected;
      } else {
        _departureTime = selected;
      }
      _dirty = true;
    });
  }

  Future<void> _confirmClose() async {
    if (!_dirty) {
      if (mounted) context.pop();
      return;
    }
    final strings = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.unsavedTripChangesTitle),
        content: Text(strings.unsavedTripChangesMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.publishWizardKeepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.discardChanges),
          ),
        ],
      ),
    );
    if (discard == true && mounted) context.pop();
  }

  Future<void> _save() async {
    final strings = AppLocalizations.of(context);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_origin == null ||
        _destination == null ||
        _departureAt == null ||
        _arrivalAt == null) {
      _showMessage(strings.tripTimesRequired);
      return;
    }
    if (_origin!.id == _destination!.id) {
      _showMessage(strings.sameCities);
      return;
    }
    final departureAt = _departureAt!;
    final arrivalAt = _arrivalAt!;
    if (!arrivalAt.isAfter(departureAt)) {
      _showMessage(strings.arrivalMustFollowDeparture);
      return;
    }
    final enabled = _options.where((option) => option.enabled).toList();
    if (enabled.isEmpty) {
      _showMessage(strings.enableAtLeastOneLuggageOption);
      return;
    }

    setState(() => _saving = true);
    try {
      await ref
          .read(tripsRepositoryProvider)
          .update(
            widget.trip.id,
            TripDraft(
              originCityId: _origin!.id,
              destinationCityId: _destination!.id,
              departureAt: departureAt,
              arrivalAt: arrivalAt,
              flightNumber: _normalizedFlightNumber(_flightNumber.text),
              instantBooking: _instantBooking,
              luggageOptions: enabled
                  .map(
                    (option) => TripLuggageOptionDraft(
                      luggageType: option.luggageType,
                      pricingMode: option.pricingMode,
                      maxGrams: option.pricingMode == 'FULL'
                          ? _parseGrams(option.maxGrams.text)
                          : null,
                      totalGrams: option.pricingMode == 'PER_KILO'
                          ? _parseGrams(option.totalGrams.text)
                          : null,
                      pricePerBagCents: option.pricingMode == 'FULL'
                          ? _parseCents(option.pricePerBag.text)
                          : null,
                      pricePerKgCents: option.pricingMode == 'PER_KILO'
                          ? _parseCents(option.pricePerKg.text)
                          : null,
                    ),
                  )
                  .toList(growable: false),
            ),
          );
      if (!mounted) return;
      ref.invalidate(myTripDetailProvider(widget.trip.id));
      ref.invalidate(myTripsProvider);
      ref.invalidate(myBookingsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.tripUpdated)));
      setState(() => _dirty = false);
      context.pop(true);
    } catch (error) {
      if (mounted) {
        _showMessage(
          error is ApiFailure && error.statusCode == 409
              ? strings.tripUpdateConflict
              : strings.tripUpdateFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final formatter = DateFormat.yMMMd(locale);
    final engagedIds = _engagedOptionIds;

    return PopScope<void>(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmClose();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.editTrip),
          leading: IconButton(
            tooltip: strings.publishWizardBack,
            onPressed: _confirmClose,
            icon: Icon(AppIcons.back(context)),
          ),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_routeLocked) ...[
                Card(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(strings.tripLockedFieldsExplanation),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              _section(
                strings.tripItinerarySection,
                AbsorbPointer(
                  absorbing: _routeLocked,
                  child: Opacity(
                    opacity: _routeLocked ? 0.65 : 1,
                    child: Column(
                      children: [
                        CitySelectorField(
                          fieldKey: const Key('edit-trip-origin'),
                          label: strings.departureCity,
                          icon: AppIcons.location,
                          city: _origin,
                          onSelected: (city) => setState(() {
                            _origin = city;
                            _dirty = true;
                          }),
                        ),
                        const SizedBox(height: 12),
                        CitySelectorField(
                          fieldKey: const Key('edit-trip-destination'),
                          label: strings.arrivalCity,
                          icon: AppIcons.location,
                          city: _destination,
                          onSelected: (city) => setState(() {
                            _destination = city;
                            _dirty = true;
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _section(
                strings.tripDateAndTimesSection,
                AbsorbPointer(
                  absorbing: _routeLocked,
                  child: Opacity(
                    opacity: _routeLocked ? 0.65 : 1,
                    child: Column(
                      children: [
                        _dateButton(
                          key: const Key('edit-trip-departure-date'),
                          label: strings.travelDate,
                          value: formatter.format(_departureDate),
                          onPressed: () => _chooseDate(arrival: false),
                        ),
                        _dateButton(
                          key: const Key('edit-trip-departure-time'),
                          label: strings.departureTime,
                          value:
                              _departureTime?.format(context) ??
                              strings.notSpecified,
                          onPressed: () => _chooseTime(arrival: false),
                        ),
                        _dateButton(
                          key: const Key('edit-trip-arrival-date'),
                          label: strings.arrivalDate,
                          value: formatter.format(_arrivalDate),
                          onPressed: () => _chooseDate(arrival: true),
                        ),
                        _dateButton(
                          key: const Key('edit-trip-arrival-time'),
                          label: strings.arrivalTime,
                          value:
                              _arrivalTime?.format(context) ??
                              strings.notSpecified,
                          onPressed: () => _chooseTime(arrival: true),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              _section(
                strings.flightNumberLabel,
                AbsorbPointer(
                  absorbing: _routeLocked,
                  child: TextFormField(
                    key: const Key('edit-trip-flight-number'),
                    controller: _flightNumber,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                        RegExp(r'[A-Za-z0-9 -]'),
                      ),
                    ],
                    decoration: InputDecoration(
                      labelText: strings.flightNumberLabel,
                    ),
                    onChanged: (_) => setState(() => _dirty = true),
                    validator: (value) =>
                        _flightPattern.hasMatch(
                          _normalizedFlightNumber(value ?? ''),
                        )
                        ? null
                        : strings.invalidFlightNumber,
                  ),
                ),
              ),
              _section(
                strings.luggageType,
                Column(
                  children: [
                    for (final option in _options)
                      _optionEditor(
                        option,
                        strings,
                        locale,
                        engagedIds.contains(option.existingId),
                        _engagedWeight(option.existingId),
                      ),
                    TextButton.icon(
                      key: const Key('add-trip-luggage-option'),
                      onPressed: _options.every((option) => option.enabled)
                          ? null
                          : () => setState(() {
                              final next = _options.firstWhere(
                                (option) => !option.enabled,
                              );
                              next.enabled = true;
                              _dirty = true;
                            }),
                      icon: const Icon(AppIcons.add),
                      label: Text(strings.addLuggageOption),
                    ),
                  ],
                ),
              ),
              _section(
                strings.instantBooking,
                SwitchListTile(
                  key: const Key('edit-trip-instant-booking'),
                  contentPadding: EdgeInsets.zero,
                  value: _instantBooking,
                  title: Text(strings.instantBooking),
                  onChanged: (value) => setState(() {
                    _instantBooking = value;
                    _dirty = true;
                  }),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                key: const Key('save-trip-changes'),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const CircularProgressIndicator()
                    : Text(strings.saveChanges),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(String title, Widget child) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );

  Widget _dateButton({
    required Key key,
    required String label,
    required String value,
    required VoidCallback onPressed,
  }) => ListTile(
    key: key,
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(value),
    trailing: const Icon(AppIcons.calendar),
    onTap: onPressed,
  );

  Widget _optionEditor(
    _TripOptionEditor option,
    AppLocalizations strings,
    String locale,
    bool engaged,
    int engagedGrams,
  ) {
    final typeLabel = switch (option.luggageType) {
      'HOLD' => strings.holdLuggage,
      'CABIN' => strings.cabinLuggage,
      _ => strings.backpackLuggage,
    };
    final weightController = option.pricingMode == 'FULL'
        ? option.maxGrams
        : option.totalGrams;
    final priceController = option.pricingMode == 'FULL'
        ? option.pricePerBag
        : option.pricePerKg;
    final available = option.pricingMode == 'FULL'
        ? strings.maxBagWeightKg
        : strings.availableBagWeightKg;
    final minimum = option.pricingMode == 'FULL'
        ? _maximumEngagedWeight(option.existingId)
        : engagedGrams;
    final minimumWeight = NumberFormat.decimalPattern(locale)
        .format(minimum / 1_000);

    return Card(
      key: Key('edit-luggage-${option.luggageType}'),
      child: Column(
        children: [
          SwitchListTile(
            key: Key('edit-luggage-enabled-${option.luggageType}'),
            value: option.enabled,
            title: Text(typeLabel),
            subtitle: engaged ? Text(strings.activeBookingsLockOption) : null,
            onChanged: engaged
                ? null
                : (value) => setState(() {
                    option.enabled = value;
                    _dirty = true;
                  }),
          ),
          if (option.enabled)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    key: Key('edit-luggage-mode-${option.luggageType}'),
                    initialValue: option.pricingMode,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: strings.luggageType),
                    items: [
                      DropdownMenuItem(
                        value: 'FULL',
                        child: Text(strings.fullLuggageOption),
                      ),
                      DropdownMenuItem(
                        value: 'PER_KILO',
                        child: Text(strings.perKiloLuggageOption),
                      ),
                    ],
                    onChanged: engaged
                        ? null
                        : (value) {
                            if (value == null) return;
                            setState(() {
                              option.pricingMode = value;
                              _dirty = true;
                            });
                          },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: Key('edit-luggage-capacity-${option.luggageType}'),
                    controller: weightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                    ],
                    decoration: InputDecoration(labelText: available),
                    onChanged: (_) => setState(() => _dirty = true),
                    validator: (value) {
                      final grams = _parseGrams(value ?? '');
                      if (grams == null) return strings.invalidWeight;
                      if (engaged && grams < minimum) {
                        return strings.capacityCannotDecrease(minimumWeight);
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    key: Key('edit-luggage-price-${option.luggageType}'),
                    controller: priceController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                    ],
                    decoration: InputDecoration(
                      labelText: option.pricingMode == 'FULL'
                          ? strings.fullBagPrice
                          : strings.pricePerKgLabel,
                      prefixText: '€ ',
                    ),
                    onChanged: (_) => setState(() => _dirty = true),
                    validator: (value) => _parseCents(value ?? '') == null
                        ? strings.invalidPrice
                        : null,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
