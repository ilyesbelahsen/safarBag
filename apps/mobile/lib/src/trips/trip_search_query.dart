class TripSearchQuery {
  const TripSearchQuery({
    required this.originCityId,
    required this.destinationCityId,
    this.date,
    this.grams,
    this.page = 1,
  });

  final int originCityId;
  final int destinationCityId;
  final DateTime? date;
  final int? grams;
  final int page;

  Map<String, String> toQueryParameters() => {
    'originCityId': originCityId.toString(),
    'destinationCityId': destinationCityId.toString(),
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
    final originCityId = int.tryParse(parameters['originCityId'] ?? '');
    final destinationCityId = int.tryParse(
      parameters['destinationCityId'] ?? '',
    );
    final gramsValue = parameters['grams'];
    final pageValue = int.tryParse(parameters['page'] ?? '1') ?? 1;
    final grams = gramsValue == null ? null : int.tryParse(gramsValue);
    if (originCityId == null ||
        originCityId <= 0 ||
        destinationCityId == null ||
        destinationCityId <= 0 ||
        (gramsValue != null &&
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
      originCityId: originCityId,
      destinationCityId: destinationCityId,
      date: date,
      grams: grams,
      page: pageValue,
    );
  }

  TripSearchQuery nextPage() => TripSearchQuery(
    originCityId: originCityId,
    destinationCityId: destinationCityId,
    date: date,
    grams: grams,
    page: page + 1,
  );

  @override
  bool operator ==(Object other) =>
      other is TripSearchQuery &&
      other.originCityId == originCityId &&
      other.destinationCityId == destinationCityId &&
      other.date == date &&
      other.grams == grams &&
      other.page == page;

  @override
  int get hashCode =>
      Object.hash(originCityId, destinationCityId, date, grams, page);
}
