enum TripSearchMode { weight, fullBag }

extension TripSearchModeApiValue on TripSearchMode {
  String get apiValue => switch (this) {
    TripSearchMode.weight => 'WEIGHT',
    TripSearchMode.fullBag => 'FULL_BAG',
  };
}

class TripSearchQuery {
  const TripSearchQuery({
    required this.originCityId,
    required this.destinationCityId,
    this.mode = TripSearchMode.weight,
    this.date,
    this.grams,
    this.luggageTypes = const [],
    this.page = 1,
  });

  final int originCityId;
  final int destinationCityId;
  final TripSearchMode mode;
  final DateTime? date;
  final int? grams;
  final List<String> luggageTypes;
  final int page;

  Map<String, String> toQueryParameters() => {
    'originCityId': originCityId.toString(),
    'destinationCityId': destinationCityId.toString(),
    if (date != null)
      'date':
          '${date!.year.toString().padLeft(4, '0')}-'
          '${date!.month.toString().padLeft(2, '0')}-'
          '${date!.day.toString().padLeft(2, '0')}',
    if (mode == TripSearchMode.weight && grams != null)
      'grams': grams.toString(),
    if (mode == TripSearchMode.fullBag && luggageTypes.isNotEmpty)
      'luggageTypes': luggageTypes.join(','),
    'page': page.toString(),
    'limit': '20',
  };

  factory TripSearchQuery.fromRoute(Map<String, String> parameters) {
    final originCityId = int.tryParse(parameters['originCityId'] ?? '');
    final destinationCityId = int.tryParse(
      parameters['destinationCityId'] ?? '',
    );
    final gramsValue = parameters['grams'];
    final luggageTypesValue = parameters['luggageTypes'];
    final pageValue = int.tryParse(parameters['page'] ?? '1') ?? 1;
    final grams = gramsValue == null ? null : int.tryParse(gramsValue);
    final luggageTypes = luggageTypesValue == null
        ? const <String>[]
        : luggageTypesValue.split(',');
    final mode = gramsValue == null
        ? TripSearchMode.fullBag
        : TripSearchMode.weight;
    if (originCityId == null ||
        originCityId <= 0 ||
        destinationCityId == null ||
        destinationCityId <= 0 ||
        (gramsValue != null && luggageTypesValue != null) ||
        (gramsValue != null &&
            (grams == null || grams <= 0 || grams > 2_147_483_647)) ||
        luggageTypes.any(
          (type) => !const {'HOLD', 'CABIN', 'BACKPACK'}.contains(type),
        ) ||
        luggageTypes.toSet().length != luggageTypes.length ||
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
      mode: mode,
      date: date,
      grams: grams,
      luggageTypes: mode == TripSearchMode.fullBag && luggageTypes.isEmpty
          ? const ['HOLD', 'CABIN', 'BACKPACK']
          : luggageTypes,
      page: pageValue,
    );
  }

  TripSearchQuery nextPage() => TripSearchQuery(
    originCityId: originCityId,
    destinationCityId: destinationCityId,
    mode: mode,
    date: date,
    grams: grams,
    luggageTypes: luggageTypes,
    page: page + 1,
  );

  @override
  bool operator ==(Object other) =>
      other is TripSearchQuery &&
      other.originCityId == originCityId &&
      other.destinationCityId == destinationCityId &&
      other.mode == mode &&
      other.date == date &&
      other.grams == grams &&
      _sameLuggageTypes(other.luggageTypes) &&
      other.page == page;

  @override
  int get hashCode => Object.hash(
    originCityId,
    destinationCityId,
    mode,
    date,
    grams,
    Object.hashAll(luggageTypes.toList()..sort()),
    page,
  );

  bool _sameLuggageTypes(List<String> other) =>
      other.length == luggageTypes.length &&
      luggageTypes.toSet().containsAll(other);
}
