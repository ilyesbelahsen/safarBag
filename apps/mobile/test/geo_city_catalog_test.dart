import 'package:flutter_test/flutter_test.dart';
import 'package:safarbag_mobile/src/trips/geo_city_catalog.dart';
import 'package:safarbag_mobile/src/trips/trip_search_query.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'search is accent-insensitive and supports French and Arabic names',
    () async {
      final catalog = await GeoCityCatalog.load();

      expect(catalog.search('Sao Paulo').first.id, 3_448_439);
      expect(catalog.search('São Paulo, Brazil').first.id, 3_448_439);
      expect(catalog.search('الرياض').first.id, 108_410);
      expect(
        catalog.cityById(3_448_439)!.displayName('fr'),
        startsWith('São Paulo, '),
      );
      expect(
        catalog.cityById(3_448_439)!.displayName('ar'),
        startsWith('ساو باولو, '),
      );
    },
  );

  test('route and API search parameters retain GeoNames identifiers', () {
    const query = TripSearchQuery(
      originCityId: 2_988_507,
      destinationCityId: 2_996_944,
      mode: TripSearchMode.fullBag,
      luggageTypes: ['HOLD'],
    );

    expect(query.toQueryParameters(), {
      'originCityId': '2988507',
      'destinationCityId': '2996944',
      'luggageTypes': 'HOLD',
      'page': '1',
      'limit': '20',
    });
    expect(TripSearchQuery.fromRoute(query.toQueryParameters()), query);
    expect(
      () => TripSearchQuery.fromRoute({'originCityId': '0'}),
      throwsFormatException,
    );
  });
}
