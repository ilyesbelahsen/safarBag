class Trip {
  const Trip({
    required this.id,
    required this.originCity,
    required this.destinationCity,
    this.originCityId,
    this.destinationCityId,
    required this.departureAt,
    this.departureLocalAt,
    this.arrivalLocalAt,
    this.traveler,
    required this.totalGrams,
    required this.remainingGrams,
    required this.luggageType,
    required this.pricePerKgCents,
    this.instantBooking = false,
    this.flightNumber,
    this.status = 'PUBLISHED',
    this.bookingFeeRateBasisPoints,
  });

  final String id;
  final String originCity;
  final String destinationCity;
  final int? originCityId;
  final int? destinationCityId;
  final DateTime departureAt;
  final DateTime? departureLocalAt;
  final DateTime? arrivalLocalAt;
  final PublicTraveler? traveler;
  final int totalGrams;
  final int remainingGrams;
  final String luggageType;
  final int pricePerKgCents;
  final bool instantBooking;
  final String? flightNumber;
  final String status;
  final int? bookingFeeRateBasisPoints;

  factory Trip.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final originCity = json['originCity'];
    final destinationCity = json['destinationCity'];
    final originCityId = json['originCityId'];
    final destinationCityId = json['destinationCityId'];
    final departureAt = json['departureAt'];
    final departureLocalAt = json['departureLocalAt'];
    final arrivalLocalAt = json['arrivalLocalAt'];
    final traveler = json['traveler'];
    final totalGrams = json['totalGrams'];
    final remainingGrams = json['remainingGrams'];
    final luggageType = json['luggageType'];
    final pricePerKgCents = json['pricePerKgCents'];
    final instantBooking = json['instantBooking'];
    final flightNumber = json['flightNumber'];
    final status = json['status'];
    final bookingFeeRateBasisPoints = json['bookingFeeRateBasisPoints'];
    if (id is! String ||
        originCity is! String ||
        destinationCity is! String ||
        (originCityId != null && originCityId is! int) ||
        (destinationCityId != null && destinationCityId is! int) ||
        departureAt is! String ||
        (departureLocalAt != null && departureLocalAt is! String) ||
        (arrivalLocalAt != null && arrivalLocalAt is! String) ||
        (traveler != null && traveler is! Map<String, dynamic>) ||
        totalGrams is! int ||
        remainingGrams is! int ||
        luggageType is! String ||
        pricePerKgCents is! int ||
        (instantBooking != null && instantBooking is! bool) ||
        (flightNumber != null && flightNumber is! String) ||
        (status != null && status is! String) ||
        (bookingFeeRateBasisPoints != null &&
            (bookingFeeRateBasisPoints is! int ||
                bookingFeeRateBasisPoints < 0 ||
                bookingFeeRateBasisPoints > 10_000))) {
      throw const FormatException('The server returned an invalid trip.');
    }

    return Trip(
      id: id,
      originCity: originCity,
      destinationCity: destinationCity,
      originCityId: originCityId as int?,
      destinationCityId: destinationCityId as int?,
      departureAt: DateTime.parse(departureAt),
      departureLocalAt: _parseLocalTime(departureLocalAt as String?),
      arrivalLocalAt: _parseLocalTime(arrivalLocalAt as String?),
      traveler: traveler == null
          ? null
          : PublicTraveler.fromJson(traveler as Map<String, dynamic>),
      totalGrams: totalGrams,
      remainingGrams: remainingGrams,
      luggageType: luggageType,
      pricePerKgCents: pricePerKgCents,
      instantBooking: instantBooking as bool? ?? false,
      flightNumber: flightNumber as String?,
      status: status as String? ?? 'PUBLISHED',
      bookingFeeRateBasisPoints: bookingFeeRateBasisPoints as int?,
    );
  }
}

class PublicTraveler {
  const PublicTraveler({
    required this.id,
    required this.identityVerified,
    required this.profilePhotoAvailable,
    required this.reviewCount,
    this.firstName,
    this.description,
    this.rating,
  });

  final String id;
  final String? firstName;
  final String? description;
  final bool identityVerified;
  final bool profilePhotoAvailable;
  final double? rating;
  final int reviewCount;

  factory PublicTraveler.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final firstName = json['firstName'];
    final description = json['description'];
    final identityVerified = json['identityVerified'];
    final profilePhotoAvailable = json['profilePhotoAvailable'];
    final rating = json['rating'];
    final reviewCount = json['reviewCount'];
    if (id is! String ||
        (firstName != null && firstName is! String) ||
        (description != null && description is! String) ||
        identityVerified is! bool ||
        profilePhotoAvailable is! bool ||
        (rating != null && rating is! num) ||
        reviewCount is! int ||
        reviewCount < 0) {
      throw const FormatException(
        'The server returned an invalid public traveler.',
      );
    }
    return PublicTraveler(
      id: id,
      firstName: firstName as String?,
      description: description as String?,
      identityVerified: identityVerified,
      profilePhotoAvailable: profilePhotoAvailable,
      rating: (rating as num?)?.toDouble(),
      reviewCount: reviewCount,
    );
  }
}

class TripDraft {
  const TripDraft({
    required this.originCityId,
    required this.destinationCityId,
    required this.departureAt,
    required this.arrivalAt,
    required this.totalGrams,
    required this.luggageType,
    required this.pricePerKgCents,
    required this.flightNumber,
    this.instantBooking = false,
  });

  final int originCityId;
  final int destinationCityId;
  final DateTime departureAt;
  final DateTime arrivalAt;
  final int totalGrams;
  final String luggageType;
  final int pricePerKgCents;
  final String flightNumber;
  final bool instantBooking;

  Map<String, dynamic> toJson() => {
    'originCityId': originCityId,
    'destinationCityId': destinationCityId,
    'departureAt': departureAt.toUtc().toIso8601String(),
    'departureLocalAt': _formatLocalDateTime(departureAt),
    'arrivalLocalAt': _formatLocalDateTime(arrivalAt),
    'flightNumber': flightNumber,
    'totalGrams': totalGrams,
    'luggageType': luggageType,
    'pricePerKgCents': pricePerKgCents,
    'instantBooking': instantBooking,
  };

  static String _formatLocalDateTime(DateTime dateTime) =>
      '${dateTime.year.toString().padLeft(4, '0')}-'
      '${dateTime.month.toString().padLeft(2, '0')}-'
      '${dateTime.day.toString().padLeft(2, '0')}T'
      '${dateTime.hour.toString().padLeft(2, '0')}:'
      '${dateTime.minute.toString().padLeft(2, '0')}';
}

DateTime? _parseLocalTime(String? value) {
  if (value == null) return null;
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}$').hasMatch(value)) {
    throw const FormatException(
      'The server returned an invalid local trip time.',
    );
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw const FormatException(
      'The server returned an invalid local trip time.',
    );
  }
  return parsed;
}
