import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../auth/login_prompt.dart';
import '../auth/user_profile.dart';
import '../common/guest_action_notice.dart';
import '../common/identity_requirement_notice.dart';
import '../core/api_failure.dart';
import 'city_picker_screen.dart';
import 'geo_city_catalog.dart';
import 'trip.dart';
import 'trips_repository.dart';

class PublishTripScreen extends ConsumerStatefulWidget {
  const PublishTripScreen({super.key});

  @override
  ConsumerState<PublishTripScreen> createState() => _PublishTripScreenState();
}

class _PublishTripScreenState extends ConsumerState<PublishTripScreen> {
  static const _stepCount = 8;
  static final _flightNumberPattern = RegExp(r'^[A-Z0-9]{2,3}\d{1,4}[A-Z]?$');
  static final _pricePattern = RegExp(r'^\d+(?:[,.]\d{1,2})?$');

  final _formKey = GlobalKey<FormState>();
  final _flightController = TextEditingController();
  final _gramsController = TextEditingController();
  final _priceController = TextEditingController();
  DateTime _departureDate = DateUtils.dateOnly(
    DateTime.now().add(const Duration(days: 1)),
  );
  DateTime? _arrivalDate;
  TimeOfDay? _departureTime;
  TimeOfDay? _arrivalTime;
  GeoCity? _originCity;
  GeoCity? _destinationCity;
  String _luggageType = 'HOLD';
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
    _gramsController.dispose();
    _priceController.dispose();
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
      _instantBooking ||
      _flightController.text.trim().isNotEmpty ||
      _gramsController.text.trim().isNotEmpty ||
      _priceController.text.trim().isNotEmpty;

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
    if (_step == 0 ||
        _step == 1 ||
        _step == 3 ||
        _step == 4 ||
        _step == 5) {
      if (!(_formKey.currentState?.validate() ?? false)) return false;
    }

    if (_step == 2 &&
        (_departureTime == null || _arrivalTime == null)) {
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
              totalGrams: int.parse(_gramsController.text.trim()),
              luggageType: _luggageType,
              pricePerKgCents: _parseCents(_priceController.text.trim()),
              arrivalAt: _arrivalAt!,
              instantBooking: _instantBooking,
            ),
          );
      if (!mounted) return;
      ref.invalidate(myTripsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.tripPublished)));
      context.go('/my-trips');
    } catch (error) {
      if (mounted) {
        if (error is ApiFailure && error.statusCode == 400) {
          setState(() => _step = 2);
        }
        _showMessage(
          error is ApiFailure && error.statusCode == 403
              ? strings.publishIdentityNotice
              : strings.tripPublishFailed,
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
    final grams = int.tryParse(_gramsController.text.trim());
    final price = _priceController.text.trim();
    if (_originCity == null) return 0;
    if (_destinationCity == null || _originCity!.id == _destinationCity!.id) {
      return 1;
    }
    if (_departureTime == null || _arrivalTime == null) return 2;

    if (grams == null || grams <= 0 || grams > 2_147_483_647) return 3;
    if (!validFlightNumber) return 4;
    if (!_pricePattern.hasMatch(price)) return 5;
    return null;
  }

  int _parseCents(String value) {
    final parts = value.replaceAll(',', '.').split('.');
    final euros = int.parse(parts[0]);
    final cents = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
    return euros * 100 + cents;
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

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
            icon: Icons.trip_origin,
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
                icon: Icons.location_on_outlined,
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
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                '${strings.travelDate}: '
                '${DateFormat.yMMMd(locale).format(_departureDate)}',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('trip-time'),
              onPressed: _chooseTime,
              icon: const Icon(Icons.schedule),
              label: Text(
                '${strings.departureTime}: '
                '${_departureTime?.format(context) ?? strings.notSpecified}',
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('trip-arrival-date'),
              onPressed: _chooseArrivalDate,
              icon: const Icon(Icons.event_available_outlined),
              label: Text(
                '${strings.arrivalDate}: '
                '${DateFormat.yMMMd(locale).format(_arrivalDate ?? _departureDate)}',
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const Key('trip-arrival-time'),
              onPressed: _chooseArrivalTime,
              icon: const Icon(Icons.schedule_outlined),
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
              DropdownButtonFormField<String>(
                key: const Key('trip-luggage-type'),
                initialValue: _luggageType,
                decoration: InputDecoration(labelText: strings.luggageType),
                items: [
                  DropdownMenuItem(
                    value: 'HOLD',
                    child: Text(strings.holdLuggage),
                  ),
                  DropdownMenuItem(
                    value: 'CABIN',
                    child: Text(strings.cabinLuggage),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _luggageType = value;
                      _luggageTouched = true;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('trip-capacity'),
                controller: _gramsController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: strings.totalCapacityGrams,
                ),
                validator: (value) {
                  final grams = int.tryParse(value?.trim() ?? '');
                  return grams == null || grams <= 0 || grams > 2_147_483_647
                      ? strings.invalidWeight
                      : null;
                },
              ),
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
        return Form(
          key: _formKey,
          child: TextFormField(
            key: const Key('trip-price'),
            controller: _priceController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
            ],
            decoration: InputDecoration(
              labelText: strings.pricePerKgLabel,
              prefixText: '€ ',
            ),
            validator: (value) => _pricePattern.hasMatch(value?.trim() ?? '')
                ? null
                : strings.invalidPrice,
          ),
        );
      case 6:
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
    final capacityKg = (int.tryParse(_gramsController.text.trim()) ?? 0) / 1000;
    final priceCents = _priceController.text.trim().isEmpty
        ? 0
        : _parseCents(_priceController.text.trim());
    final price = NumberFormat.currency(
      locale: locale,
      symbol: '€',
    ).format(priceCents / 100);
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
                value: _luggageType == 'HOLD'
                    ? strings.holdLuggage
                    : strings.cabinLuggage,
                step: 3,
              ),
              _reviewLine(
                key: const Key('publish-edit-step-3-capacity'),
                label: strings.available,
                value:
                    '${capacityKg.toStringAsFixed(1)} kg '
                    '(${_gramsController.text.trim()} g)',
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
                label: strings.pricePerKgLabel,
                value: '$price / kg',
                step: 5,
              ),
              _reviewLine(
                key: const Key('publish-edit-step-6'),
                label: strings.instantBooking,
                value: _instantBooking ? strings.enabled : strings.disabled,
                step: 6,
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
    trailing: const Icon(Icons.edit_outlined),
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
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(strings.publishTrip),
          actions: [
            IconButton(
              key: const Key('publish-wizard-close'),
              tooltip: strings.close,
              onPressed: _requestClose,
              icon: const Icon(Icons.close),
            ),
          ],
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
                            OutlinedButton(
                              key: const Key('publish-wizard-previous'),
                              onPressed: _submitting ? null : _back,
                              child: Text(strings.publishWizardBack),
                            ),
                          const Spacer(),
                          FilledButton(
                            key: Key(
                              _step == _stepCount - 1
                                  ? 'publish-trip-submit'
                                  : 'publish-wizard-next',
                            ),
                            onPressed: _submitting
                                ? null
                                : _step == _stepCount - 1
                                ? _publish
                                : _continue,
                            child: _submitting
                                ? const CircularProgressIndicator()
                                : Text(
                                    _step == _stepCount - 1
                                        ? strings.publishTrip
                                        : strings.publishWizardContinue,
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
