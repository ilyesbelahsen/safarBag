class TripSearchQuery {
  const TripSearchQuery({
    required this.departure,
    required this.arrival,
    this.date,
    this.grams,
    this.page = 1,
  });

  final String departure;
  final String arrival;
  final DateTime? date;
  final int? grams;
  final int page;

  Map<String, String> toQueryParameters() => {
    'departure': departure,
    'arrival': arrival,
    if (date != null)
      'date':
          '${date!.year.toString().padLeft(4, '0')}-'
          '${date!.month.toString().padLeft(2, '0')}-'
          '${date!.day.toString().padLeft(2, '0')}',
    if (grams != null) 'grams': grams.toString(),
    'page': page.toString(),
    'limit': '20',
  };

  factory TripSearchQuery.fromRoute(Map<String, String> parameters) {
    final gramsValue = parameters['grams'];
    final pageValue = int.tryParse(parameters['page'] ?? '1') ?? 1;
    final grams = gramsValue == null ? null : int.tryParse(gramsValue);
    if ((gramsValue != null &&
            (grams == null || grams <= 0 || grams > 2_147_483_647)) ||
        pageValue <= 0) {
      throw const FormatException('Invalid trip search parameters.');
    }

    final dateValue = parameters['date'];
    final date = dateValue == null
        ? null
        : DateTime.tryParse('${dateValue}T00:00:00Z');
    if (dateValue != null && date == null) {
      throw const FormatException('Invalid trip search date.');
    }

    return TripSearchQuery(
      departure: parameters['departure']?.trim() ?? '',
      arrival: parameters['arrival']?.trim() ?? '',
      date: date,
      grams: grams,
      page: pageValue,
    );
  }

  TripSearchQuery nextPage() => TripSearchQuery(
    departure: departure,
    arrival: arrival,
    date: date,
    grams: grams,
    page: page + 1,
  );

  @override
  bool operator ==(Object other) =>
      other is TripSearchQuery &&
      other.departure == departure &&
      other.arrival == arrival &&
      other.date == date &&
      other.grams == grams &&
      other.page == page;

  @override
  int get hashCode => Object.hash(departure, arrival, date, grams, page);
}
