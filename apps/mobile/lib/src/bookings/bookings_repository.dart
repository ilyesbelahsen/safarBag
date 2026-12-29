import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';
import 'booking.dart';

class BookingActivitySummary {
  const BookingActivitySummary({
    required this.pendingBookingRequests,
    required this.unseenBookingResponses,
    required this.unreadMessages,
  });

  final int pendingBookingRequests;
  final int unseenBookingResponses;
  final int unreadMessages;

  int get tripBadgeCount => pendingBookingRequests + unseenBookingResponses;

  factory BookingActivitySummary.fromJson(Map<String, dynamic> json) {
    final pendingBookingRequests = json['pendingBookingRequests'];
    final unseenBookingResponses = json['unseenBookingResponses'];
    final unreadMessages = json['unreadMessages'];
    if (pendingBookingRequests is! int ||
        unseenBookingResponses is! int ||
        unreadMessages is! int ||
        pendingBookingRequests < 0 ||
        unseenBookingResponses < 0 ||
        unreadMessages < 0) {
      throw const FormatException(
        'The server returned an invalid activity summary.',
      );
    }
    return BookingActivitySummary(
      pendingBookingRequests: pendingBookingRequests,
      unseenBookingResponses: unseenBookingResponses,
      unreadMessages: unreadMessages,
    );
  }
}

class BookingPriceChanged implements Exception {
  const BookingPriceChanged(this.currentTotalAmountCents);

  final int currentTotalAmountCents;
}

abstract interface class BookingsRepository {
  Future<Booking> getById(String id);
  Future<BookingPage> list({
    required bool received,
    required int page,
    int limit = 20,
  });
  Future<List<Booking>> listAll({required bool received});
  Future<Booking> request(BookingRequestDraft draft);
  Future<Booking> accept(String id);
  Future<Booking> reject(String id);
  Future<Booking> cancel(String id);
  Future<Booking> refuseAtInspection(String id, String reason);
  Future<Booking> confirmPickup(String id);
  Future<Booking> confirmDelivery(String id, String code);
  Future<Booking> resendDeliveryCode(String id);
  Future<Booking> openDispute(String id, String reason);
  Future<void> markSentResponsesSeen(List<String> bookingIds);
  Future<BookingActivitySummary> activitySummary();
}

class ApiBookingsRepository implements BookingsRepository {
  ApiBookingsRepository(this._client);

  final ApiClient _client;

  @override
  Future<Booking> getById(String id) async {
    try {
      final response = await _client.dio.get<dynamic>('bookings/$id');
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException('The server returned an invalid booking.');
      }
      return Booking.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<BookingPage> list({
    required bool received,
    required int page,
    int limit = 20,
  }) async {
    try {
      final response = await _client.dio.get<dynamic>(
        received ? 'me/bookings/received' : 'me/bookings/sent',
        queryParameters: {'page': page, 'limit': limit},
      );
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException('The server returned invalid bookings.');
      }
      return BookingPage.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<List<Booking>> listAll({required bool received}) async {
    final bookings = <Booking>[];
    var page = 1;
    while (true) {
      final result = await list(received: received, page: page, limit: 50);
      if (result.page != page) {
        throw const FormatException(
          'The server did not advance the booking pagination.',
        );
      }
      bookings.addAll(result.bookings);
      if (!result.hasMore) return bookings;
      page++;
    }
  }

  @override
  Future<Booking> request(BookingRequestDraft draft) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'bookings',
        data: draft.toJson(),
      );
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException('The server returned an invalid booking.');
      }
      return Booking.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      final body = error.response?.data;
      if (error.response?.statusCode == 409 &&
          body is Map<String, dynamic> &&
          body['code'] == 'BOOKING_PRICE_CHANGED' &&
          body['currentTotalAmountCents'] is int) {
        throw BookingPriceChanged(body['currentTotalAmountCents'] as int);
      }
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<Booking> accept(String id) => _action(id, 'accept');

  @override
  Future<Booking> reject(String id) => _action(id, 'reject');

  @override
  Future<Booking> cancel(String id) => _action(id, 'cancel');

  @override
  Future<Booking> refuseAtInspection(String id, String reason) =>
      _action(id, 'refuse-at-inspection', data: {'reason': reason});

  @override
  Future<Booking> confirmPickup(String id) => _action(id, 'pickup');

  @override
  Future<Booking> resendDeliveryCode(String id) =>
      _action(id, 'delivery-code/resend');

  @override
  Future<Booking> confirmDelivery(String id, String code) =>
      _action(id, 'confirm-delivery', data: {'code': code});

  @override
  Future<Booking> openDispute(String id, String reason) =>
      _action(id, 'disputes', data: {'reason': reason});

  @override
  Future<void> markSentResponsesSeen(List<String> bookingIds) async {
    if (bookingIds.isEmpty) return;
    try {
      await _client.dio.post<dynamic>(
        'me/bookings/sent/mark-responses-seen',
        data: {'bookingIds': bookingIds},
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<BookingActivitySummary> activitySummary() async {
    try {
      final response = await _client.dio.get<dynamic>('me/activity-summary');
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException(
          'The server returned an invalid activity summary.',
        );
      }
      return BookingActivitySummary.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  Future<Booking> _action(
    String id,
    String action, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'bookings/$id/$action',
        data: data,
      );
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException('The server returned an invalid booking.');
      }
      return Booking.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }
}

final bookingsRepositoryProvider = Provider<BookingsRepository>(
  (ref) => ApiBookingsRepository(ref.watch(apiClientProvider)),
);

class MyBookings {
  const MyBookings({required this.sent, required this.received});

  final List<Booking> sent;
  final List<Booking> received;
}

final myBookingsProvider = FutureProvider.autoDispose<MyBookings>((ref) async {
  final repository = ref.watch(bookingsRepositoryProvider);
  final bookings = await Future.wait([
    repository.listAll(received: false),
    repository.listAll(received: true),
  ]);
  return MyBookings(sent: bookings[0], received: bookings[1]);
}, retry: noAutomaticApiRetry);

final bookingDetailProvider = FutureProvider.autoDispose
    .family<Booking, String>(
      (ref, id) => ref.watch(bookingsRepositoryProvider).getById(id),
    );

final activitySummaryProvider =
    FutureProvider.autoDispose<BookingActivitySummary>(
      (ref) => ref.watch(bookingsRepositoryProvider).activitySummary(),
    );

final bookingsPageProvider = FutureProvider.autoDispose
    .family<BookingPage, BookingPageKey>(
      (ref, key) => ref
          .watch(bookingsRepositoryProvider)
          .list(received: key.received, page: key.page),
    );
