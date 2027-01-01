import 'package:flutter_test/flutter_test.dart';
import 'package:safarbag_mobile/src/notifications/push_notifications_service.dart';

void main() {
  group('PushNotificationDestination', () {
    test('opens the matching conversation for a message notification', () {
      final destination = PushNotificationDestination.fromData({
        'type': 'MESSAGE_RECEIVED',
        'conversationId': 'conversation-123',
      });

      expect(destination?.route, '/messages/conversation-123');
    });

    test('opens the matching booking within its journey', () {
      final destination = PushNotificationDestination.fromData({
        'type': 'BOOKING_DISPUTE_RESOLVED',
        'bookingId': 'booking-123',
        'tripId': 'trip-456',
      });

      expect(destination?.route, '/journeys/trip-456?bookingId=booking-123');
    });

    test('opens the review form for a review invitation', () {
      final destination = PushNotificationDestination.fromData({
        'type': 'BOOKING_REVIEW_REQUESTED',
        'bookingId': 'booking-123',
        'tripId': 'trip-456',
      });

      expect(destination?.route, '/profile/reviews/new/booking-123');
    });

    test('rejects incomplete or unrelated notification data', () {
      expect(
        PushNotificationDestination.fromData({
          'type': 'MESSAGE_RECEIVED',
          'bookingId': 'booking-123',
        }),
        isNull,
      );
      expect(
        PushNotificationDestination.fromData({
          'type': 'OTHER',
          'tripId': 'trip-456',
          'bookingId': 'booking-123',
        }),
        isNull,
      );
    });
  });
}
