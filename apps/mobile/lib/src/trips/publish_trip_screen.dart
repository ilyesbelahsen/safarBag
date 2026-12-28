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
import 'trip.dart';
import 'trips_repository.dart';

class PublishTripScreen extends ConsumerStatefulWidget {
  const PublishTripScreen({super.key});

  @override
  ConsumerState<PublishTripScreen> createState() => _PublishTripScreenState();
}

class _PublishTripScreenState extends ConsumerState<PublishTripScreen> {
  final _formKey = GlobalKey<FormState>();
  final _originController = TextEditingController();
  final _destinationController = TextEditingController();
  final _flightController = TextEditingController();
  final _gramsController = TextEditingController();
  final _priceController = TextEditingController();
  DateTime _departureDate = DateUtils.dateOnly(
    DateTime.now().add(const Duration(days: 1)),
  );
  TimeOfDay _departureTime = const TimeOfDay(hour: 12, minute: 0);
  String _luggageType = 'HOLD';
  bool _submitting = false;

  @override
  void dispose() {
    _originController.dispose();
    _destinationController.dispose();
    _flightController.dispose();
    _gramsController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDatePicker(
      context: context,
      locale: Localizations.localeOf(context),
      initialDate: _departureDate.isBefore(today) ? today : _departureDate,
      firstDate: today,
      lastDate: DateTime(today.year + 2),
    );
    if (selected != null && mounted) {
      setState(() => _departureDate = selected);
    }
  }

  Future<void> _chooseTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _departureTime,
    );
    if (selected != null && mounted) {
      setState(() => _departureTime = selected);
    }
  }

  Future<void> _publish() async {
    final strings = AppLocalizations.of(context);
    final user = ref.read(authControllerProvider).value;
    if (user != null && user.identityStatus != 'VERIFIED') {
      _showMessage(strings.publishIdentityNotice);
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final grams = int.parse(_gramsController.text.trim());
    final priceCents = _parseCents(_priceController.text.trim());
    final departureAt = DateTime(
      _departureDate.year,
      _departureDate.month,
      _departureDate.day,
      _departureTime.hour,
      _departureTime.minute,
    );
    if (!departureAt.isAfter(DateTime.now())) {
      _showMessage(strings.departureMustBeFuture);
      return;
    }
    if (user == null) {
      await requireSignIn(context, ref);
      return;
    }

    setState(() => _submitting = true);
    try {
      await ref
          .read(tripsRepositoryProvider)
          .create(
            TripDraft(
              originCity: _originController.text.trim(),
              destinationCity: _destinationController.text.trim(),
              departureAt: departureAt,
              flightNumber: _flightController.text.trim().isEmpty
                  ? null
                  : _flightController.text.trim(),
              totalGrams: grams,
              luggageType: _luggageType,
              pricePerKgCents: priceCents,
            ),
          );
      if (!mounted) return;
      ref.invalidate(myTripsProvider);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(strings.tripPublished)));
      context.go('/my-trips');
    } catch (error) {
      if (mounted) {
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

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  int _parseCents(String value) {
    final normalized = value.replaceAll(',', '.');
    final parts = normalized.split('.');
    final euros = int.parse(parts[0]);
    final cents = parts.length == 1 ? 0 : int.parse(parts[1].padRight(2, '0'));
    return euros * 100 + cents;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value;
    final verified = user?.identityStatus == 'VERIFIED';
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Scaffold(
      appBar: AppBar(title: Text(strings.publishTrip)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (!verified) ...[
                  if (user == null)
                    GuestActionNotice(message: strings.guestPublishNotice)
                  else
                    IdentityRequirementNotice(
                      message: strings.publishIdentityNotice,
                    ),
                  const SizedBox(height: 12),
                ],
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        key: const Key('trip-origin'),
                        controller: _originController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: strings.departureCity,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? strings.requiredField
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('trip-destination'),
                        controller: _destinationController,
                        textCapitalization: TextCapitalization.words,
                        decoration: InputDecoration(
                          labelText: strings.arrivalCity,
                        ),
                        validator: (value) =>
                            value == null || value.trim().isEmpty
                            ? strings.requiredField
                            : null,
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('trip-date'),
                        onPressed: _chooseDate,
                        icon: const Icon(Icons.calendar_month_outlined),
                        label: Text(
                          '${strings.travelDate}: '
                          '${DateFormat.yMMMd(locale).format(_departureDate)}',
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: const Key('trip-time'),
                        onPressed: _chooseTime,
                        icon: const Icon(Icons.schedule),
                        label: Text(
                          '${strings.departureTime}: '
                          '${_departureTime.format(context)}',
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('trip-flight-number'),
                        controller: _flightController,
                        textCapitalization: TextCapitalization.characters,
                        maxLength: 20,
                        decoration: InputDecoration(
                          labelText: strings.flightNumberOptional,
                        ),
                      ),
                      TextFormField(
                        key: const Key('trip-capacity'),
                        controller: _gramsController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: InputDecoration(
                          labelText: strings.totalCapacityGrams,
                        ),
                        validator: (value) {
                          final grams = int.tryParse(value?.trim() ?? '');
                          return grams == null ||
                                  grams <= 0 ||
                                  grams > 2_147_483_647
                              ? strings.invalidWeight
                              : null;
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        key: const Key('trip-luggage-type'),
                        initialValue: _luggageType,
                        decoration: InputDecoration(
                          labelText: strings.luggageType,
                        ),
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
                            setState(() => _luggageType = value);
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('trip-price'),
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
                        ],
                        decoration: InputDecoration(
                          labelText: strings.pricePerKgLabel,
                          prefixText: '€ ',
                        ),
                        validator: (value) {
                          final price = value?.trim() ?? '';
                          return RegExp(r'^\d+(?:[,.]\d{1,2})?$')
                                  .hasMatch(price)
                              ? null
                              : strings.invalidPrice;
                        },
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        key: const Key('publish-trip-submit'),
                        onPressed: (user != null && !verified) || _submitting
                            ? null
                            : _publish,
                        child: _submitting
                            ? const CircularProgressIndicator()
                            : Text(strings.publishTrip),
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
}
