import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';
import 'trip.dart';
import 'trip_search_query.dart';

class TripSearchPage {
  const TripSearchPage({
    required this.trips,
    required this.page,
    required this.totalPages,
  });

  final List<Trip> trips;
  final int page;
  final int totalPages;

  bool get hasMore => page < totalPages;
}

abstract interface class TripsRepository {
  Future<TripSearchPage> search(TripSearchQuery query);
  Future<Trip> getById(String id);
  Future<Trip> create(TripDraft draft);
  Future<List<Trip>> findMine();
  Future<Trip> cancel(String id);
}

class ApiTripsRepository implements TripsRepository {
  ApiTripsRepository(this._client);

  final ApiClient _client;

  @override
  Future<TripSearchPage> search(TripSearchQuery query) async {
    try {
      final response = await _client.dio.get<dynamic>(
        'trips/search',
        queryParameters: query.toQueryParameters(),
      );
      final body = response.data;
      if (body is! Map<String, dynamic> ||
          body['data'] is! List<dynamic> ||
          body['pagination'] is! Map<String, dynamic>) {
        throw const FormatException(
          'The server returned invalid search results.',
        );
      }
      final pagination = body['pagination'] as Map<String, dynamic>;
      final page = pagination['page'];
      final totalPages = pagination['totalPages'];
      if (page is! int || totalPages is! int) {
        throw const FormatException('The server returned invalid pagination.');
      }
      return TripSearchPage(
        trips: (body['data'] as List<dynamic>)
            .map((item) => Trip.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
        page: page,
        totalPages: totalPages,
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<Trip> getById(String id) async {
    try {
      final response = await _client.dio.get<dynamic>('trips/$id');
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('The server returned an invalid trip.');
      }
      return Trip.fromJson(body);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<Trip> create(TripDraft draft) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'trips',
        data: draft.toJson(),
      );
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('The server returned an invalid trip.');
      }
      return Trip.fromJson(body);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<List<Trip>> findMine() async {
    try {
      final response = await _client.dio.get<dynamic>('me/trips');
      if (response.data is! List<dynamic>) {
        throw const FormatException('The server returned invalid trips.');
      }
      return (response.data as List<dynamic>)
          .map((item) => Trip.fromJson(item as Map<String, dynamic>))
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<Trip> cancel(String id) async {
    try {
      final response = await _client.dio.post<dynamic>('trips/$id/cancel');
      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const FormatException('The server returned an invalid trip.');
      }
      return Trip.fromJson(body);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }
}

final tripSearchProvider = FutureProvider.autoDispose
    .family<TripSearchPage, TripSearchQuery>(
      (ref, query) => ref.watch(tripsRepositoryProvider).search(query),
    );

final tripDetailProvider = FutureProvider.autoDispose.family<Trip, String>(
  (ref, id) => ref.watch(tripsRepositoryProvider).getById(id),
);

final myTripsProvider = FutureProvider.autoDispose<List<Trip>>(
  (ref) => ref.watch(tripsRepositoryProvider).findMine(),
);

final tripsRepositoryProvider = Provider<TripsRepository>(
  (ref) => ApiTripsRepository(ref.watch(apiClientProvider)),
);
