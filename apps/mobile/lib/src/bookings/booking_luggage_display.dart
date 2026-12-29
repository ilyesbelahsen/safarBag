import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';
import 'booking.dart';

List<String> bookingLuggageDescriptions(
  Booking booking,
  AppLocalizations strings,
  String locale,
) {
  final weight = NumberFormat.decimalPattern(locale);
  if (booking.luggageLines.isEmpty) {
    return ['${weight.format(booking.grams / 1_000)} ${strings.kilogramsUnit}'];
  }

  return booking.luggageLines.map((line) {
    final type = switch (line.luggageType) {
      'HOLD' => strings.holdLuggage,
      'CABIN' => strings.cabinLuggage,
      'BACKPACK' => strings.backpackLuggage,
      _ => line.luggageType,
    };
    final quantity = line.pricingMode == 'FULL'
        ? strings.luggageComplete
        : '${weight.format((line.grams ?? booking.grams) / 1_000)} '
              '${strings.kilogramsUnit}';
    return '$type : $quantity';
  }).toList(growable: false);
}

String bookingLuggageSummary(
  Booking booking,
  AppLocalizations strings,
  String locale,
) => bookingLuggageDescriptions(booking, strings, locale).join(' · ');
