import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safarbag_mobile/src/core/api_client.dart';
import 'package:safarbag_mobile/src/core/token_store.dart';
import 'package:safarbag_mobile/src/trips/trip.dart';
import 'package:safarbag_mobile/src/trips/trips_repository.dart';

void main() {
  test(
    'trip publication does not parse an unused response as a public trip',
    () async {
      final tokenStore = _NoSessionTokenStore();
      final client = ApiClient(
        tokenStore: tokenStore,
        baseUrl: 'https://example.test/api/v1/',
      );
      addTearDown(client.close);
      addTearDown(tokenStore.dispose);
      client.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            expect(options.method, 'POST');
            expect(options.path, 'trips');
            handler.resolve(
              Response<dynamic>(
                requestOptions: options,
                statusCode: 201,
                data: {'id': 'created-trip'},
              ),
            );
          },
        ),
      );

      final repository = ApiTripsRepository(client);
      await expectLater(
        repository.create(
          TripDraft(
            originCityId: 2_988_507,
            destinationCityId: 2_996_944,
            departureAt: DateTime(2030, 1, 2, 12),
            arrivalAt: DateTime(2030, 1, 2, 18),
            flightNumber: 'AF123',
            luggageOptions: const [
              TripLuggageOptionDraft(
                luggageType: 'HOLD',
                pricingMode: 'PER_KILO',
                totalGrams: 10_000,
                pricePerKgCents: 1_000,
              ),
            ],
          ),
        ),
        completes,
      );
    },
  );
}

class _NoSessionTokenStore extends TokenStore {
  _NoSessionTokenStore() : super(const FlutterSecureStorage());

  @override
  Future<AuthTokens?> read() async => null;
}
