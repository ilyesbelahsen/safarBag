import 'package:flutter_test/flutter_test.dart';
import 'package:safarbag_mobile/src/bookings/booking.dart';

void main() {
  Booking bookingWithStatus(String status) => Booking(
    id: 'booking-id',
    tripId: 'trip-id',
    grams: 1000,
    declaredValueCents: 0,
    status: status,
    expiresAt: null,
    createdAt: DateTime.utc(2027),
    items: const [],
    recipient: null,
    trip: BookingTrip(
      originCity: 'Paris',
      destinationCity: 'Lyon',
      departureAt: DateTime.utc(2026),
      luggageType: 'HOLD',
      pricePerKgCents: 1000,
    ),
  );

  test('unfinished bookings keep a departed journey upcoming', () {
    for (final status in [
      'REQUESTED',
      'ACCEPTED',
      'PAID',
      'PICKED_UP',
      'DISPUTED',
    ]) {
      expect(bookingWithStatus(status).hasUnfinishedTripWork, isTrue);
    }
  });

  test('delivered and terminal bookings do not keep a journey upcoming', () {
    for (final status in [
      'DELIVERED',
      'TRANSFERRED',
      'CLOSED',
      'REJECTED',
      'EXPIRED',
      'CANCELLED',
      'REFUSED_AT_INSPECTION',
      'REFUNDED',
    ]) {
      expect(bookingWithStatus(status).hasUnfinishedTripWork, isFalse);
    }
  });
}
