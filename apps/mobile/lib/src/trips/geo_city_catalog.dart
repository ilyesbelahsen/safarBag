import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final geoCityCatalogProvider = FutureProvider<GeoCityCatalog>(
  (ref) => GeoCityCatalog.load(),
);

class GeoCityCatalog {
  GeoCityCatalog._({
    required List<GeoCity> cities,
    required Map<int, String> normalization,
  }) : _cities = List.unmodifiable(cities),
       _citiesById = Map.unmodifiable({
         for (final city in cities) city.id: city,
       }),
       _normalization = Map.unmodifiable(normalization);

  final List<GeoCity> _cities;
  final Map<int, GeoCity> _citiesById;
  final Map<int, String> _normalization;

  static Future<GeoCityCatalog> load() async {
    final contents = await rootBundle.loadString('assets/geonames/cities.json');
    final decoded = await Isolate.run(() => jsonDecode(contents));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The GeoNames catalogue is invalid.');
    }
    return GeoCityCatalog.fromJson(decoded);
  }

  factory GeoCityCatalog.fromJson(Map<String, dynamic> json) {
    final countriesJson = json['countries'];
    final citiesJson = json['cities'];
    final normalizationJson = json['normalization'];
    if (countriesJson is! List<dynamic> ||
        citiesJson is! List<dynamic> ||
        normalizationJson is! Map<String, dynamic>) {
      throw const FormatException('The GeoNames catalogue is invalid.');
    }

    final countries = <String, GeoCountry>{};
    for (final item in countriesJson) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('The GeoNames country list is invalid.');
      }
      final country = GeoCountry.fromJson(item);
      countries[country.code] = country;
    }

    final normalization = <int, String>{};
    for (final entry in normalizationJson.entries) {
      final codePoint = int.tryParse(entry.key);
      if (codePoint == null || entry.value is! String) {
        throw const FormatException(
          'The GeoNames search normalization data is invalid.',
        );
      }
      normalization[codePoint] = entry.value as String;
    }

    final cities = <GeoCity>[];
    for (final item in citiesJson) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('The GeoNames city list is invalid.');
      }
      final countryCode = item['country'];
      final country = countries[countryCode];
      if (country == null) {
        throw const FormatException(
          'The GeoNames city references an unknown country.',
        );
      }
      cities.add(GeoCity.fromJson(item, country));
    }

    return GeoCityCatalog._(cities: cities, normalization: normalization);
  }

  GeoCity? cityById(int? id) => id == null ? null : _citiesById[id];

  String formatCity(int? id, String fallback, String languageCode) =>
      cityById(id)?.displayName(languageCode) ?? fallback;

  List<GeoCity> search(String rawQuery, {int limit = 50}) {
    final query = normalizeSearchText(rawQuery);
    if (query.runes.length < 2 || limit <= 0) return const [];
    final queryWords = query.split(' ');
    final matches = <_CityMatch>[];

    for (final city in _cities) {
      var score = 4;
      for (final term in city.searchTerms) {
        if (term == query) {
          score = 0;
          break;
        }
        if (score > 1 && term.startsWith(query)) {
          score = 1;
        } else if (score > 2 && term.contains(query)) {
          score = 2;
        }
      }
      if (score == 4 &&
          !queryWords.every(
            (word) => city.searchTerms.any((term) => term.contains(word)),
          )) {
        continue;
      }
      matches.add(_CityMatch(city, score));
    }

    matches.sort((a, b) {
      final scoreOrder = a.score.compareTo(b.score);
      if (scoreOrder != 0) return scoreOrder;
      final populationOrder = b.city.population.compareTo(a.city.population);
      return populationOrder != 0
          ? populationOrder
          : a.city.id.compareTo(b.city.id);
    });
    return matches
        .take(limit)
        .map((match) => match.city)
        .toList(growable: false);
  }

  String normalizeSearchText(String value) {
    final normalized = StringBuffer();
    for (final rune in value.runes) {
      normalized.write(
        _normalization[rune] ?? String.fromCharCode(rune).toLowerCase(),
      );
    }
    return normalized.toString().trim().replaceAll(RegExp(r'\s+'), ' ');
  }
}

class GeoCountry {
  const GeoCountry({
    required this.code,
    required this.name,
    this.nameFr,
    this.nameAr,
  });

  final String code;
  final String name;
  final String? nameFr;
  final String? nameAr;

  String displayName(String languageCode) => switch (languageCode) {
    'ar' => nameAr ?? nameFr ?? name,
    'fr' => nameFr ?? name,
    _ => name,
  };

  factory GeoCountry.fromJson(Map<String, dynamic> json) {
    final code = json['code'];
    final name = json['name'];
    final nameFr = json['nameFr'];
    final nameAr = json['nameAr'];
    if (code is! String ||
        name is! String ||
        (nameFr != null && nameFr is! String) ||
        (nameAr != null && nameAr is! String)) {
      throw const FormatException('The GeoNames country is invalid.');
    }
    return GeoCountry(
      code: code,
      name: name,
      nameFr: nameFr as String?,
      nameAr: nameAr as String?,
    );
  }
}

class GeoCity {
  const GeoCity({
    required this.id,
    required this.name,
    required this.country,
    required this.population,
    required this.searchTerms,
    this.nameFr,
    this.nameAr,
  });

  final int id;
  final String name;
  final String? nameFr;
  final String? nameAr;
  final GeoCountry country;
  final int population;
  final List<String> searchTerms;

  String displayName(String languageCode) {
    final cityName = switch (languageCode) {
      'ar' => nameAr ?? nameFr ?? name,
      'fr' => nameFr ?? name,
      _ => name,
    };
    return '$cityName, ${country.displayName(languageCode)}';
  }

  factory GeoCity.fromJson(Map<String, dynamic> json, GeoCountry country) {
    final id = json['id'];
    final name = json['name'];
    final nameFr = json['nameFr'];
    final nameAr = json['nameAr'];
    final population = json['population'];
    final searchText = json['searchText'];
    if (id is! int ||
        name is! String ||
        population is! int ||
        searchText is! String ||
        (nameFr != null && nameFr is! String) ||
        (nameAr != null && nameAr is! String)) {
      throw const FormatException('The GeoNames city is invalid.');
    }
    return GeoCity(
      id: id,
      name: name,
      nameFr: nameFr as String?,
      nameAr: nameAr as String?,
      country: country,
      population: population,
      searchTerms: List.unmodifiable(searchText.split('\n')),
    );
  }
}

class _CityMatch {
  const _CityMatch(this.city, this.score);

  final GeoCity city;
  final int score;
}
