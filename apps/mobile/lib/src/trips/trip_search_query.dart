import 'dart:convert';

enum TripSearchMode { weight, fullBag }

extension TripSearchModeApiValue on TripSearchMode {
  String get apiValue => switch (this) {
    TripSearchMode.weight => 'WEIGHT',
    TripSearchMode.fullBag => 'FULL_BAG',
  };
}

enum LuggageSelectionMode { perKilo, full }

class TripLuggageSelection {
  const TripLuggageSelection({
    required this.luggageType,
    required this.mode,
    this.grams,
  });

  final String luggageType;
  final LuggageSelectionMode mode;
  final int? grams;

  Map<String, Object?> toJson() => {
    'luggageType': luggageType,
    'pricingMode': mode == LuggageSelectionMode.full ? 'FULL' : 'PER_KILO',
    if (mode == LuggageSelectionMode.perKilo) 'grams': grams,
  };

  factory TripLuggageSelection.fromJson(Map<String, dynamic> json) {
    final type = json['luggageType'];
    final pricingMode = json['pricingMode'];
    final grams = json['grams'];
    if (type is! String ||
        !const {'HOLD', 'CABIN', 'BACKPACK'}.contains(type) ||
        (pricingMode != 'FULL' && pricingMode != 'PER_KILO') ||
        (pricingMode == 'FULL' && grams != null) ||
        (pricingMode == 'PER_KILO' &&
            (grams is! int || grams <= 0 || grams > 2_147_483_647))) {
      throw const FormatException('Invalid luggage selection.');
    }
    return TripLuggageSelection(
      luggageType: type,
      mode: pricingMode == 'FULL'
          ? LuggageSelectionMode.full
          : LuggageSelectionMode.perKilo,
      grams: grams as int?,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TripLuggageSelection &&
      luggageType == other.luggageType &&
      mode == other.mode &&
      grams == other.grams;

  @override
  int get hashCode => Object.hash(luggageType, mode, grams);
}

List<TripLuggageSelection> decodeLuggageSelections(String value) {
  try {
    final decoded = jsonDecode(value);
    if (decoded is! List<dynamic> ||
        decoded.isEmpty ||
        decoded.length > 3 ||
        decoded.any((item) => item is! Map<String, dynamic>)) {
      throw const FormatException('Invalid luggage selections.');
    }
    final selections = decoded
        .map(
          (item) => TripLuggageSelection.fromJson(item as Map<String, dynamic>),
        )
        .toList(growable: false);
    if (selections.map((item) => item.luggageType).toSet().length !=
        selections.length) {
      throw const FormatException('Invalid luggage selections.');
    }
    return selections;
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('Invalid luggage selections.');
  }
}

class TripSearchQuery {
  const TripSearchQuery({
    required this.originCityId,
    required this.destinationCityId,
    this.mode = TripSearchMode.weight,
    this.date,
    this.grams,
    this.luggageTypes = const [],
    this.luggageSelections,
    this.page = 1,
  });

  final int originCityId;
  final int destinationCityId;
  final TripSearchMode mode;
  final DateTime? date;
  final int? grams;
  final List<String> luggageTypes;
  final List<TripLuggageSelection>? luggageSelections;
  final int page;

  Map<String, String> toQueryParameters() => {
    'originCityId': originCityId.toString(),
    'destinationCityId': destinationCityId.toString(),
    if (date != null)
      'date':
          '${date!.year.toString().padLeft(4, '0')}-'
          '${date!.month.toString().padLeft(2, '0')}-'
          '${date!.day.toString().padLeft(2, '0')}',
    if (luggageSelections != null)
      'luggage': jsonEncode(
        luggageSelections!.map((selection) => selection.toJson()).toList(),
      )
    else if (mode == TripSearchMode.weight && grams != null)
      'grams': grams.toString()
    else if (mode == TripSearchMode.fullBag && luggageTypes.isNotEmpty)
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
    final luggageValue = parameters['luggage'];
    final pageValue = int.tryParse(parameters['page'] ?? '1') ?? 1;
    final grams = gramsValue == null ? null : int.tryParse(gramsValue);
    final luggageTypes = luggageTypesValue == null
        ? const <String>[]
        : luggageTypesValue.split(',');
    List<TripLuggageSelection>? selections;
    if (luggageValue != null) {
      selections = decodeLuggageSelections(luggageValue);
    }
    final validSelectionTypes =
        selections == null ||
        selections.map((selection) => selection.luggageType).toSet().length ==
            selections.length;
    final mode = selections != null
        ? selections.any(
                (selection) => selection.mode == LuggageSelectionMode.full,
              )
              ? TripSearchMode.fullBag
              : TripSearchMode.weight
        : gramsValue == null
        ? TripSearchMode.fullBag
        : TripSearchMode.weight;
    if (originCityId == null ||
        originCityId <= 0 ||
        destinationCityId == null ||
        destinationCityId <= 0 ||
        (gramsValue != null && luggageTypesValue != null) ||
        (gramsValue != null && luggageValue != null) ||
        (luggageTypesValue != null && luggageValue != null) ||
        (gramsValue != null &&
            (grams == null || grams <= 0 || grams > 2_147_483_647)) ||
        luggageTypes.any(
          (type) => !const {'HOLD', 'CABIN', 'BACKPACK'}.contains(type),
        ) ||
        luggageTypes.toSet().length != luggageTypes.length ||
        !validSelectionTypes ||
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
      luggageTypes:
          selections == null &&
              mode == TripSearchMode.fullBag &&
              luggageTypes.isEmpty
          ? const ['HOLD', 'CABIN', 'BACKPACK']
          : selections == null
          ? luggageTypes
          : const [],
      luggageSelections: selections,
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
    luggageSelections: luggageSelections,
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
      _sameSelections(other.luggageSelections) &&
      other.page == page;

  @override
  int get hashCode => Object.hash(
    originCityId,
    destinationCityId,
    mode,
    date,
    grams,
    Object.hashAll(luggageTypes.toList()..sort()),
    Object.hashAll(
      (luggageSelections ?? const []).toList()
        ..sort((a, b) => a.luggageType.compareTo(b.luggageType)),
    ),
    page,
  );

  bool _sameLuggageTypes(List<String> other) =>
      other.length == luggageTypes.length &&
      luggageTypes.toSet().containsAll(other);

  bool _sameSelections(List<TripLuggageSelection>? other) {
    if (other == null || luggageSelections == null) {
      return other == null && luggageSelections == null;
    }
    return other.length == luggageSelections!.length &&
        luggageSelections!.toSet().containsAll(other);
  }
}
