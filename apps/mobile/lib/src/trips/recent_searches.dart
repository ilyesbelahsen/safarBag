import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../core/providers.dart';
import 'trip_search_query.dart';

final recentSearchesStorageProvider = Provider<RecentSearchesStorage>(
  (ref) => SecureRecentSearchesStorage(ref.watch(secureStorageProvider)),
);

final recentSearchesProvider =
    AsyncNotifierProvider<RecentSearchesController, List<RecentTripSearch>>(
      RecentSearchesController.new,
    );

abstract interface class RecentSearchesStorage {
  Future<String?> read();
  Future<void> write(String value);
}

class SecureRecentSearchesStorage implements RecentSearchesStorage {
  SecureRecentSearchesStorage(this._storage);

  static const _key = 'safarbag.recent-searches.v1';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);
}

class RecentTripSearch {
  RecentTripSearch({
    required this.originCityId,
    required this.destinationCityId,
    this.mode = TripSearchMode.weight,
    required this.date,
    required this.grams,
    this.luggageTypes = const [],
    this.luggageSelections,
  });

  factory RecentTripSearch.fromQuery(TripSearchQuery query) => RecentTripSearch(
    originCityId: query.originCityId,
    destinationCityId: query.destinationCityId,
    mode: query.mode,
    date: query.date == null
        ? null
        : DateTime(query.date!.year, query.date!.month, query.date!.day),
    grams: query.grams,
    luggageTypes: query.luggageTypes,
    luggageSelections: query.luggageSelections,
  );

  factory RecentTripSearch.fromJson(Map<String, dynamic> json) {
    final originCityId = json['originCityId'];
    final destinationCityId = json['destinationCityId'];
    final dateValue = json['date'];
    final grams = json['grams'];
    final modeValue = json['mode'];
    final luggageTypesValue = json['luggageTypes'];
    final luggageSelectionsValue = json['luggage'];
    final mode = modeValue == null
        ? grams == null
              ? TripSearchMode.fullBag
              : TripSearchMode.weight
        : switch (modeValue) {
            'WEIGHT' => TripSearchMode.weight,
            'FULL_BAG' => TripSearchMode.fullBag,
            _ => null,
          };
    final luggageTypes = luggageTypesValue == null
        ? const <String>[]
        : luggageTypesValue is List<dynamic> &&
              luggageTypesValue.every((type) => type is String)
        ? List<String>.from(luggageTypesValue)
        : null;
    final luggageSelections = luggageSelectionsValue == null
        ? null
        : luggageSelectionsValue is List<dynamic> &&
              luggageSelectionsValue.every(
                (item) => item is Map<String, dynamic>,
              )
        ? luggageSelectionsValue
              .map(
                (item) =>
                    TripLuggageSelection.fromJson(item as Map<String, dynamic>),
              )
              .toList(growable: false)
        : null;
    if (originCityId is! int ||
        originCityId <= 0 ||
        destinationCityId is! int ||
        destinationCityId <= 0 ||
        (dateValue != null &&
            (dateValue is! String ||
                !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(dateValue))) ||
        (grams != null &&
            (grams is! int || grams <= 0 || grams > 2_147_483_647))) {
      throw const FormatException('Stored recent search data is invalid.');
    }
    final invalidSelectionList =
        luggageSelectionsValue != null &&
        (luggageSelections == null ||
            luggageSelections.isEmpty ||
            luggageSelections.length > 3 ||
            luggageSelections
                    .map((selection) => selection.luggageType)
                    .toSet()
                    .length !=
                luggageSelections.length);
    final invalidLegacyTypes =
        luggageTypes == null ||
        luggageTypes.toSet().length != luggageTypes.length ||
        luggageTypes.any(
          (type) => !const {'HOLD', 'CABIN', 'BACKPACK'}.contains(type),
        );
    final invalidLegacyCriteria =
        luggageSelections == null &&
        (mode == TripSearchMode.weight
            ? grams == null || luggageTypes?.isNotEmpty == true
            : mode == TripSearchMode.fullBag &&
                  (grams != null ||
                      (luggageTypes?.isNotEmpty == true &&
                          invalidLegacyTypes)));
    if (mode == null ||
        luggageTypes == null ||
        invalidSelectionList ||
        invalidLegacyCriteria ||
        (luggageSelections != null &&
            (grams != null || luggageTypes.isNotEmpty))) {
      throw const FormatException('Stored recent search criteria are invalid.');
    }

    final date = dateValue == null
        ? null
        : DateTime.tryParse('${dateValue}T00:00:00');
    if (dateValue != null &&
        (date == null || _dateKey(date) != dateValue || date.isUtc)) {
      throw const FormatException('Stored recent search date is invalid.');
    }

    return RecentTripSearch(
      originCityId: originCityId,
      destinationCityId: destinationCityId,
      mode: mode,
      date: date,
      grams: grams as int?,
      luggageTypes:
          luggageSelections == null &&
              mode == TripSearchMode.fullBag &&
              luggageTypes.isEmpty
          ? const ['HOLD', 'CABIN', 'BACKPACK']
          : luggageSelections == null
          ? luggageTypes
          : const [],
      luggageSelections: luggageSelections,
    );
  }

  final int originCityId;
  final int destinationCityId;
  final TripSearchMode mode;
  final DateTime? date;
  final int? grams;
  final List<String> luggageTypes;
  final List<TripLuggageSelection>? luggageSelections;

  String get storageKey {
    final sortedTypes = luggageTypes.toList()..sort();
    final criteria = luggageSelections != null
        ? luggageSelections!
              .map(
                (selection) =>
                    '${selection.luggageType}:${selection.mode.name}:${selection.grams ?? 0}',
              )
              .join('+')
        : mode == TripSearchMode.weight
        ? '$grams'
        : sortedTypes.join('+');
    return '$originCityId-$destinationCityId-'
        '${date == null ? 'any' : _dateKey(date!)}-'
        '${mode.apiValue}-$criteria';
  }

  bool isPastOn(DateTime now) =>
      date != null &&
      _dateKey(date!)
              .compareTo(_dateKey(DateTime(now.year, now.month, now.day))) <
          0;

  bool hasSameCriteria(RecentTripSearch other) =>
      originCityId == other.originCityId &&
      destinationCityId == other.destinationCityId &&
      mode == other.mode &&
      _nullableDateKey(date) == _nullableDateKey(other.date) &&
      grams == other.grams &&
      _sameSelections(other.luggageSelections) &&
      luggageTypes.length == other.luggageTypes.length &&
      luggageTypes.toSet().containsAll(other.luggageTypes);

  TripSearchQuery toQuery() => TripSearchQuery(
    originCityId: originCityId,
    destinationCityId: destinationCityId,
    mode: mode,
    date: date,
    grams: grams,
    luggageTypes: luggageTypes,
    luggageSelections: luggageSelections,
  );

  Map<String, Object?> toJson() => {
    'originCityId': originCityId,
    'destinationCityId': destinationCityId,
    'date': date == null ? null : _dateKey(date!),
    'mode': mode.apiValue,
    'grams': grams,
    'luggageTypes': luggageTypes,
    if (luggageSelections != null)
      'luggage': luggageSelections!
          .map((selection) => selection.toJson())
          .toList(growable: false),
  };

  bool _sameSelections(List<TripLuggageSelection>? other) =>
      (luggageSelections == null && other == null) ||
      (luggageSelections != null &&
          other != null &&
          luggageSelections!.length == other.length &&
          luggageSelections!.toSet().containsAll(other));
}

class RecentSearchesController extends AsyncNotifier<List<RecentTripSearch>> {
  Future<void> _mutationQueue = Future<void>.value();
  Timer? _midnightTimer;

  @override
  Future<List<RecentTripSearch>> build() async {
    ref.onDispose(() => _midnightTimer?.cancel());
    _scheduleDailyPrune();
    final storage = ref.watch(recentSearchesStorageProvider);
    final encoded = await storage.read();
    if (encoded == null) return const [];

    final decoded = jsonDecode(encoded);
    if (decoded is! List<dynamic>) {
      throw const FormatException('Stored recent searches are invalid.');
    }
    final loaded = decoded.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Stored recent search is invalid.');
      }
      return RecentTripSearch.fromJson(item);
    }).toList();
    final normalized = _normalize(loaded, DateTime.now());
    if (!_sameList(loaded, normalized)) {
      await storage.write(_encode(normalized));
    }
    return normalized;
  }

  Future<void> record(TripSearchQuery query) => _enqueue(() async {
    final current = await future;
    final entry = RecentTripSearch.fromQuery(query);
    final updated = _normalize([
      entry,
      ...current.where((item) => !entry.hasSameCriteria(item)),
    ], DateTime.now());
    await _save(updated);
  });

  Future<void> remove(RecentTripSearch entry) => _enqueue(() async {
    final current = await future;
    final updated = current
        .where((item) => !item.hasSameCriteria(entry))
        .toList(growable: false);
    if (updated.length != current.length) await _save(updated);
  });

  Future<void> clear() => _enqueue(() async {
    final current = await future;
    if (current.isNotEmpty) await _save(const []);
  });

  Future<void> clearForAccountClosure() => _enqueue(() async {
    await ref.read(recentSearchesStorageProvider).write('[]');
    state = const AsyncData([]);
  });

  Future<void> pruneExpired({DateTime? now}) => _enqueue(() async {
    final current = await future;
    final updated = _normalize(current, now ?? DateTime.now());
    if (!_sameList(current, updated)) await _save(updated);
  });

  Future<void> _enqueue(Future<void> Function() operation) {
    final result = _mutationQueue.then((_) => operation());
    _mutationQueue = result.then<void>((_) {}, onError: (_, _) {});
    return result;
  }

  Future<void> _save(List<RecentTripSearch> entries) async {
    await ref.read(recentSearchesStorageProvider).write(_encode(entries));
    state = AsyncData(List.unmodifiable(entries));
  }

  String _encode(List<RecentTripSearch> entries) =>
      jsonEncode(entries.map((entry) => entry.toJson()).toList());

  List<RecentTripSearch> _normalize(
    Iterable<RecentTripSearch> entries,
    DateTime now,
  ) {
    final normalized = <RecentTripSearch>[];
    for (final entry in entries) {
      if (entry.isPastOn(now) ||
          normalized.any((item) => item.hasSameCriteria(entry))) {
        continue;
      }
      normalized.add(entry);
      if (normalized.length == 5) break;
    }
    return List.unmodifiable(normalized);
  }

  bool _sameList(List<RecentTripSearch> left, List<RecentTripSearch> right) =>
      left.length == right.length &&
      List.generate(
        left.length,
        (index) => left[index].hasSameCriteria(right[index]),
      ).every((same) => same);

  void _scheduleDailyPrune() {
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _midnightTimer = Timer(
      nextMidnight.difference(now) + const Duration(seconds: 1),
      () => unawaited(_pruneAndReschedule()),
    );
  }

  Future<void> _pruneAndReschedule() async {
    try {
      await pruneExpired();
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    } finally {
      _scheduleDailyPrune();
    }
  }
}

String _dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

String? _nullableDateKey(DateTime? date) =>
    date == null ? null : _dateKey(date);
