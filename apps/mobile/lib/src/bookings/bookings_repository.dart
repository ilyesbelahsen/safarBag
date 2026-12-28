import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';
import 'booking.dart';

abstract interface class BookingsRepository {
  Future<BookingPage> list({required bool received, required int page});
  Future<Booking> request(BookingRequestDraft draft);
  Future<Booking> accept(String id);
  Future<Booking> reject(String id);
  Future<Booking> cancel(String id);
}

class ApiBookingsRepository implements BookingsRepository {
  ApiBookingsRepository(this._client);

  final ApiClient _client;

  @override
  Future<BookingPage> list({required bool received, required int page}) async {
    try {
      final response = await _client.dio.get<dynamic>(
        received ? 'me/bookings/received' : 'me/bookings/sent',
        queryParameters: {'page': page, 'limit': 20},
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
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<Booking> accept(String id) => _action(id, 'accept');

  @override
  Future<Booking> reject(String id) => _action(id, 'reject');

  @override
  Future<Booking> cancel(String id) => _action(id, 'cancel');

  Future<Booking> _action(String id, String action) async {
    try {
      final response = await _client.dio.post<dynamic>('bookings/$id/$action');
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

final bookingsPageProvider = FutureProvider.autoDispose
    .family<BookingPage, BookingPageKey>(
      (ref, key) => ref
          .watch(bookingsRepositoryProvider)
          .list(received: key.received, page: key.page),
    );
