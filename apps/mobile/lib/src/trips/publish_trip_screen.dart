import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../auth/auth_controller.dart';
import '../auth/login_prompt.dart';
import '../auth/user_profile.dart';
import '../common/guest_action_notice.dart';
import '../common/identity_requirement_notice.dart';
import '../core/api_failure.dart';
import '../theme/spacing.dart';
import 'city_picker_screen.dart';
import 'geo_city_catalog.dart';
import 'trip.dart';
import 'trips_repository.dart';

class _LuggageOptionForm {
  _LuggageOptionForm(this.luggageType, {this.enabled = false});

  final String luggageType;
  bool enabled;
  String pricingMode = 'PER_KILO';
  final maxGramsController = TextEditingController();
  final totalGramsController = TextEditingController();
  final pricePerBagController = TextEditingController();
  final pricePerKgController = TextEditingController();

  void dispose() {
    maxGramsController.dispose();
    totalGramsController.dispose();
    pricePerBagController.dispose();
    pricePerKgController.dispose();
  }
}

class PublishTripScreen extends ConsumerStatefulWidget {
  const PublishTripScreen({super.key});

  @override
  ConsumerState<PublishTripScreen> createState() => _PublishTripScreenState();
}

class _PublishTripScreenState extends ConsumerState<PublishTripScreen> {
  static const _stepCount = 7;
  static final _flightNumberPattern = RegExp(r'^[A-Z0-9]{2,3}\d{1,4}[A-Z]?$');
  static final _pricePattern = RegExp(r'^\d+(?:[,.]\d{1,2})?$');
  static final _weightPattern = RegExp(r'^\d+(?:[,.]\d{1,3})?$');

  final _formKey = GlobalKey<FormState>();
  final _flightController = TextEditingController();
  final List<_LuggageOptionForm> _luggageOptions = [
    _LuggageOptionForm('HOLD', enabled: true),
    _LuggageOptionForm('CABIN'),
    _LuggageOptionForm('BACKPACK'),
  ];
  DateTime _departureDate = DateUtils.dateOnly(
    DateTime.now().add(const Duration(days: 1)),
  );
  DateTime? _arrivalDate;
  TimeOfDay? _departureTime;
  TimeOfDay? _arrivalTime;
  GeoCity? _originCity;
  GeoCity? _destinationCity;
  bool _instantBooking = false;
  int _step = 0;
  bool _dateTouched = false;
  bool _timeTouched = false;
  bool _arrivalDateTouched = false;
  bool _luggageTouched = false;
  bool _submitting = false;
  bool _closing = false;
  String? _stepError;

  @override
  void dispose() {
    _flightController.dispose();
    for (final option in _luggageOptions) {
      option.dispose();
    }
    super.dispose();
  }

  bool get _hasInput =>
      _originCity != null ||
      _destinationCity != null ||
      _dateTouched ||
      _timeTouched ||
      _arrivalTime != null ||
      _arrivalDateTouched ||
      _luggageTouched ||
      _luggageOptions.any((option) => option.enabled) ||
      _instantBooking ||
      _flightController.text.trim().isNotEmpty;

  DateTime? get _departureAt {
    final departureTime = _departureTime;
    if (departureTime == null) return null;
    return DateTime(
      _departureDate.year,
      _departureDate.month,
      _departureDate.day,
      departureTime.hour,
      departureTime.minute,
    );
  }

  DateTime? get _arrivalAt {
    final arrivalTime = _arrivalTime;
    final arrivalDate = _arrivalDate ?? _departureDate;
    if (arrivalTime == null) return null;
    return DateTime(
      arrivalDate.year,
      arrivalDate.month,
      arrivalDate.day,
      arrivalTime.hour,
      arrivalTime.minute,
    );
  }

  String get _normalizedFlightNumber => _flightController.text
      .trim()
      .replaceAll(RegExp(r'[\s-]'), '')
      .toUpperCase();

  Future<void> _chooseDate() async {
    final initial = _departureDate.toIso8601String().substring(0, 10);
    final selected = await context.push<DateTime>(
      '/trip-date?initial=$initial&allowPreviousDay=true',
    );
    if (selected != null && mounted) {
      setState(() {
        _departureDate = selected;
        _dateTouched = true;
        _stepError = null;
      });
    }
  }

  Future<void> _chooseTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _departureTime ?? const TimeOfDay(hour: 12, minute: 0),
    );
    if (selected != null && mounted) {
      setState(() {
        _departureTime = selected;
        _timeTouched = true;
        _stepError = null;
      });
    }
  }

  Future<void> _chooseArrivalDate() async {
    final initial = (_arrivalDate ?? _departureDate)
        .toIso8601String()
        .substring(0, 10);
    final selected = await context.push<DateTime>(
      '/trip-date?initial=$initial&allowPreviousDay=true',
    );
    if (selected != null && mounted) {
      setState(() {
        _arrivalDate = selected;
        _arrivalDateTouched = true;
        _stepError = null;
      });
    }
  }

  Future<void> _chooseArrivalTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _arrivalTime ?? const TimeOfDay(hour: 12, minute: 0),
    );
    if (selected != null && mounted) {
      setState(() {
        _arrivalTime = selected;
        _stepError = null;
      });
    }
  }

  bool _validateStep() {
    final strings = AppLocalizations.of(context);
    if (_step == 0 || _step == 1 || _step == 4) {
      if (!(_formKey.currentState?.validate() ?? false)) return false;
    }

    if (_step == 3) {
      if (!_luggageOptions.any((option) => option.enabled)) {
        setState(() => _stepError = strings.enableAtLeastOneLuggageOption);
        return false;
      }
      if (!(_formKey.currentState?.validate() ?? false)) return false;
    }

    if (_step == 2 && (_departureTime == null || _arrivalTime == null)) {
      setState(() => _stepError = strings.tripTimesRequired);
      return false;
    }

    if (_step == 1 && _originCity?.id == _destinationCity?.id) {
      setState(() => _stepError = strings.sameCities);
      return false;
    }
    setState(() => _stepError = null);
    return true;
  }

  void _continue() {
    if (!_validateStep()) return;
    setState(() {
      _step++;
      _stepError = null;
    });
  }

  void _back() {
    if (_step == 0) {
      _requestClose();
      return;
    }
    setState(() {
      _step--;
      _stepError = null;
    });
  }

  Future<void> _requestClose() async {
    if (_closing || !mounted) return;
    _closing = true;
    if (_hasInput) {
      final strings = AppLocalizations.of(context);
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(strings.publishWizardCloseConfirmation),
          content: Text(strings.publishWizardCloseMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.publishWizardKeepEditing),
            ),
            FilledButton(
              key: const Key('publish-wizard-discard'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.publishWizardDiscard),
            ),
          ],
        ),
      );
      if (discard != true || !mounted) {
        _closing = false;
        return;
      }
    }
    context.go('/home');
  }

  Future<void> _publish() async {
    final strings = AppLocalizations.of(context);
    final invalidStep = _firstInvalidStep();
    if (invalidStep != null) {
      setState(() {
        _step = invalidStep;
        _stepError = invalidStep == 1 && _originCity?.id == _destinationCity?.id
            ? strings.sameCities
            : null;
      });
      return;
    }

    final user = ref.read(authControllerProvider).value;
    if (user == null) {
      await requireSignIn(context, ref);
      return;
    }
    if (user.identityStatus != 'VERIFIED') {
      _showMessage(strings.publishIdentityNotice);
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref
          .read(tripsRepositoryProvider)
          .create(
            TripDraft(
              originCityId: _originCity!.id,
              destinationCityId: _destinationCity!.id,
              departureAt: _departureAt!,
              flightNumber: _normalizedFlightNumber,
              luggageOptions: _luggageOptions
                  .where((option) => option.enabled)
                  .map(
                    (option) => TripLuggageOptionDraft(
                      luggageType: option.luggageType,
                      pricingMode: option.pricingMode,
                      maxGrams: option.pricingMode == 'FULL'
                          ? _parseKilograms(option.maxGramsController.text)
                          : null,
                      totalGrams: option.pricingMode == 'PER_KILO'
                          ? _parseKilograms(option.totalGramsController.text)
                          : null,
                      pricePerBagCents: option.pricingMode == 'FULL'
                          ? _parseCents(option.pricePerBagController.text)
                          : null,
                      pricePerKgCents: option.pricingMode == 'PER_KILO'
                          ? _parseCents(option.pricePerKgController.text)
                          : null,
                    ),
                  )
                  .toList(growable: false),
              arrivalAt: _arrivalAt!,
              instantBooking: _instantBooking,
            ),
          );
      if (!mounted) return;
      ref.invalidate(myTripsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.tripPublished)));
      context.go('/my-trips');
    } catch (error, stackTrace) {
      if (mounted) {
        if (error is! ApiFailure) {
          debugPrint(
            'Trip publication failed before a valid API response: '
            '${error.runtimeType}: $error\n$stackTrace',
          );
        }
        final message = error is ApiFailure && error.statusCode == 403
            ? strings.publishIdentityNotice
            : strings.tripPublishFailed;
        final diagnostic = switch (error) {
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
            ].join('\n'),
          _ => error.runtimeType.toString(),
        };
        _showMessage(
          kDebugMode && diagnostic.isNotEmpty
              ? '$message\n$diagnostic'
              : message,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  int? _firstInvalidStep() {
    final validFlightNumber = _flightNumberPattern.hasMatch(
      _normalizedFlightNumber,
    );
    if (_originCity == null) return 0;
    if (_destinationCity == null || _originCity!.id == _destinationCity!.id) {
      return 1;
    }
    if (_departureTime == null || _arrivalTime == null) return 2;

    if (!_hasValidLuggageOptions) return 3;
    if (!validFlightNumber) return 4;
    return null;
  }

  bool get _hasValidLuggageOptions {
    final enabled = _luggageOptions.where((option) => option.enabled);
    if (enabled.isEmpty) return false;
    return enabled.every((option) {
      final weight = option.pricingMode == 'FULL'
          ? option.maxGramsController.text
          : option.totalGramsController.text;
      final price = option.pricingMode == 'FULL'
          ? option.pricePerBagController.text
          : option.pricePerKgController.text;
      return _parseKilograms(weight) != null && _tryParseCents(price) != null;
    });
  }

  int? _parseKilograms(String value) {
    final normalized = value.trim().replaceAll(',', '.');
    if (!_weightPattern.hasMatch(normalized)) return null;
    final parts = normalized.split('.');
    final kilograms = int.tryParse(parts[0]);
    final grams = parts.length == 1
        ? 0
        : int.tryParse(parts[1].padRight(3, '0'));
    if (kilograms == null || grams == null) return null;
    final totalGrams = kilograms * 1_000 + grams;
    return totalGrams > 0 && totalGrams <= 2_147_483_647 ? totalGrams : null;
  }

  int _parseCents(String value) {
    return _tryParseCents(value)!;
  }

  int? _tryParseCents(String value) {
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _luggageTypeLabel(AppLocalizations strings, String type) =>
      switch (type) {
        'HOLD' => strings.holdLuggage,
        'CABIN' => strings.cabinLuggage,
        'BACKPACK' => strings.backpackLuggage,
        _ => type,
      };

  Widget _buildLuggageOptionCard(
    AppLocalizations strings,
    _LuggageOptionForm option,
  ) {
    final typeLabel = _luggageTypeLabel(strings, option.luggageType);
    return Card(
      key: Key('trip-luggage-card-${option.luggageType}'),
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          SwitchListTile(
            key: Key('trip-luggage-enabled-${option.luggageType}'),
            value: option.enabled,
            title: Text(typeLabel),
            subtitle: Text(strings.enableLuggageOption),
            onChanged: (enabled) => setState(() {
              option.enabled = enabled;
              _luggageTouched = true;
              _stepError = null;
            }),
          ),
          if (option.enabled)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    key: Key('trip-luggage-mode-${option.luggageType}'),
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
                    onChanged: (mode) {
                      if (mode != null) {
                        setState(() {
                          option.pricingMode = mode;
                          _luggageTouched = true;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: Key(
                      option.pricingMode == 'FULL'
                          ? 'trip-luggage-max-${option.luggageType}'
                          : 'trip-luggage-available-${option.luggageType}',
                    ),
                    controller: option.pricingMode == 'FULL'
                        ? option.maxGramsController
                        : option.totalGramsController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                    ],
                    decoration: InputDecoration(
                      labelText: option.pricingMode == 'FULL'
                          ? strings.maxBagWeightKg
                          : strings.availableBagWeightKg,
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (value) => _parseKilograms(value ?? '') == null
                        ? strings.invalidWeight
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: Key('trip-luggage-price-${option.luggageType}'),
                    controller: option.pricingMode == 'FULL'
                        ? option.pricePerBagController
                        : option.pricePerKgController,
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
                    onChanged: (_) => setState(() {}),
                    validator: (value) => _tryParseCents(value ?? '') == null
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

  String _stepTitle(AppLocalizations strings) => switch (_step) {
    0 => strings.publishStepOriginTitle,
    1 => strings.publishStepDestinationTitle,
    2 => strings.publishStepScheduleTitle,
    3 => strings.publishStepLuggageTitle,
    4 => strings.publishStepFlightTitle,
    5 => strings.publishStepInstantBookingTitle,
    _ => strings.publishStepReviewTitle,
  };

  Widget _buildStep(
    AppLocalizations strings,
    String languageCode,
    String locale,
    UserProfile? user,
  ) {
    switch (_step) {
      case 0:
        return Form(
          key: _formKey,
          child: CitySelectorField(
            fieldKey: const Key('trip-origin'),
            label: strings.departureCity,
            icon: AppIcons.location,
            city: _originCity,
            onSelected: (city) => setState(() {
              _originCity = city;
              _stepError = null;
            }),
          ),
        );
      case 1:
        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CitySelectorField(
                fieldKey: const Key('trip-destination'),
                label: strings.arrivalCity,
                icon: AppIcons.location,
                city: _destinationCity,
                onSelected: (city) => setState(() {
                  _destinationCity = city;
                  _stepError = null;
                }),
              ),
              if (_stepError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _stepError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              key: const Key('trip-date'),
              onPressed: _chooseDate,
              icon: const Icon(AppIcons.calendar),
              label: Text(
                '${strings.travelDate}: '
                '${DateFormat.yMMMd(locale).format(_departureDate)}',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('trip-time'),
              onPressed: _chooseTime,
              icon: const Icon(AppIcons.clock),
              label: Text(
                '${strings.departureTime}: '
                '${_departureTime?.format(context) ?? strings.notSpecified}',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('trip-arrival-date'),
              onPressed: _chooseArrivalDate,
              icon: const Icon(AppIcons.calendarCheck),
              label: Text(
                '${strings.arrivalDate}: '
                '${DateFormat.yMMMd(locale).format(_arrivalDate ?? _departureDate)}',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('trip-arrival-time'),
              onPressed: _chooseArrivalTime,
              icon: const Icon(AppIcons.clock),
              label: Text(
                '${strings.arrivalTime}: '
                '${_arrivalTime?.format(context) ?? strings.notSpecified}',
              ),
            ),
            if (_stepError != null) ...[
              const SizedBox(height: 8),
              Text(
                _stepError!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        );
      case 3:
        return Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final option in _luggageOptions)
                _buildLuggageOptionCard(strings, option),
              if (_stepError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _stepError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
            ],
          ),
        );
      case 4:
        return Form(
          key: _formKey,
          child: TextFormField(
            key: const Key('trip-flight-number'),
            controller: _flightController,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            maxLength: 20,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9 -]')),
            ],
            decoration: InputDecoration(
              labelText: strings.flightNumberLabel,
              helperText: strings.flightNumberFormatHint,
            ),
            validator: (value) =>
                _flightNumberPattern.hasMatch(
                  (value ?? '')
                      .trim()
                      .replaceAll(RegExp(r'[\s-]'), '')
                      .toUpperCase(),
                )
                ? null
                : strings.invalidFlightNumber,
          ),
        );
      case 5:
        return CheckboxListTile(
          key: const Key('trip-instant-booking'),
          contentPadding: EdgeInsets.zero,
          value: _instantBooking,
          onChanged: (enabled) =>
              setState(() => _instantBooking = enabled ?? false),
          title: Text(strings.instantBooking),
          subtitle: Text(strings.instantBookingDescription),
          controlAffinity: ListTileControlAffinity.leading,
        );
      default:
        return _buildReview(strings, languageCode, locale, user);
    }
  }

  Widget _buildReview(
    AppLocalizations strings,
    String languageCode,
    String locale,
    UserProfile? user,
  ) {
    final departure = _departureAt == null
        ? strings.notSpecified
        : DateFormat.yMMMd(locale).add_jm().format(_departureAt!);
    final arrival = _arrivalAt == null
        ? strings.notSpecified
        : DateFormat.yMMMd(locale).add_jm().format(_arrivalAt!);
    final luggageSummary = _luggageOptions
        .where((option) => option.enabled)
        .map((option) {
          final weight = _parseKilograms(
            option.pricingMode == 'FULL'
                ? option.maxGramsController.text
                : option.totalGramsController.text,
          )!;
          final price = NumberFormat.currency(locale: locale, symbol: '€')
              .format(
                _parseCents(
                      option.pricingMode == 'FULL'
                          ? option.pricePerBagController.text
                          : option.pricePerKgController.text,
                    ) /
                    100,
              );
          final mode = option.pricingMode == 'FULL'
              ? strings.fullLuggageOption
              : strings.perKiloLuggageOption;
          final weightLabel = NumberFormat.decimalPattern(locale)
              .format(weight / 1_000);
          final priceLabel = option.pricingMode == 'FULL'
              ? price
              : '$price / kg';
          return '${_luggageTypeLabel(strings, option.luggageType)} · '
              '$mode · $weightLabel kg · $priceLabel';
        })
        .join('\n');
    final origin = _originCity?.displayName(languageCode) ?? '';
    final destination = _destinationCity?.displayName(languageCode) ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          strings.publishWizardReview,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          strings.publishWizardEditHint,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              _reviewLine(
                key: const Key('publish-edit-step-0'),
                label: strings.departureCity,
                value: origin,
                step: 0,
              ),
              _reviewLine(
                key: const Key('publish-edit-step-1'),
                label: strings.arrivalCity,
                value: destination,
                step: 1,
              ),
              _reviewLine(
                key: const Key('publish-edit-step-2-date'),
                label: strings.travelDate,
                value: departure,
                step: 2,
              ),
              _reviewLine(
                key: const Key('publish-edit-step-2-time'),
                label: strings.departureTime,
                value: _departureTime?.format(context) ?? strings.notSpecified,
                step: 2,
              ),
              _reviewLine(
                key: const Key('publish-edit-step-2-arrival'),
                label: strings.arrivalTime,
                value: arrival,
                step: 2,
              ),
              _reviewLine(
                key: const Key('publish-edit-step-3-luggage'),
                label: strings.luggageType,
                value: luggageSummary,
                step: 3,
              ),
              _reviewLine(
                key: const Key('publish-edit-step-4'),
                label: strings.flightNumberLabel,
                value: _normalizedFlightNumber,
                step: 4,
              ),
              _reviewLine(
                key: const Key('publish-edit-step-5'),
                label: strings.instantBooking,
                value: _instantBooking ? strings.enabled : strings.disabled,
                step: 5,
              ),
            ],
          ),
        ),
        if (user == null) ...[
          const SizedBox(height: 12),
          GuestActionNotice(message: strings.guestPublishNotice),
        ] else if (user.identityStatus != 'VERIFIED') ...[
          const SizedBox(height: 12),
          IdentityRequirementNotice(message: strings.publishIdentityNotice),
        ],
      ],
    );
  }

  Widget _reviewLine({
    required Key key,
    required String label,
    required String value,
    required int step,
  }) => ListTile(
    key: key,
    title: Text(label),
    subtitle: Text(value),
    trailing: const Icon(AppIcons.edit),
    onTap: () => setState(() {
      _step = step;
      _stepError = null;
    }),
  );

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value;
    final languageCode = Localizations.localeOf(context).languageCode;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _requestClose();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('publish-wizard-back'),
            tooltip: strings.publishWizardBack,
            onPressed: _back,
            icon: Icon(AppIcons.back(context)),
          ),
          title: Text(_stepTitle(strings)),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(4),
            child: Semantics(
              label: strings.publishStepProgress(
                (_step + 1).toString(),
                _stepCount.toString(),
              ),
              child: LinearProgressIndicator(value: (_step + 1) / _stepCount),
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      20,
                      12,
                      20,
                      0,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        strings.publishStepProgress(
                          (_step + 1).toString(),
                          _stepCount.toString(),
                        ),
                        key: const Key('publish-wizard-step'),
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: _buildStep(strings, languageCode, locale, user),
                    ),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                      child: Row(
                        children: [
                          if (_step > 0)
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: IconButton.outlined(
                                  key: const Key('publish-wizard-previous'),
                                  tooltip: strings.publishWizardBack,
                                  onPressed: _submitting ? null : _back,
                                  icon: Icon(AppIcons.back(context)),
                                ),
                              ),
                            ),
                          if (_step > 0) const SizedBox(width: AppSpacing.sm),
                          if (_step == _stepCount - 1)
                            Expanded(
                              child: FilledButton(
                                key: const Key('publish-trip-submit'),
                                onPressed: _submitting ? null : _publish,
                                child: _submitting
                                    ? const CircularProgressIndicator()
                                    : Text(strings.publishTrip),
                              ),
                            )
                          else
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: IconButton.filled(
                                  key: const Key('publish-wizard-next'),
                                  tooltip: strings.publishWizardContinue,
                                  onPressed: _submitting ? null : _continue,
                                  icon: Icon(AppIcons.forward(context)),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
