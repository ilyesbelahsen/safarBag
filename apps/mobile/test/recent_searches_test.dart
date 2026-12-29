import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:safarbag_mobile/l10n/generated/app_localizations.dart';
import 'package:safarbag_mobile/src/auth/auth_controller.dart';
import 'package:safarbag_mobile/src/auth/user_profile.dart';
import 'package:safarbag_mobile/src/trips/city_picker_screen.dart';
import 'package:safarbag_mobile/src/trips/geo_city_catalog.dart';
import 'package:safarbag_mobile/src/trips/home_screen.dart';
import 'package:safarbag_mobile/src/trips/recent_searches.dart';
import 'package:safarbag_mobile/src/trips/trip_date_picker_screen.dart';
import 'package:safarbag_mobile/src/trips/trip_search_query.dart';

void main() {
  test(
    'recent searches deduplicate, keep five entries, and drop past dates',
    () async {
      final expired = RecentTripSearch.fromQuery(
        TripSearchQuery(
          originCityId: 2_988_507,
          destinationCityId: 2_996_944,
          mode: TripSearchMode.fullBag,
          luggageTypes: ['HOLD'],
          date: DateTime.now().subtract(const Duration(days: 1)),
        ),
      );
      final storage = _MemoryRecentSearchesStorage(
        jsonEncode([
          expired.toJson(),
          _query(1).toJson(),
          _query(1).toJson(),
          _query(2).toJson(),
          _query(3).toJson(),
          _query(4).toJson(),
          _query(5).toJson(),
          _query(6).toJson(),
        ]),
      );
      final container = ProviderContainer(
        overrides: [recentSearchesStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);

      final initial = await container.read(recentSearchesProvider.future);
      expect(initial, hasLength(5));
      expect(initial.any((entry) => entry.hasSameCriteria(expired)), isFalse);
      expect(
        initial.where((entry) => entry.hasSameCriteria(_query(1))),
        hasLength(1),
      );

      final controller = container.read(recentSearchesProvider.notifier);
      await controller.record(_query(1).toQuery().nextPage());
      await controller.record(_query(1).toQuery());
      await controller.record(_query(6).toQuery().nextPage());
      final updated = container.read(recentSearchesProvider).requireValue;
      expect(updated, hasLength(5));
      expect(updated.first.hasSameCriteria(_query(6)), isTrue);
      expect(
        updated.where((entry) => entry.hasSameCriteria(_query(1))),
        hasLength(1),
      );
      expect(
        updated.where((entry) => entry.hasSameCriteria(_query(6))),
        hasLength(1),
      );
    },
  );

  testWidgets('recent search tap replays the query and removal/clear work', (
    tester,
  ) async {
    final parisToLyon = _query(1);
    final lyonToParis = RecentTripSearch.fromQuery(
      TripSearchQuery(
        originCityId: 2_996_944,
        destinationCityId: 2_988_507,
        date: DateTime(2030, 1, 2),
        grams: 12_500,
      ),
    );
    final storage = _MemoryRecentSearchesStorage(
      jsonEncode([parisToLyon.toJson(), lyonToParis.toJson()]),
    );
    final router = _recentSearchRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SignedOutController.new),
          geoCityCatalogProvider.overrideWith(
            (ref) async => _testCityCatalog(),
          ),
          recentSearchesStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp.router(
          locale: const Locale('fr'),
          routerConfig: router,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            ...AppLocalizations.localizationsDelegates,
            GlobalMaterialLocalizations.delegate,
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Paris, France → Lyon, France'), findsOneWidget);
    expect(find.text('Lyon, France → Paris, France'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(Key('recent-search-${parisToLyon.storageKey}')),
    );
    await tester.tap(
      find.byKey(Key('recent-search-${parisToLyon.storageKey}')),
    );
    await tester.pumpAndSettle();
    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/search-results',
    );
    expect(
      find.text(
        'origin=2988507;destination=2996944;date=2030-01-01;grams=12500',
      ),
      findsOneWidget,
    );

    router.go('/home');
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(Key('remove-recent-search-${parisToLyon.storageKey}')),
    );
    await tester.tap(
      find.byKey(Key('remove-recent-search-${parisToLyon.storageKey}')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Paris, France → Lyon, France'), findsNothing);
    expect(find.text('Lyon, France → Paris, France'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('recent-searches-clear')));
    await tester.tap(find.byKey(const Key('recent-searches-clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('recent-searches-clear')), findsNothing);
    expect(find.text('Lyon, France → Paris, France'), findsNothing);
  });

  testWidgets('guest search is saved on-device and shown in recent searches', (
    tester,
  ) async {
    final storage = _MemoryRecentSearchesStorage();
    final router = _recentSearchRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SignedOutController.new),
          geoCityCatalogProvider.overrideWith(
            (ref) async => _testCityCatalog(),
          ),
          recentSearchesStorageProvider.overrideWithValue(storage),
        ],
        child: MaterialApp.router(
          locale: const Locale('fr'),
          routerConfig: router,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            ...AppLocalizations.localizationsDelegates,
            GlobalMaterialLocalizations.delegate,
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _selectCity(tester, 'departure-city', 'Paris', 2_988_507);
    await _selectCity(tester, 'arrival-city', 'Lyon', 2_996_944);
    await tester.enterText(
      find.byKey(const Key('weight-kilograms')),
      '12.5',
    );
    await tester.ensureVisible(find.byKey(const Key('search-trips')));
    await tester.tap(find.byKey(const Key('search-trips')));
    await tester.pumpAndSettle();

    expect(
      find.text('origin=2988507;destination=2996944;date=null;grams=12500'),
      findsOneWidget,
    );
    final encoded = jsonDecode(storage.value!) as List<dynamic>;
    expect(encoded, hasLength(1));
    expect(encoded.single, {
      'originCityId': 2_988_507,
      'destinationCityId': 2_996_944,
      'date': null,
      'mode': 'WEIGHT',
      'grams': 12_500,
      'luggageTypes': <String>[],
    });

    router.go('/home');
    await tester.pumpAndSettle();
    expect(find.text('Paris, France → Lyon, France'), findsOneWidget);
  });
}

RecentTripSearch _query(int day) => RecentTripSearch.fromQuery(
  TripSearchQuery(
    originCityId: 2_988_507,
    destinationCityId: 2_996_944,
    date: DateTime(2030, 1, day),
    grams: 12_500,
  ),
);

class _MemoryRecentSearchesStorage implements RecentSearchesStorage {
  _MemoryRecentSearchesStorage([this.value]);

  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String value) async {
    this.value = value;
  }
}

Future<void> _selectCity(
  WidgetTester tester,
  String fieldKey,
  String query,
  int cityId,
) async {
  await tester.tap(find.byKey(Key(fieldKey)));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('city-search')), query);
  await tester.pump(const Duration(milliseconds: 150));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('city-option-$cityId')));
  await tester.pumpAndSettle();
}

class _SignedOutController extends AuthController {
  @override
  Future<UserProfile?> build() async => null;
}

GoRouter _recentSearchRouter() => GoRouter(
  initialLocation: '/home',
  routes: [
    GoRoute(path: '/home', builder: (context, state) => const HomeScreen()),
    GoRoute(
      path: '/city-picker',
      builder: (context, state) => const CityPickerScreen(),
    ),
    GoRoute(
      path: '/trip-date',
      builder: (context, state) => TripDatePickerScreen(
        initialDate: DateTime.tryParse(
          state.uri.queryParameters['initial'] ?? '',
        ),
      ),
    ),
    GoRoute(
      path: '/search-results',
      name: 'searchResults',
      builder: (context, state) {
        final query = state.uri.queryParameters;
        return Scaffold(
          body: Text(
            'origin=${query['originCityId']};'
            'destination=${query['destinationCityId']};'
            'date=${query['date']};'
            'grams=${query['grams']}',
          ),
        );
      },
    ),
  ],
);

GeoCityCatalog _testCityCatalog() => GeoCityCatalog.fromJson({
  'normalization': <String, String>{},
  'countries': [
    {'code': 'FR', 'name': 'France', 'nameFr': 'France', 'nameAr': 'فرنسا'},
  ],
  'cities': [
    {
      'id': 2_988_507,
      'name': 'Paris',
      'country': 'FR',
      'nameFr': 'Paris',
      'nameAr': 'باريس',
      'population': 2_138_551,
      'searchText': 'paris\nfrance',
    },
    {
      'id': 2_996_944,
      'name': 'Lyon',
      'country': 'FR',
      'nameFr': 'Lyon',
      'nameAr': 'ليون',
      'population': 520_774,
      'searchText': 'lyon\nfrance',
    },
  ],
});
