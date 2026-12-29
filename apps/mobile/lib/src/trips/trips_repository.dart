import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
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
    required this.total,
  });

  final List<Trip> trips;
  final int page;
  final int totalPages;
  final int total;

  bool get hasMore => page < totalPages;
}

enum TripListFilter { upcoming, past, cancelled }

extension TripListFilterApiValue on TripListFilter {
  String get apiValue => switch (this) {
    TripListFilter.upcoming => 'UPCOMING',
    TripListFilter.past => 'PAST',
    TripListFilter.cancelled => 'CANCELLED',
  };
}

class MyTripsSummary {
  const MyTripsSummary({
    required this.estimatedEarningsCents,
    required this.totalTrips,
  });

  final int estimatedEarningsCents;
  final int totalTrips;

  factory MyTripsSummary.fromJson(Map<String, dynamic> json) {
    final estimatedEarningsCents = json['estimatedEarningsCents'];
    final totalTrips = json['totalTrips'];
    if (estimatedEarningsCents is! int || totalTrips is! int) {
      throw const FormatException(
        'The server returned an invalid trip summary.',
      );
    }
    return MyTripsSummary(
      estimatedEarningsCents: estimatedEarningsCents,
      totalTrips: totalTrips,
    );
  }
}

class MyTripsPage {
  const MyTripsPage({required this.trips, required this.summary});

  final List<Trip> trips;
  final MyTripsSummary summary;

  factory MyTripsPage.fromJson(Map<String, dynamic> json) {
    final data = json['data'];
    final summary = json['summary'];
    if (data is! List<dynamic> || summary is! Map<String, dynamic>) {
      throw const FormatException('The server returned invalid trips.');
    }
    return MyTripsPage(
      trips: data
          .map((item) => Trip.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      summary: MyTripsSummary.fromJson(summary),
    );
  }
}

class TripCancellation {
  const TripCancellation({required this.trip, required this.affectedPeople});

  final Trip trip;
  final int affectedPeople;
}

abstract interface class TripsRepository {
  Future<TripSearchPage> search(TripSearchQuery query);
  Future<Trip> getById(
    String id, {
    int? grams,
    List<String>? luggageTypes,
    List<TripLuggageSelection>? luggageSelections,
  });
  Future<Trip> getMineById(String id);
  Future<int> quoteOption(String tripId, String optionId, int grams);
  Future<int> quoteLuggageBundle(
    String tripId,
    List<TripLuggageSelection> selections,
  );
  Future<void> create(TripDraft draft);
  Future<Trip> update(String id, TripDraft draft);
  Future<MyTripsPage> findMine(TripListFilter filter);
  Future<TripCancellation> cancel(String id);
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
      final total = pagination['total'];
      if (page is! int || totalPages is! int || total is! int) {
        throw const FormatException('The server returned invalid pagination.');
      }
      return TripSearchPage(
        trips: (body['data'] as List<dynamic>)
            .map((item) => Trip.fromJson(item as Map<String, dynamic>))
            .toList(growable: false),
        page: page,
        totalPages: totalPages,
        total: total,
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<Trip> getById(
    String id, {
    int? grams,
    List<String>? luggageTypes,
    List<TripLuggageSelection>? luggageSelections,
  }) async {
    try {
      final response = await _client.dio.get<dynamic>(
        'trips/$id',
        queryParameters: {
          'grams': ?grams,
          if (luggageTypes != null) 'luggageTypes': luggageTypes.join(','),
          if (luggageSelections != null)
            'luggage': jsonEncode(
              luggageSelections.map((selection) => selection.toJson()).toList(),
            ),
        },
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
  Future<Trip> getMineById(String id) async {
    try {
      final response = await _client.dio.get<dynamic>('me/trips/$id');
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
  Future<int> quoteOption(String tripId, String optionId, int grams) async {
    try {
      final response = await _client.dio.get<dynamic>(
        'trips/$tripId/quote',
        queryParameters: {'luggageOptionId': optionId, 'grams': grams},
      );
      final body = response.data;
      if (body is! Map<String, dynamic> || body['amountCents'] is! int) {
        throw const FormatException(
          'The server returned an invalid luggage option quote.',
        );
      }
      return body['amountCents'] as int;
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<int> quoteLuggageBundle(
    String tripId,
    List<TripLuggageSelection> selections,
  ) async {
    try {
      final response = await _client.dio.post<dynamic>(
        'trips/$tripId/quote',
        data: {
          'lines': selections
              .map((selection) => selection.toJson())
              .toList(growable: false),
        },
      );
      final body = response.data;
      if (body is! Map<String, dynamic> || body['totalAmountCents'] is! int) {
        throw const FormatException(
          'The server returned an invalid luggage bundle quote.',
        );
      }
      return body['totalAmountCents'] as int;
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<void> create(TripDraft draft) async {
    try {
      await _client.dio.post<dynamic>('trips', data: draft.toJson());
    } on DioException catch (error, stackTrace) {
      final failure = ApiFailure.fromDio(error);
      debugPrint(
        'Trip publication request failed: '
        'status=${failure.statusCode ?? 'network'} '
        'type=${error.type.name}'
        '${failure.responseMessage == null ? '' : ' details=${failure.responseMessage}'}',
      );
      debugPrintStack(stackTrace: stackTrace);
      throw failure;
    }
  }

  @override
  Future<Trip> update(String id, TripDraft draft) async {
    try {
      final response = await _client.dio.patch<dynamic>(
        'trips/$id',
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
  Future<MyTripsPage> findMine(TripListFilter filter) async {
    try {
      final response = await _client.dio.get<dynamic>(
        'me/trips',
        queryParameters: {'filter': filter.apiValue},
      );
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException('The server returned invalid trips.');
      }
      return MyTripsPage.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<TripCancellation> cancel(String id) async {
    try {
      final response = await _client.dio.post<dynamic>('trips/$id/cancel');
      final body = response.data;
      if (body is! Map<String, dynamic> ||
          body['trip'] is! Map<String, dynamic> ||
          body['affectedPeople'] is! int ||
          (body['affectedPeople'] as int) < 0) {
        throw const FormatException('The server returned an invalid trip.');
      }
      return TripCancellation(
        trip: Trip.fromJson(body['trip'] as Map<String, dynamic>),
        affectedPeople: body['affectedPeople'] as int,
      );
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

final tripDetailForWeightProvider = FutureProvider.autoDispose
    .family<Trip, (String, int)>(
      (ref, key) =>
          ref.watch(tripsRepositoryProvider).getById(key.$1, grams: key.$2),
    );

final tripDetailForLuggageTypesProvider = FutureProvider.autoDispose
    .family<Trip, (String, String)>(
      (ref, key) => ref
          .watch(tripsRepositoryProvider)
          .getById(key.$1, luggageTypes: key.$2.split(',')),
    );

final tripDetailForSelectionsProvider = FutureProvider.autoDispose
    .family<Trip, (String, String)>((ref, key) {
      final selections = decodeLuggageSelections(key.$2);
      return ref
          .watch(tripsRepositoryProvider)
          .getById(key.$1, luggageSelections: selections);
    });

final myTripDetailProvider = FutureProvider.autoDispose.family<Trip, String>(
  (ref, id) => ref.watch(tripsRepositoryProvider).getMineById(id),
);

final myTripsProvider = FutureProvider.autoDispose
    .family<MyTripsPage, TripListFilter>(
      (ref, filter) => ref.watch(tripsRepositoryProvider).findMine(filter),
      retry: noAutomaticApiRetry,
    );

final tripsRepositoryProvider = Provider<TripsRepository>(
  (ref) => ApiTripsRepository(ref.watch(apiClientProvider)),
);
