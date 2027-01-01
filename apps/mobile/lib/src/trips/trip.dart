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
    this.luggageOptions = const [],
    this.startingPriceCents,
    this.startingPriceOptionId,
    this.searchPriceCents,
    this.searchPriceOptionId,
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
  final List<TripLuggageOption> luggageOptions;
  final int? startingPriceCents;
  final String? startingPriceOptionId;
  final int? searchPriceCents;
  final String? searchPriceOptionId;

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
    final luggageOptions = json['luggageOptions'];
    final startingPriceCents = json['startingPriceCents'];
    final startingPriceOptionId = json['startingPriceOptionId'];
    final searchPriceCents = json['searchPriceCents'];
    final searchPriceOptionId = json['searchPriceOptionId'];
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
                bookingFeeRateBasisPoints > 10_000)) ||
        (luggageOptions != null && luggageOptions is! List<dynamic>) ||
        (startingPriceCents != null && startingPriceCents is! int) ||
        (startingPriceOptionId != null && startingPriceOptionId is! String) ||
        (searchPriceCents != null && searchPriceCents is! int) ||
        (searchPriceOptionId != null && searchPriceOptionId is! String)) {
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
      luggageOptions: luggageOptions == null
          ? [
              TripLuggageOption.legacy(
                luggageType: luggageType,
                totalGrams: totalGrams,
                remainingGrams: remainingGrams,
                pricePerKgCents: pricePerKgCents,
              ),
            ]
          : luggageOptions
                .map<TripLuggageOption>(
                  (option) => TripLuggageOption.fromJson(
                    option as Map<String, dynamic>,
                  ),
                )
                .toList(growable: false),
      startingPriceCents: startingPriceCents as int?,
      startingPriceOptionId: startingPriceOptionId as String?,
      searchPriceCents: searchPriceCents as int?,
      searchPriceOptionId: searchPriceOptionId as String?,
    );
  }
}

class TripLuggageOption {
  const TripLuggageOption({
    required this.luggageType,
    required this.pricingMode,
    this.id,
    this.maxGrams,
    this.totalGrams,
    this.remainingGrams,
    this.pricePerBagCents,
    this.pricePerKgCents,
    this.isBooked = false,
  });

  final String? id;
  final String luggageType;
  final String pricingMode;
  final int? maxGrams;
  final int? totalGrams;
  final int? remainingGrams;
  final int? pricePerBagCents;
  final int? pricePerKgCents;
  final bool isBooked;

  bool get isAvailable =>
      pricingMode == 'FULL' ? !isBooked : (remainingGrams ?? 0) > 0;

  bool supports(int grams) =>
      isAvailable &&
      (pricingMode == 'FULL'
          ? (maxGrams ?? 0) >= grams
          : (remainingGrams ?? 0) >= grams);

  factory TripLuggageOption.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final luggageType = json['luggageType'];
    final pricingMode = json['pricingMode'];
    final maxGrams = json['maxGrams'];
    final totalGrams = json['totalGrams'];
    final remainingGrams = json['remainingGrams'];
    final pricePerBagCents = json['pricePerBagCents'];
    final pricePerKgCents = json['pricePerKgCents'];
    final isBooked = json['isBooked'];
    if (id is! String ||
        luggageType is! String ||
        pricingMode is! String ||
        (maxGrams != null && maxGrams is! int) ||
        (totalGrams != null && totalGrams is! int) ||
        (remainingGrams != null && remainingGrams is! int) ||
        (pricePerBagCents != null && pricePerBagCents is! int) ||
        (pricePerKgCents != null && pricePerKgCents is! int) ||
        isBooked is! bool ||
        (pricingMode != 'FULL' && pricingMode != 'PER_KILO') ||
        (luggageType != 'HOLD' &&
            luggageType != 'CABIN' &&
            luggageType != 'BACKPACK')) {
      throw const FormatException(
        'The server returned an invalid luggage option.',
      );
    }
    return TripLuggageOption(
      id: id,
      luggageType: luggageType,
      pricingMode: pricingMode,
      maxGrams: maxGrams as int?,
      totalGrams: totalGrams as int?,
      remainingGrams: remainingGrams as int?,
      pricePerBagCents: pricePerBagCents as int?,
      pricePerKgCents: pricePerKgCents as int?,
      isBooked: isBooked,
    );
  }

  factory TripLuggageOption.legacy({
    required String luggageType,
    required int totalGrams,
    required int remainingGrams,
    required int pricePerKgCents,
  }) => TripLuggageOption(
    luggageType: luggageType,
    pricingMode: 'PER_KILO',
    totalGrams: totalGrams,
    remainingGrams: remainingGrams,
    pricePerKgCents: pricePerKgCents,
  );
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
    this.age,
    this.emailVerified,
    this.phoneVerified,
    this.createdAt,
    this.completedTripCount,
  });

  final String id;
  final String? firstName;
  final String? description;
  final bool identityVerified;
  final bool profilePhotoAvailable;
  final double? rating;
  final int reviewCount;
  final int? age;
  final bool? emailVerified;
  final bool? phoneVerified;
  final DateTime? createdAt;
  final int? completedTripCount;

  factory PublicTraveler.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final firstName = json['firstName'];
    final description = json['description'];
    final identityVerified = json['identityVerified'];
    final profilePhotoAvailable = json['profilePhotoAvailable'];
    final rating = json['rating'];
    final reviewCount = json['reviewCount'] ?? 0;
    final age = json['age'];
    final emailVerified = json['emailVerified'];
    final phoneVerified = json['phoneVerified'];
    final createdAt = json['createdAt'];
    final completedTripCount = json['completedTripCount'];
    if (id is! String ||
        (firstName != null && firstName is! String) ||
        (description != null && description is! String) ||
        identityVerified is! bool ||
        profilePhotoAvailable is! bool ||
        (rating != null && rating is! num) ||
        reviewCount is! int ||
        reviewCount < 0 ||
        (age != null && (age is! int || age < 0)) ||
        (emailVerified != null && emailVerified is! bool) ||
        (phoneVerified != null && phoneVerified is! bool) ||
        (createdAt != null && createdAt is! String) ||
        (completedTripCount != null &&
            (completedTripCount is! int || completedTripCount < 0))) {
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
      age: age as int?,
      emailVerified: emailVerified as bool?,
      phoneVerified: phoneVerified as bool?,
      createdAt: createdAt == null ? null : DateTime.parse(createdAt as String),
      completedTripCount: completedTripCount as int?,
    );
  }
}

class TripDraft {
  const TripDraft({
    required this.originCityId,
    required this.destinationCityId,
    required this.departureAt,
    required this.arrivalAt,
    required this.luggageOptions,
    required this.flightNumber,
    this.instantBooking = false,
  });

  final int originCityId;
  final int destinationCityId;
  final DateTime departureAt;
  final DateTime arrivalAt;
  final List<TripLuggageOptionDraft> luggageOptions;
  final String flightNumber;
  final bool instantBooking;

  Map<String, dynamic> toJson() => {
    'originCityId': originCityId,
    'destinationCityId': destinationCityId,
    'departureAt': departureAt.toUtc().toIso8601String(),
    'departureLocalAt': _formatLocalDateTime(departureAt),
    'arrivalLocalAt': _formatLocalDateTime(arrivalAt),
    'flightNumber': flightNumber,
    'luggageOptions': luggageOptions
        .map((option) => option.toJson())
        .toList(growable: false),
    'instantBooking': instantBooking,
  };

  static String _formatLocalDateTime(DateTime dateTime) =>
      '${dateTime.year.toString().padLeft(4, '0')}-'
      '${dateTime.month.toString().padLeft(2, '0')}-'
      '${dateTime.day.toString().padLeft(2, '0')}T'
      '${dateTime.hour.toString().padLeft(2, '0')}:'
      '${dateTime.minute.toString().padLeft(2, '0')}';
}

class TripLuggageOptionDraft {
  const TripLuggageOptionDraft({
    required this.luggageType,
    required this.pricingMode,
    this.maxGrams,
    this.totalGrams,
    this.pricePerBagCents,
    this.pricePerKgCents,
  });

  final String luggageType;
  final String pricingMode;
  final int? maxGrams;
  final int? totalGrams;
  final int? pricePerBagCents;
  final int? pricePerKgCents;

  Map<String, dynamic> toJson() => {
    'luggageType': luggageType,
    'pricingMode': pricingMode,
    if (maxGrams != null) 'maxGrams': maxGrams,
    if (totalGrams != null) 'totalGrams': totalGrams,
    if (pricePerBagCents != null) 'pricePerBagCents': pricePerBagCents,
    if (pricePerKgCents != null) 'pricePerKgCents': pricePerKgCents,
  };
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
