import 'package:flutter_test/flutter_test.dart';
import 'package:safarbag_mobile/src/trips/trip.dart';

void main() {
  test('decodes luggage options as typed trip options', () {
    final trip = Trip.fromJson({
      'id': 'trip-1',
      'originCity': 'Paris',
      'destinationCity': 'Lyon',
      'departureAt': '2027-01-10T12:00:00.000Z',
      'totalGrams': 10_000,
      'remainingGrams': 10_000,
      'luggageType': 'HOLD',
      'pricePerKgCents': 1_000,
      'luggageOptions': [
        {
          'id': 'option-1',
          'luggageType': 'HOLD',
          'pricingMode': 'PER_KILO',
          'totalGrams': 10_000,
          'remainingGrams': 10_000,
          'pricePerKgCents': 1_000,
          'isBooked': false,
        },
      ],
    });

    expect(trip.luggageOptions, hasLength(1));
    expect(trip.luggageOptions.single, isA<TripLuggageOption>());
    expect(trip.luggageOptions.single.id, 'option-1');
  });

  test('decodes public travelers from older booking responses', () {
    final traveler = PublicTraveler.fromJson({
      'id': 'traveler-1',
      'identityVerified': true,
      'profilePhotoAvailable': false,
    });

    expect(traveler.rating, isNull);
    expect(traveler.reviewCount, 0);
  });
}
