import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/api_client.dart';
import '../core/api_failure.dart';
import '../core/providers.dart';

class BookingReviewStatus {
  const BookingReviewStatus({
    required this.eligible,
    required this.submitted,
    this.deadlineAt,
    this.submittedAt,
  });

  final bool eligible;
  final bool submitted;
  final DateTime? deadlineAt;
  final DateTime? submittedAt;

  factory BookingReviewStatus.fromJson(Map<String, dynamic> json) {
    final eligible = json['eligible'];
    final submitted = json['submitted'];
    final deadlineAt = json['deadlineAt'];
    final submittedAt = json['submittedAt'];
    if (eligible is! bool ||
        submitted is! bool ||
        (deadlineAt != null && deadlineAt is! String) ||
        (submittedAt != null && submittedAt is! String)) {
      throw const FormatException(
        'The server returned an invalid review status.',
      );
    }
    return BookingReviewStatus(
      eligible: eligible,
      submitted: submitted,
      deadlineAt: deadlineAt == null
          ? null
          : DateTime.parse(deadlineAt as String),
      submittedAt: submittedAt == null
          ? null
          : DateTime.parse(submittedAt as String),
    );
  }
}

class ReviewEntry {
  const ReviewEntry({
    required this.id,
    required this.bookingId,
    required this.rating,
    required this.createdAt,
    required this.published,
    required this.removed,
    required this.personName,
    required this.personPhotoAvailable,
    required this.personIdentityVerified,
    required this.originCity,
    required this.destinationCity,
    this.personId,
    this.comment,
  });

  final String id;
  final String bookingId;
  final int rating;
  final String? comment;
  final DateTime createdAt;
  final bool published;
  final bool removed;
  final String? personId;
  final String? personName;
  final bool personPhotoAvailable;
  final bool personIdentityVerified;
  final String originCity;
  final String destinationCity;

  factory ReviewEntry.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final bookingId = json['bookingId'];
    final rating = json['rating'];
    final comment = json['comment'];
    final createdAt = json['createdAt'];
    final published = json['published'];
    final removed = json['removed'];
    final person = json['reviewer'] ?? json['reviewee'];
    final trip = json['trip'];
    final personId = person is Map<String, dynamic> ? person['id'] : null;
    final personPhotoAvailable = person is Map<String, dynamic>
        ? person['profilePhotoAvailable']
        : null;
    final personIdentityVerified = person is Map<String, dynamic>
        ? person['identityVerified']
        : null;
    if (id is! String ||
        bookingId is! String ||
        rating is! int ||
        rating < 1 ||
        rating > 5 ||
        (comment != null && comment is! String) ||
        createdAt is! String ||
        published is! bool ||
        (removed != null && removed is! bool) ||
        (person != null && person is! Map<String, dynamic>) ||
        (personId != null && personId is! String) ||
        (personPhotoAvailable != null && personPhotoAvailable is! bool) ||
        (personIdentityVerified != null && personIdentityVerified is! bool) ||
        trip is! Map<String, dynamic> ||
        trip['originCity'] is! String ||
        trip['destinationCity'] is! String) {
      throw const FormatException('The server returned an invalid review.');
    }
    final name = person is Map<String, dynamic>
        ? person['firstName'] ?? person['name']
        : null;
    if (name != null && name is! String) {
      throw const FormatException('The server returned an invalid review.');
    }
    return ReviewEntry(
      id: id,
      bookingId: bookingId,
      rating: rating,
      comment: comment as String?,
      createdAt: DateTime.parse(createdAt),
      published: published,
      removed: removed as bool? ?? false,
      personId: personId as String?,
      personName: name as String?,
      personPhotoAvailable: personPhotoAvailable as bool? ?? false,
      personIdentityVerified: personIdentityVerified as bool? ?? false,
      originCity: trip['originCity'] as String,
      destinationCity: trip['destinationCity'] as String,
    );
  }
}

abstract interface class ReviewsRepository {
  Future<BookingReviewStatus> getBookingStatus(String bookingId);
  Future<void> submit(String bookingId, int rating, String? comment);
  Future<List<ReviewEntry>> listReceived();
  Future<List<ReviewEntry>> listPublicReceived(String travelerId);
  Future<List<ReviewEntry>> listGiven();
  Future<void> report(String reviewId, String reason);
}

class ApiReviewsRepository implements ReviewsRepository {
  ApiReviewsRepository(this._client);

  final ApiClient _client;

  @override
  Future<BookingReviewStatus> getBookingStatus(String bookingId) async {
    try {
      final response = await _client.dio.get<dynamic>(
        'me/reviews/bookings/$bookingId/status',
      );
      if (response.data is! Map<String, dynamic>) {
        throw const FormatException(
          'The server returned an invalid review status.',
        );
      }
      return BookingReviewStatus.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<void> submit(String bookingId, int rating, String? comment) async {
    try {
      await _client.dio.post<dynamic>(
        'me/reviews/bookings/$bookingId',
        data: {
          'rating': rating,
          if (comment != null && comment.trim().isNotEmpty)
            'comment': comment.trim(),
        },
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<List<ReviewEntry>> listReceived() => _list('received');

  @override
  Future<List<ReviewEntry>> listPublicReceived(String travelerId) =>
      _listAt('travelers/$travelerId/reviews');

  @override
  Future<List<ReviewEntry>> listGiven() => _list('given');

  Future<List<ReviewEntry>> _list(String kind) => _listAt('me/reviews/$kind');

  Future<List<ReviewEntry>> _listAt(String path) async {
    try {
      final response = await _client.dio.get<dynamic>(path);
      final data = response.data;
      if (data is! Map<String, dynamic> || data['data'] is! List<dynamic>) {
        throw const FormatException('The server returned invalid reviews.');
      }
      return (data['data'] as List<dynamic>)
          .map((item) {
            if (item is! Map<String, dynamic>) {
              throw const FormatException(
                'The server returned invalid reviews.',
              );
            }
            return ReviewEntry.fromJson(item);
          })
          .toList(growable: false);
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }

  @override
  Future<void> report(String reviewId, String reason) async {
    try {
      await _client.dio.post<dynamic>(
        'reviews/$reviewId/reports',
        data: {'reason': reason.trim()},
      );
    } on DioException catch (error) {
      throw ApiFailure.fromDio(error);
    }
  }
}

final reviewsRepositoryProvider = Provider<ReviewsRepository>(
  (ref) => ApiReviewsRepository(ref.watch(apiClientProvider)),
);

final bookingReviewStatusProvider = FutureProvider.autoDispose
    .family<BookingReviewStatus, String>(
      (ref, bookingId) =>
          ref.watch(reviewsRepositoryProvider).getBookingStatus(bookingId),
    );

final receivedReviewsProvider = FutureProvider.autoDispose<List<ReviewEntry>>(
  (ref) => ref.watch(reviewsRepositoryProvider).listReceived(),
);

final publicTravelerReviewsProvider = FutureProvider.autoDispose
    .family<List<ReviewEntry>, String>(
      (ref, travelerId) =>
          ref.watch(reviewsRepositoryProvider).listPublicReceived(travelerId),
    );

final givenReviewsProvider = FutureProvider.autoDispose<List<ReviewEntry>>(
  (ref) => ref.watch(reviewsRepositoryProvider).listGiven(),
);
