class Trip {
  const Trip({
    required this.id,
    required this.originCity,
    required this.destinationCity,
    required this.departureAt,
    required this.totalGrams,
    required this.remainingGrams,
    required this.luggageType,
    required this.pricePerKgCents,
    this.flightNumber,
    this.status = 'PUBLISHED',
  });

  final String id;
  final String originCity;
  final String destinationCity;
  final DateTime departureAt;
  final int totalGrams;
  final int remainingGrams;
  final String luggageType;
  final int pricePerKgCents;
  final String? flightNumber;
  final String status;

  factory Trip.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final originCity = json['originCity'];
    final destinationCity = json['destinationCity'];
    final departureAt = json['departureAt'];
    final totalGrams = json['totalGrams'];
    final remainingGrams = json['remainingGrams'];
    final luggageType = json['luggageType'];
    final pricePerKgCents = json['pricePerKgCents'];
    final flightNumber = json['flightNumber'];
    final status = json['status'];
    if (id is! String ||
        originCity is! String ||
        destinationCity is! String ||
        departureAt is! String ||
        totalGrams is! int ||
        remainingGrams is! int ||
        luggageType is! String ||
        pricePerKgCents is! int ||
        (flightNumber != null && flightNumber is! String) ||
        (status != null && status is! String)) {
      throw const FormatException('The server returned an invalid trip.');
    }

    return Trip(
      id: id,
      originCity: originCity,
      destinationCity: destinationCity,
      departureAt: DateTime.parse(departureAt),
      totalGrams: totalGrams,
      remainingGrams: remainingGrams,
      luggageType: luggageType,
      pricePerKgCents: pricePerKgCents,
      flightNumber: flightNumber as String?,
      status: status as String? ?? 'PUBLISHED',
    );
  }
}

class TripDraft {
  const TripDraft({
    required this.originCity,
    required this.destinationCity,
    required this.departureAt,
    required this.totalGrams,
    required this.luggageType,
    required this.pricePerKgCents,
    this.flightNumber,
  });

  final String originCity;
  final String destinationCity;
  final DateTime departureAt;
  final int totalGrams;
  final String luggageType;
  final int pricePerKgCents;
  final String? flightNumber;

  Map<String, dynamic> toJson() => {
    'originCity': originCity,
    'destinationCity': destinationCity,
    'departureAt': departureAt.toUtc().toIso8601String(),
    if (flightNumber != null && flightNumber!.isNotEmpty)
      'flightNumber': flightNumber,
    'totalGrams': totalGrams,
    'luggageType': luggageType,
    'pricePerKgCents': pricePerKgCents,
  };
}
