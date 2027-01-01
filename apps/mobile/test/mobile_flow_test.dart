import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:safarbag_mobile/l10n/generated/app_localizations.dart';
import 'package:safarbag_mobile/src/app.dart';
import 'package:safarbag_mobile/src/auth/auth_controller.dart';
import 'package:safarbag_mobile/src/auth/auth_repository.dart';
import 'package:safarbag_mobile/src/auth/login_screen.dart';
import 'package:safarbag_mobile/src/auth/user_profile.dart';
import 'package:safarbag_mobile/src/core/providers.dart';
import 'package:safarbag_mobile/src/core/token_store.dart';
import 'package:safarbag_mobile/src/bookings/booking.dart';
import 'package:safarbag_mobile/src/profile/reviews_repository.dart';
import 'package:safarbag_mobile/src/profile/reviews_screen.dart';
import 'package:safarbag_mobile/src/settings/locale_controller.dart';
import 'package:safarbag_mobile/src/bookings/booking_luggage_display.dart';
import 'package:safarbag_mobile/src/bookings/booking_request_screen.dart';
import 'package:safarbag_mobile/src/bookings/bookings_repository.dart';
import 'package:safarbag_mobile/src/messages/messages_repository.dart';
import 'package:safarbag_mobile/src/bookings/my_bookings_screen.dart';
import 'package:safarbag_mobile/src/common/app_bottom_navigation_bar.dart';
import 'package:safarbag_mobile/src/profile/profile_edit_screen.dart';
import 'package:safarbag_mobile/src/profile/profile_screen.dart';
import 'package:safarbag_mobile/src/theme/app_theme.dart';
import 'package:safarbag_mobile/src/trips/city_picker_screen.dart';
import 'package:safarbag_mobile/src/trips/geo_city_catalog.dart';
import 'package:safarbag_mobile/src/trips/home_screen.dart';
import 'package:safarbag_mobile/src/trips/my_trips_screen.dart';
import 'package:safarbag_mobile/src/trips/publish_trip_screen.dart';
import 'package:safarbag_mobile/src/trips/public_traveler_summary.dart';
import 'package:safarbag_mobile/src/trips/public_traveler_repository.dart';
import 'package:safarbag_mobile/src/trips/public_traveler_screen.dart';
import 'package:safarbag_mobile/src/trips/search_results_screen.dart';
import 'package:safarbag_mobile/src/trips/trip_detail_screen.dart';
import 'package:safarbag_mobile/src/trips/trip_date_picker_screen.dart';
import 'package:safarbag_mobile/src/trips/trip_management_screen.dart';
import 'package:safarbag_mobile/src/trips/trip_search_query.dart';
import 'package:safarbag_mobile/src/trips/trip.dart';
import 'package:safarbag_mobile/src/trips/trips_repository.dart';

void main() {
  testWidgets('public traveler summary opens the full profile', (tester) async {
    final router = GoRouter(
      initialLocation: '/summary',
      routes: [
        GoRoute(
          path: '/summary',
          builder: (context, state) => Scaffold(
            body: PublicTravelerSummary(traveler: _booking.trip.traveler!),
          ),
        ),
        GoRoute(
          path: '/travelers/:travelerId',
          builder: (context, state) => Scaffold(
            body: Text('full-profile-${state.pathParameters['travelerId']}'),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(_localizedRouter(router));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('public-traveler-summary-traveler-1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('full-profile-traveler-1'), findsOneWidget);
  });

  test('full-bag bookings display their option instead of zero kilograms', () {
    final booking = Booking(
      id: 'full-booking',
      tripId: 'trip-1',
      grams: 0,
      declaredValueCents: 0,
      status: 'REQUESTED',
      expiresAt: null,
      createdAt: DateTime.utc(2029),
      items: const [],
      luggageLines: const [
        BookingLuggageLine(
          luggageOptionId: 'hold-option',
          luggageType: 'HOLD',
          pricingMode: 'FULL',
          grams: null,
          transportAmountCents: 2_000,
          serviceFeeCents: 300,
          totalAmountCents: 2_300,
          items: [],
        ),
      ],
      recipient: null,
      trip: _booking.trip,
    );

    expect(
      bookingLuggageSummary(
        booking,
        lookupAppLocalizations(const Locale('fr')),
        'fr',
      ),
      'Soute : Complet',
    );
  });

  testWidgets('trip cards show only the API fee-inclusive prices', (
    tester,
  ) async {
    final overrides = [
      geoCityCatalogProvider.overrideWith((ref) async => _testCityCatalog()),
    ];
    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: _localizedApp(
          Scaffold(body: TripCard(trip: _trip, grams: 3_000)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('34,50'), findsOneWidget);
    expect(find.textContaining('pour 3 kg'), findsNothing);

    await tester.pumpWidget(
      ProviderScope(
        overrides: overrides,
        child: _localizedApp(Scaffold(body: TripCard(trip: _trip))),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('11,50'), findsOneWidget);
    expect(find.textContaining('Dès'), findsOneWidget);
    expect(find.textContaining('/ kg'), findsNothing);
  });

  testWidgets('trip detail shows only the API fee-inclusive price', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
          tripDetailForWeightProvider(('trip-1', 3_000))
              .overrideWith((ref) async => _trip),
          geoCityCatalogProvider.overrideWith(
            (ref) async => _testCityCatalog(),
          ),
        ],
        child: _localizedApp(
          const TripDetailScreen(tripId: 'trip-1', initialGrams: 3_000),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Prix du voyageur par kilo'), findsNothing);
    expect(find.textContaining('Frais SafarBag'), findsNothing);
    expect(find.textContaining('3 kg ×'), findsNothing);
    expect(find.textContaining('34,50'), findsOneWidget);
  });

  test('legacy booking without a recipient can be decoded', () {
    final booking = Booking.fromJson({
      'id': 'booking-legacy',
      'tripId': 'trip-legacy',
      'grams': 1_000,
      'declaredValueCents': 0,
      'status': 'EXPIRED',
      'expiresAt': '2026-12-29T12:00:00.000Z',
      'createdAt': '2026-12-28T12:00:00.000Z',
      'parcelItems': [],
      'recipient': null,
      'trip': {
        'originCity': 'Paris',
        'destinationCity': 'Lyon',
        'departureAt': '2027-01-10T12:00:00.000Z',
        'luggageType': 'HOLD',
        'pricePerKgCents': 1_000,
        'instantBooking': false,
      },
    });

    expect(booking.recipient, isNull);
    expect(booking.items, isEmpty);
  });

  testWidgets(
    'empty departure and arrival fields show one label, not stacked text',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(child: _localizedApp(const HomeScreen())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ville de départ'), findsOneWidget);
      expect(find.text('Ville d’arrivée'), findsOneWidget);
      expect(find.text('Choisir une ville'), findsNothing);
    },
  );

  testWidgets('route search criteria prefill the home search form', (
    tester,
  ) async {
    final query = TripSearchQuery(
      originCityId: 2_988_507,
      destinationCityId: 2_996_944,
      date: DateTime(2030, 1, 2),
      grams: 2_500,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          geoCityCatalogProvider.overrideWith(
            (ref) async => _testCityCatalog(),
          ),
        ],
        child: _localizedApp(HomeScreen(initialQuery: query)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Paris, France'), findsOneWidget);
    expect(find.text('Lyon, France'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const Key('travel-date')))
          .controller!
          .text,
      isNotEmpty,
    );
    expect(find.textContaining('2,5 kg'), findsOneWidget);
  });

  testWidgets('opens on guest search and allows private login to be closed', (
    tester,
  ) async {
    _setTallViewport(tester);
    final authRepository = _FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignInController(_profile),
          ),
          authRepositoryProvider.overrideWithValue(authRepository),
          localeControllerProvider.overrideWith(_FrenchLocaleController.new),
        ],
        child: const SafarBagApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('departure-city')), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsNothing);
    expect(find.byTooltip('Profil'), findsNothing);
    final navigation = find.byType(AppBottomNavigationBar);
    expect(navigation, findsOneWidget);
    expect(
      find.descendant(of: navigation, matching: find.byType(InkWell)),
      findsNWidgets(5),
    );

    await tester.tap(find.text('Vos trajets'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-continue-email')), findsOneWidget);
    await tester.tap(find.byKey(const Key('close-login')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('departure-city')), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsNothing);

    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-continue-email')), findsOneWidget);
    await tester.tap(find.byKey(const Key('close-login')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('departure-city')), findsOneWidget);

    await tester.tap(find.byKey(const Key('guest-language-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Anglais'));
    await tester.pumpAndSettle();
    expect(find.text('Search'), findsOneWidget);

    await tester.tap(find.byKey(const Key('guest-language-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Arabic'));
    await tester.pumpAndSettle();
    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('departure-city'))),
      ),
      TextDirection.rtl,
    );

    await tester.tap(find.text('الملف الشخصي'));
    await tester.pumpAndSettle();
    await _completeSignIn(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(SafarBagApp)),
    );
    expect(container.read(authControllerProvider).value, _profile);
    expect(find.text('test@example.com'), findsNWidgets(2));
    await tester.tap(find.byKey(const Key('profile-account-tab')));
    await tester.pumpAndSettle();
    expect(find.text('قريبًا'), findsWidgets);
    expect(find.byKey(const Key('profile-password')), findsOneWidget);
    expect(find.byKey(const Key('sign-out')), findsOneWidget);

    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('departure-city')), findsOneWidget);
    expect(find.text('test@example.com'), findsNothing);
  });

  testWidgets(
    'an expired session clears private screens back to guest search',
    (tester) async {
      _setTallViewport(tester);
      final tokenStore = _FakeTokenStore();
      addTearDown(tokenStore.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            tokenStoreProvider.overrideWithValue(tokenStore),
            authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
            localeControllerProvider.overrideWith(_FrenchLocaleController.new),
          ],
          child: const SafarBagApp(),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('test@example.com'), findsNWidgets(2));

      tokenStore.expire();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('departure-city')), findsOneWidget);
      expect(find.text('test@example.com'), findsNothing);
    },
  );

  testWidgets('Messages tab requires sign-in and opens the private inbox', (
    tester,
  ) async {
    _setTallViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignInController(_profile),
          ),
          localeControllerProvider.overrideWith(_FrenchLocaleController.new),
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository()),
          messageConversationsProvider(const MessageConversationsKey(1))
              .overrideWith(
                (ref) async => const MessageConversationsPage(
                  conversations: [],
                  page: 1,
                  totalPages: 0,
                ),
              ),
        ],
        child: const SafarBagApp(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-continue-email')), findsOneWidget);
    await _completeSignIn(tester);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Aucune conversation pour le moment. Vous pouvez contacter un voyageur depuis le détail d’un trajet.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('login asks for an email and then a password', (tester) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SignedOutController.new),
          authRepositoryProvider.overrideWithValue(repository),
        ],
        child: _localizedApp(const LoginScreen()),
      ),
    );

    await tester.tap(find.byKey(const Key('login-continue-email')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'test@example.com',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-password')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'test-password123',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(repository.signedInEmail, 'test@example.com');
    expect(repository.signedInPassword, 'test-password123');
  });

  testWidgets('registration verifies email and preserves prior steps', (
    tester,
  ) async {
    _setTallViewport(tester);
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SignedOutController.new),
          authRepositoryProvider.overrideWithValue(repository),
        ],
        child: _localizedApp(const LoginScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('login-open-registration')));
    await tester.pumpAndSettle();
    expect(find.text('Étape 1 sur 6'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('login-email')),
      'new@example.com',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(repository.requestedEmail, 'new@example.com');
    await tester.enterText(
      find.byKey(const Key('registration-code')),
      '123456',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Étape 2 sur 6'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('registration-first-name')),
      'New',
    );
    await tester.enterText(
      find.byKey(const Key('registration-last-name')),
      'Member',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Étape 3 sur 6'), findsOneWidget);
    await tester.tap(find.byKey(const Key('login-back')));
    await tester.pumpAndSettle();
    expect(find.text('Étape 2 sur 6'), findsOneWidget);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const Key('registration-first-name')),
          )
          .controller!
          .text,
      'New',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('registration-birth-date')),
      '2000-01-01',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Étape 4 sur 6'), findsOneWidget);
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Étape 5 sur 6'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('login-password')),
      'secure-password-123',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Étape 6 sur 6'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('registration-phone')),
      '+33612345678',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();
    expect(repository.registeredEmail, 'new@example.com');
    expect(repository.registeredPhone, '+33612345678');
  });

  testWidgets('publish wizard validates city uniqueness and advances by step', (
    tester,
  ) async {
    _setTallViewport(tester);
    final router = _publishWizardRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SignedOutController.new),
          geoCityCatalogProvider.overrideWith(
            (ref) async => _testCityCatalog(),
          ),
        ],
        child: _localizedRouter(router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('publish-wizard-step')), findsOneWidget);
    expect(find.text('D’où partez-vous ?'), findsOneWidget);
    expect(find.text('Étape 1 sur 7'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byKey(const Key('trip-destination')), findsNothing);

    await _selectCity(tester, 'trip-origin', 'Paris', 2_988_507);
    await tester.tap(find.byKey(const Key('publish-wizard-next')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('trip-destination')), findsOneWidget);
    expect(find.text('Où allez-vous ?'), findsOneWidget);

    await _selectCity(tester, 'trip-destination', 'Paris', 2_988_507);
    await tester.tap(find.byKey(const Key('publish-wizard-next')));
    await tester.pumpAndSettle();
    expect(
      find.text('Les villes de départ et d’arrivée doivent être différentes.'),
      findsOneWidget,
    );
    expect(find.text('Étape 2 sur 7'), findsOneWidget);

    await _selectCity(tester, 'trip-destination', 'Lyon', 2_996_944);
    await _continueWizard(tester);
    expect(find.text('Étape 3 sur 7'), findsOneWidget);
    await _continueWizard(tester);
    expect(find.byKey(const Key('trip-time')), findsOneWidget);
    expect(find.byKey(const Key('trip-luggage-available-HOLD')), findsNothing);

    await _chooseTime(tester, 'trip-time');
    await _chooseTime(tester, 'trip-arrival-time', hour: 13);
    await _continueWizard(tester);
    expect(
      find.byKey(const Key('trip-luggage-available-HOLD')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('trip-luggage-available-CABIN')), findsNothing);
    expect(
      find.byKey(const Key('trip-luggage-available-BACKPACK')),
      findsNothing,
    );
    await tester.enterText(
      find.byKey(const Key('trip-luggage-available-HOLD')),
      '12',
    );
    await tester.enterText(
      find.byKey(const Key('trip-luggage-price-HOLD')),
      '12.50',
    );
    await _continueWizard(tester);
    expect(find.text('Étape 5 sur 7'), findsOneWidget);
  });

  testWidgets('publish wizard remains right-to-left in Arabic', (tester) async {
    _setTallViewport(tester);
    final router = _publishWizardRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SignedOutController.new),
        ],
        child: _localizedRouter(router, locale: const Locale('ar')),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('publish-wizard-step'))),
      ),
      TextDirection.rtl,
    );
    expect(find.text('الخطوة 1 من 7'), findsOneWidget);
  });

  testWidgets(
    'guest can complete wizard, log in, review edits, and publish only on confirmation',
    (tester) async {
      _setTallViewport(tester);
      final authRepository = _FakeAuthRepository();
      final tripsRepository = _FakeTripsRepository();
      final router = _publishWizardRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignInController(_profile),
            ),
            authRepositoryProvider.overrideWithValue(authRepository),
            tripsRepositoryProvider.overrideWithValue(tripsRepository),
            geoCityCatalogProvider.overrideWith(
              (ref) async => _testCityCatalog(),
            ),
          ],
          child: _localizedRouter(router),
        ),
      );
      await tester.pumpAndSettle();

      await _advancePublishWizardToReview(tester);
      expect(find.text('Récapitulatif du trajet'), findsOneWidget);
      expect(find.text('AF1234'), findsOneWidget);
      expect(find.byKey(const Key('login-email')), findsNothing);
      expect(tripsRepository.createdDrafts, isEmpty);

      await tester.tap(find.byKey(const Key('publish-edit-step-4')));
      await tester.pumpAndSettle();
      expect(find.text('Étape 5 sur 7'), findsOneWidget);
      expect(find.text('AF1234'), findsOneWidget);
      await tester.tap(find.byKey(const Key('publish-wizard-next')));
      await tester.pumpAndSettle();
      expect(find.text('Étape 6 sur 7'), findsOneWidget);
      expect(
        tester
            .widget<CheckboxListTile>(
              find.byKey(const Key('trip-instant-booking')),
            )
            .value,
        isFalse,
      );
      await tester.tap(find.byKey(const Key('trip-instant-booking')));
      await tester.tap(find.byKey(const Key('publish-wizard-next')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('publish-trip-submit')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('login-continue-email')), findsOneWidget);
      await _completeSignIn(tester);
      await tester.pumpAndSettle();
      expect(tripsRepository.createdDrafts, isEmpty);
      expect(find.text('Récapitulatif du trajet'), findsOneWidget);
      expect(find.text('Paris, France'), findsOneWidget);
      expect(find.text('Lyon, France'), findsOneWidget);
      expect(find.text('AF1234'), findsOneWidget);
      expect(find.text('Activée'), findsOneWidget);

      await tester.tap(find.byKey(const Key('publish-trip-submit')));
      await tester.pumpAndSettle();
      expect(tripsRepository.createdDrafts, hasLength(1));
      expect(tripsRepository.createdDrafts.single.flightNumber, 'AF1234');
      expect(tripsRepository.createdDrafts.single.instantBooking, isTrue);
      expect(find.text('my-trips-destination'), findsOneWidget);
    },
  );

  testWidgets('unverified account can fill wizard but cannot publish', (
    tester,
  ) async {
    _setTallViewport(tester);
    final tripsRepository = _FakeTripsRepository();
    final router = _publishWizardRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_unverifiedProfile),
          ),
          tripsRepositoryProvider.overrideWithValue(tripsRepository),
          geoCityCatalogProvider.overrideWith(
            (ref) async => _testCityCatalog(),
          ),
        ],
        child: _localizedRouter(router),
      ),
    );
    await tester.pumpAndSettle();

    await _advancePublishWizardToReview(tester);
    expect(find.textContaining('Une vérification séparée'), findsOneWidget);
    await tester.tap(find.byKey(const Key('publish-trip-submit')));
    await tester.pumpAndSettle();
    expect(tripsRepository.createdDrafts, isEmpty);
    expect(find.textContaining('Une vérification séparée'), findsWidgets);
  });

  testWidgets(
    'wizard close confirms discarding and keeps draft when cancelled',
    (tester) async {
      _setTallViewport(tester);
      final router = _publishWizardRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(_SignedOutController.new),
            geoCityCatalogProvider.overrideWith(
              (ref) async => _testCityCatalog(),
            ),
          ],
          child: _localizedRouter(router),
        ),
      );
      await tester.pumpAndSettle();
      await _selectCity(tester, 'trip-origin', 'Paris', 2_988_507);
      expect(find.byKey(const Key('publish-wizard-close')), findsNothing);
      await tester.tap(find.byKey(const Key('publish-wizard-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('publish-wizard-discard')), findsOneWidget);

      await tester.tap(find.text('Continuer la saisie'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('trip-origin')), findsOneWidget);

      await tester.tap(find.byKey(const Key('publish-wizard-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('publish-wizard-discard')));
      await tester.pumpAndSettle();
      expect(find.text('home-screen'), findsOneWidget);
    },
  );

  testWidgets('unverified users cannot request a booking', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_unverifiedProfile),
          ),
          tripDetailProvider('trip-1').overrideWith((ref) async => _trip),
        ],
        child: _localizedApp(const BookingRequestScreen(tripId: 'trip-1')),
      ),
    );
    await tester.pumpAndSettle();

    final requestButton = tester.widget<FilledButton>(
      find.byKey(const Key('booking-submit')),
    );
    expect(requestButton.onPressed, isNull);
    expect(find.textContaining('Une vérification séparée'), findsOneWidget);
  });

  testWidgets('booking request requires recipient e-mail even with a phone', (
    tester,
  ) async {
    _setTallViewport(tester);
    final repository = _FakeBookingsRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
          tripsRepositoryProvider.overrideWithValue(_FakeTripsRepository()),
          bookingsRepositoryProvider.overrideWithValue(repository),
          tripDetailProvider('trip-1').overrideWith((ref) async => _trip),
        ],
        child: _localizedApp(
          const BookingRequestScreen(tripId: 'trip-1', initialGrams: 1_000),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('parcel-description-HOLD-0')),
      'Books',
    );
    await tester.enterText(find.byKey(const Key('parcel-value-HOLD-0')), '25');
    await tester.enterText(find.byKey(const Key('recipient-name')), 'Alex');
    await tester.enterText(
      find.byKey(const Key('recipient-phone')),
      '+33612345678',
    );
    await tester.ensureVisible(find.byKey(const Key('booking-submit')));
    await tester.tap(find.byKey(const Key('booking-submit')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'L’adresse e-mail du récepteur est obligatoire pour lui envoyer le code de livraison.',
      ),
      findsOneWidget,
    );
    expect(repository.requestedDrafts, isEmpty);
  });

  testWidgets('booking recap reuses and allows modifying searched weight', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
          tripsRepositoryProvider.overrideWithValue(_FakeTripsRepository()),
          tripDetailForWeightProvider(('trip-1', 3_000))
              .overrideWith((ref) async => _trip),
          geoCityCatalogProvider.overrideWith(
            (ref) async => _testCityCatalog(),
          ),
        ],
        child: _localizedApp(
          const BookingRequestScreen(tripId: 'trip-1', initialGrams: 3_000),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('booking-grams')), findsNothing);
    expect(find.text('Soute · 3 kg'), findsOneWidget);
    expect(find.textContaining('34,50'), findsOneWidget);
    expect(find.text('Aucun montant débité.'), findsOneWidget);
  });

  testWidgets(
    'guest can open trip detail and keep booking form through login without auto-send',
    (tester) async {
      _setTallViewport(tester);
      final authRepository = _FakeAuthRepository();
      final bookingsRepository = _FakeBookingsRepository();
      final router = GoRouter(
        initialLocation: '/trips/trip-1',
        routes: [
          ShellRoute(
            builder: (context, state, child) => Scaffold(
              body: child,
              bottomNavigationBar: NavigationBar(
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    label: 'Rechercher',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.add),
                    label: 'Publier',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.luggage_outlined),
                    label: 'Vos trajets',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.chat_bubble_outline),
                    label: 'Messages',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    label: 'Profil',
                  ),
                ],
              ),
            ),
            routes: [
              GoRoute(
                path: '/trips/:tripId',
                builder: (context, state) => TripDetailScreen(
                  tripId: state.pathParameters['tripId']!,
                  initialLuggageSelections: const [
                    TripLuggageSelection(
                      luggageType: 'HOLD',
                      mode: LuggageSelectionMode.perKilo,
                      grams: 1_000,
                    ),
                  ],
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/trips/:tripId/book',
            name: 'bookingRequest',
            builder: (context, state) => BookingRequestScreen(
              tripId: state.pathParameters['tripId']!,
              initialLuggageSelections:
                  state.uri.queryParameters['luggage'] == null
                  ? null
                  : decodeLuggageSelections(
                      state.uri.queryParameters['luggage']!,
                    ),
            ),
          ),
          GoRoute(
            path: '/my-trips',
            builder: (context, state) =>
                const Scaffold(body: Text('bookings-destination')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignInController(_profile),
            ),
            authRepositoryProvider.overrideWithValue(authRepository),
            tripsRepositoryProvider.overrideWithValue(_FakeTripsRepository()),
            tripDetailProvider('trip-1').overrideWith((ref) async => _trip),
            bookingsRepositoryProvider.overrideWithValue(bookingsRepository),
          ],
          child: _localizedRouter(router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      final requestButton = tester.widget<FilledButton>(
        find.byKey(const Key('request-booking')),
      );
      expect(requestButton.onPressed, isNotNull);
      await tester.tap(find.byKey(const Key('request-booking')));
      await tester.pumpAndSettle();
      expect(find.text('Soute · 1 kg'), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Aucun montant débité.'), findsOneWidget);
      expect(find.byKey(const Key('payment-paypal')), findsNothing);

      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const Key('booking-total-price'))).data,
        contains('11,50'),
      );
      await tester.enterText(
        find.byKey(const Key('parcel-description-HOLD-0')),
        'Books',
      );
      await tester.enterText(
        find.byKey(const Key('parcel-value-HOLD-0')),
        '25',
      );
      await tester.enterText(find.byKey(const Key('recipient-name')), 'Alex');
      await tester.enterText(
        find.byKey(const Key('recipient-email')),
        'alex@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('booking-message')),
        'Merci pour votre aide.',
      );
      await tester.ensureVisible(find.byKey(const Key('booking-submit')));
      await tester.tap(find.byKey(const Key('booking-submit')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login-continue-email')), findsOneWidget);
      await _completeSignIn(tester);
      expect(bookingsRepository.requestedDrafts, isEmpty);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const Key('parcel-description-HOLD-0')),
            )
            .controller!
            .text,
        'Books',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('recipient-name')))
            .controller!
            .text,
        'Alex',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('booking-message')))
            .controller!
            .text,
        'Merci pour votre aide.',
      );

      await tester.ensureVisible(find.byKey(const Key('booking-submit')));
      await tester.tap(find.byKey(const Key('booking-submit')));
      await tester.pumpAndSettle();
      expect(bookingsRepository.requestedDrafts, hasLength(1));
      expect(
        bookingsRepository.requestedDrafts.single.message,
        'Merci pour votre aide.',
      );
      expect(find.text('bookings-destination'), findsOneWidget);
    },
  );

  testWidgets('traveler can accept a received booking', (tester) async {
    final repository = _FakeBookingsRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
          bookingsRepositoryProvider.overrideWithValue(repository),
          bookingsPageProvider(const BookingPageKey(received: false, page: 1))
              .overrideWith(
                (ref) async =>
                    const BookingPage(bookings: [], page: 1, totalPages: 1),
              ),
          bookingsPageProvider(const BookingPageKey(received: true, page: 1))
              .overrideWith(
                (ref) async =>
                    BookingPage(bookings: [_booking], page: 1, totalPages: 1),
              ),
        ],
        child: _localizedApp(const Scaffold(body: MyBookingsScreen())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reçues'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('accept-booking-booking-1')));
    await tester.pumpAndSettle();

    expect(repository.acceptedBookingIds, ['booking-1']);
  });

  testWidgets(
    'traveler sees earnings and each luggage line without repeated trip details',
    (tester) async {
      final booking = Booking(
        id: 'booking-1',
        tripId: _booking.tripId,
        grams: 2_500,
        declaredValueCents: _booking.declaredValueCents,
        status: 'REQUESTED',
        expiresAt: _booking.expiresAt,
        createdAt: _booking.createdAt,
        items: _booking.items,
        luggageLines: const [
          BookingLuggageLine(
            luggageOptionId: 'hold-option',
            luggageType: 'HOLD',
            pricingMode: 'FULL',
            grams: null,
            transportAmountCents: 2_000,
            serviceFeeCents: 300,
            totalAmountCents: 2_300,
            items: [],
          ),
          BookingLuggageLine(
            luggageOptionId: 'cabin-option',
            luggageType: 'CABIN',
            pricingMode: 'PER_KILO',
            grams: 2_500,
            transportAmountCents: 1_000,
            serviceFeeCents: 150,
            totalAmountCents: 1_150,
            items: [],
          ),
        ],
        recipient: _booking.recipient,
        trip: _booking.trip,
        transportAmountCents: 3_000,
        serviceFeeCents: 450,
        totalAmountCents: 3_450,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            geoCityCatalogProvider.overrideWith(
              (ref) async => _testCityCatalog(),
            ),
          ],
          child: _localizedApp(
            Scaffold(
              body: BookingCard(
                booking: booking,
                received: true,
                showTripContext: false,
                currentUserVerified: true,
                actionPending: false,
                onAction: (_) {},
                onConfirmDelivery: (String _) {},
                onOpenDispute: (String _) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('booking-traveler-payout-booking-1')),
            )
            .data,
        contains('30,00'),
      );
      expect(find.textContaining('30,00'), findsOneWidget);
      expect(find.text('Soute : Complet'), findsOneWidget);
      expect(find.text('Cabine : 2,5 kg'), findsOneWidget);
      expect(find.textContaining('Paris'), findsNothing);
      expect(find.textContaining('Total, frais compris'), findsNothing);
    },
  );

  testWidgets('traveler confirms pickup only after inspecting the parcel', (
    tester,
  ) async {
    final repository = _FakeBookingsRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
          bookingsRepositoryProvider.overrideWithValue(repository),
          bookingsPageProvider(const BookingPageKey(received: false, page: 1))
              .overrideWith(
                (ref) async =>
                    const BookingPage(bookings: [], page: 1, totalPages: 1),
              ),
          bookingsPageProvider(const BookingPageKey(received: true, page: 1))
              .overrideWith(
                (ref) async => BookingPage(
                  bookings: [_bookingWithStatus('ACCEPTED')],
                  page: 1,
                  totalPages: 1,
                ),
              ),
        ],
        child: _localizedApp(const Scaffold(body: MyBookingsScreen())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reçues'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('pickup-booking-booking-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('inspecté le colis'), findsOneWidget);
    final confirmation = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Confirmer la prise en charge'),
    );
    await tester.tap(confirmation.last);
    await tester.pumpAndSettle();

    expect(repository.pickupBookingIds, ['booking-1']);
  });

  testWidgets(
    'traveler enters delivery code and either participant can dispute',
    (tester) async {
      _setTallViewport(tester);
      final repository = _FakeBookingsRepository();
      final pickedUp = _bookingWithStatus(
        'PICKED_UP',
        delivery: const BookingDelivery(
          attemptsRemaining: 15,
          sendsRemaining: 9,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            bookingsRepositoryProvider.overrideWithValue(repository),
            bookingsPageProvider(const BookingPageKey(received: false, page: 1))
                .overrideWith(
                  (ref) async =>
                      const BookingPage(bookings: [], page: 1, totalPages: 1),
                ),
            bookingsPageProvider(const BookingPageKey(received: true, page: 1))
                .overrideWith(
                  (ref) async =>
                      BookingPage(bookings: [pickedUp], page: 1, totalPages: 1),
                ),
          ],
          child: _localizedApp(const Scaffold(body: MyBookingsScreen())),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reçues'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('delivery-code-booking-1')), findsOneWidget);
      expect(find.byKey(const Key('open-dispute-booking-1')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('delivery-code-booking-1')),
        '123456',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('verify-delivery-code-booking-1')));
      await tester.pumpAndSettle();
      expect(repository.confirmedDeliveries, [('booking-1', '123456')]);

      await tester.ensureVisible(
        find.byKey(const Key('open-dispute-booking-1')),
      );
      await tester.tap(find.byKey(const Key('open-dispute-booking-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('submit-dispute-booking-1')));
      await tester.pumpAndSettle();
      expect(repository.openedDisputes, isEmpty);
      await tester.enterText(
        find.byKey(const Key('dispute-reason-booking-1')),
        'Le colis est endommagé.',
      );
      await tester.tap(find.byKey(const Key('submit-dispute-booking-1')));
      await tester.pumpAndSettle();
      expect(repository.openedDisputes, [
        ('booking-1', 'Le colis est endommagé.'),
      ]);
    },
  );

  testWidgets(
    'locked delivery code input is hidden while dispute stays available',
    (tester) async {
      final locked = _bookingWithStatus(
        'PICKED_UP',
        delivery: const BookingDelivery(
          attemptsRemaining: 0,
          sendsRemaining: 5,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            bookingsPageProvider(const BookingPageKey(received: false, page: 1))
                .overrideWith(
                  (ref) async =>
                      const BookingPage(bookings: [], page: 1, totalPages: 1),
                ),
            bookingsPageProvider(const BookingPageKey(received: true, page: 1))
                .overrideWith(
                  (ref) async =>
                      BookingPage(bookings: [locked], page: 1, totalPages: 1),
                ),
          ],
          child: _localizedApp(const Scaffold(body: MyBookingsScreen())),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reçues'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('delivery-code-booking-1')), findsNothing);
      expect(find.textContaining('15 tentatives'), findsOneWidget);
      expect(find.byKey(const Key('open-dispute-booking-1')), findsOneWidget);
    },
  );

  testWidgets(
    'sender can open a dispute but never sees the delivery-code field',
    (tester) async {
      final senderView = _bookingWithStatus(
        'PICKED_UP',
        delivery: const BookingDelivery(
          attemptsRemaining: 15,
          sendsRemaining: 9,
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            bookingsPageProvider(
              const BookingPageKey(received: false, page: 1),
            ).overrideWith(
              (ref) async =>
                  BookingPage(bookings: [senderView], page: 1, totalPages: 1),
            ),
            bookingsPageProvider(const BookingPageKey(received: true, page: 1))
                .overrideWith(
                  (ref) async =>
                      const BookingPage(bookings: [], page: 1, totalPages: 1),
                ),
          ],
          child: _localizedApp(const Scaffold(body: MyBookingsScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('delivery-code-booking-1')), findsNothing);
      expect(find.byKey(const Key('open-dispute-booking-1')), findsOneWidget);
    },
  );

  testWidgets(
    'city picker puts localized suggestions below an autofocus field',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/home',
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => Scaffold(
              body: TextButton(
                onPressed: () => context.push('/city-picker'),
                child: const Text('open-city-picker'),
              ),
            ),
          ),
          GoRoute(
            path: '/city-picker',
            builder: (context, state) => const CityPickerScreen(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            geoCityCatalogProvider.overrideWith(
              (ref) async => _testCityCatalog(),
            ),
          ],
          child: _localizedRouter(router),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('open-city-picker'));
      await tester.pumpAndSettle();

      final search = tester.widget<TextField>(
        find.byKey(const Key('city-search')),
      );
      expect(search.autofocus, isTrue);
      await tester.enterText(find.byKey(const Key('city-search')), 'Paris');
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();

      final fieldRect = tester.getRect(find.byKey(const Key('city-search')));
      final suggestion = find.byKey(const Key('city-option-2988507'));
      expect(tester.getRect(suggestion).top, greaterThan(fieldRect.bottom));
      expect(find.text('Paris, France'), findsOneWidget);
      expect(
        find.text('Données géographiques : GeoNames (geonames.org).'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'my trips filters by role and upcoming, past, and cancelled periods',
    (tester) async {
      _setTallViewport(tester);
      final summary = const MyTripsSummary(
        realizedEarningsCents: 12_345,
        totalTrips: 3,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            myJourneysProvider(TripListFilter.upcoming).overrideWith(
              (ref) async => MyJourneysPage(
                trips: [_trip],
                sentBookings: [_booking],
                receivedBookings: [_booking],
                summary: summary,
              ),
            ),
            myJourneysProvider(TripListFilter.past).overrideWith(
              (ref) async => MyJourneysPage(
                trips: const [],
                sentBookings: const [],
                receivedBookings: const [],
                summary: summary,
              ),
            ),
            myJourneysProvider(TripListFilter.cancelled).overrideWith(
              (ref) async => MyJourneysPage(
                trips: const [],
                sentBookings: const [],
                receivedBookings: const [],
                summary: summary,
              ),
            ),
            geoCityCatalogProvider.overrideWith(
              (ref) async => _testCityCatalog(),
            ),
            bookingsRepositoryProvider.overrideWithValue(
              _FakeBookingsRepository(),
            ),
          ],
          child: _localizedApp(const MyTripsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        (tester.widget<AppBar>(find.byType(AppBar).first).actions ?? []),
        isEmpty,
      );
      expect(find.text('Gains réalisés'), findsOneWidget);
      expect(find.text('Trajets au total'), findsOneWidget);
      expect(find.text('Paris, France'), findsOneWidget);
      expect(find.text('Lyon, France'), findsOneWidget);
      expect(find.text('Voyageur'), findsOneWidget);
      expect(find.text('Expéditeur'), findsOneWidget);
      expect(find.byKey(const Key('my-trip-card-trip-1')), findsOneWidget);
      expect(
        find.byKey(const Key('booking-journey-card-booking-1')),
        findsNothing,
      );
      expect(
        find.text('Des bagages sont réservés pour ce trajet.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Expéditeur'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('my-trip-card-trip-1')), findsNothing);
      expect(
        find.byKey(const Key('booking-journey-card-booking-1')),
        findsOneWidget,
      );

      await tester.tap(find.text('Passés'));
      await tester.pumpAndSettle();
      expect(find.text('Vous n’avez aucun trajet passé.'), findsOneWidget);
      expect(find.text('Rechercher votre prochain trajet'), findsOneWidget);
    },
  );

  testWidgets(
    'upcoming traveler trip shows date and bookers and opens from the card',
    (tester) async {
      final router = GoRouter(
        initialLocation: '/my-trips',
        routes: [
          GoRoute(
            path: '/my-trips',
            builder: (context, state) => const MyTripsScreen(),
          ),
          GoRoute(
            path: '/journeys/:tripId',
            name: 'journeyDetail',
            builder: (context, state) => Scaffold(
              body: Text('trip-detail-${state.pathParameters['tripId']}'),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      final receivedBookings = [
        _bookingWithSender('booker-1', 'Lina'),
        _bookingWithSender('booker-2', 'Yanis'),
      ];
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            myJourneysProvider(TripListFilter.upcoming).overrideWith(
              (ref) async => MyJourneysPage(
                trips: [_tripForJourneyCard(instantBooking: true)],
                sentBookings: const [],
                receivedBookings: receivedBookings,
                summary: const MyTripsSummary(
                  realizedEarningsCents: 0,
                  totalTrips: 1,
                ),
              ),
            ),
            geoCityCatalogProvider.overrideWith(
              (ref) async => _testCityCatalog(),
            ),
            bookingsRepositoryProvider.overrideWithValue(
              _FakeBookingsRepository(),
            ),
          ],
          child: _localizedRouter(router),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mar. 01 Janv. 2030'), findsOneWidget);
      expect(find.textContaining('Publié'), findsNothing);
      expect(find.text('Réservation instantanée'), findsNothing);
      expect(find.text('Voir plus'), findsNothing);
      expect(find.byKey(const Key('my-trip-booker-booker-1')), findsOneWidget);
      expect(find.byKey(const Key('my-trip-booker-booker-2')), findsOneWidget);

      await tester.tap(find.byKey(const Key('my-trip-card-trip-1')));
      await tester.pumpAndSettle();
      expect(find.text('trip-detail-trip-1'), findsOneWidget);
    },
  );

  testWidgets(
    'upcoming traveler trip without bookings says none are reserved',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            myJourneysProvider(TripListFilter.upcoming).overrideWith(
              (ref) async => MyJourneysPage(
                trips: [_trip],
                sentBookings: const [],
                receivedBookings: const [],
                summary: const MyTripsSummary(
                  realizedEarningsCents: 0,
                  totalTrips: 1,
                ),
              ),
            ),
            geoCityCatalogProvider.overrideWith(
              (ref) async => _testCityCatalog(),
            ),
            bookingsRepositoryProvider.overrideWithValue(
              _FakeBookingsRepository(),
            ),
          ],
          child: _localizedApp(const MyTripsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Aucun bagage réservé pour ce trajet.'), findsOneWidget);
    },
  );

  testWidgets('sender journey card opens from the whole card without status, '
      'fees, or a traveler profile link', (tester) async {
    final router = GoRouter(
      initialLocation: '/my-trips',
      routes: [
        GoRoute(
          path: '/my-trips',
          builder: (context, state) => const MyTripsScreen(),
        ),
        GoRoute(
          path: '/journeys/:tripId',
          name: 'journeyDetail',
          builder: (context, state) => Scaffold(
            body: Text(
              'booking-detail-${state.uri.queryParameters['bookingId']}',
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    final booking = Booking(
      id: _booking.id,
      tripId: _booking.tripId,
      grams: _booking.grams,
      declaredValueCents: _booking.declaredValueCents,
      status: _booking.status,
      expiresAt: _booking.expiresAt,
      createdAt: _booking.createdAt,
      items: _booking.items,
      recipient: _booking.recipient,
      trip: _booking.trip,
      totalAmountCents: 6_500,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
          myJourneysProvider(TripListFilter.upcoming).overrideWith(
            (ref) async => MyJourneysPage(
              trips: const [],
              sentBookings: [booking],
              receivedBookings: const [],
              summary: const MyTripsSummary(
                realizedEarningsCents: 0,
                totalTrips: 0,
              ),
            ),
          ),
          geoCityCatalogProvider.overrideWith(
            (ref) async => _testCityCatalog(),
          ),
          bookingsRepositoryProvider.overrideWithValue(
            _FakeBookingsRepository(),
          ),
        ],
        child: _localizedRouter(router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Expéditeur'));
    await tester.pumpAndSettle();

    expect(find.text('Samir'), findsNothing);
    expect(
      find.byKey(const Key('booking-journey-traveler-booking-1')),
      findsOneWidget,
    );
    expect(find.textContaining('valeur déclarée'), findsNothing);
    expect(find.text('En attente'), findsNothing);
    expect(find.text('Total, frais compris'), findsNothing);
    expect(find.text('Voir plus'), findsNothing);

    await tester.tap(find.byKey(const Key('booking-journey-card-booking-1')));
    await tester.pumpAndSettle();
    expect(find.text('booking-detail-booking-1'), findsOneWidget);
  });

  testWidgets(
    'sender booking detail identifies the traveler and places people below details',
    (tester) async {
      _setTallViewport(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            bookingDetailProvider('booking-1')
                .overrideWith((ref) async => _booking),
            geoCityCatalogProvider.overrideWith(
              (ref) async => _testCityCatalog(),
            ),
          ],
          child: _localizedApp(
            const TripManagementScreen(
              tripId: 'trip-1',
              bookingId: 'booking-1',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Voyageur'), findsNothing);
      expect(find.text('Expéditeur'), findsNothing);
      expect(
        find.byKey(const Key('public-traveler-summary-traveler-1')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('cancel-booking-booking-1')), findsOneWidget);
      expect(find.text('Annuler ma réservation'), findsNothing);
      expect(find.text('Annuler'), findsOneWidget);
      final recipientTop = tester
          .getTopLeft(find.text('recipient@example.com'))
          .dy;
      final travelerTop = tester.getTopLeft(find.text('Samir')).dy;
      expect(travelerTop, greaterThan(recipientTop));
    },
  );

  testWidgets(
    'upcoming traveler trip hides published status and explains empty bookings',
    (tester) async {
      _setTallViewport(tester);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            myTripDetailProvider('trip-1').overrideWith((ref) async => _trip),
            myBookingsProvider.overrideWith(
              (ref) async => const MyBookings(sent: [], received: []),
            ),
            geoCityCatalogProvider.overrideWith(
              (ref) async => _testCityCatalog(),
            ),
          ],
          child: _localizedApp(const TripManagementScreen(tripId: 'trip-1')),
        ),
      );
      await tester.pumpAndSettle();

      final strings = AppLocalizations.of(
        tester.element(find.byType(TripManagementScreen)),
      );
      expect(find.text(strings.noLuggageReserved), findsOneWidget);
      expect(find.textContaining(strings.tripStatusPublished), findsNothing);
      expect(find.byKey(const Key('edit-trip')), findsOneWidget);
      expect(find.byKey(const Key('cancel-trip')), findsOneWidget);
    },
  );

  testWidgets('past and cancelled traveler trips hide management controls', (
    tester,
  ) async {
    _setTallViewport(tester);

    Future<void> pumpTrip(Trip trip, List<Booking> received) async {
      await tester.pumpWidget(
        ProviderScope(
          key: ValueKey('${trip.status}-${trip.departureAt}'),
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            myTripDetailProvider('trip-1').overrideWith((ref) async => trip),
            myBookingsProvider.overrideWith(
              (ref) async => MyBookings(sent: const [], received: received),
            ),
            geoCityCatalogProvider.overrideWith(
              (ref) async => _testCityCatalog(),
            ),
          ],
          child: _localizedApp(const TripManagementScreen(tripId: 'trip-1')),
        ),
      );
      await tester.pumpAndSettle();
    }

    await pumpTrip(
      _tripWithStatusAndDate('PUBLISHED', DateTime.utc(2020, 1, 1)),
      [_bookingWithStatus('PICKED_UP')],
    );
    var strings = AppLocalizations.of(
      tester.element(find.byType(TripManagementScreen)),
    );
    expect(find.byKey(const Key('edit-trip')), findsNothing);
    expect(find.byKey(const Key('cancel-trip')), findsNothing);
    expect(find.text(strings.tripStatusPublished), findsNothing);
    expect(find.text(strings.tripCannotCancelPickedUp), findsNothing);
    expect(find.text(strings.tripLockedFieldsExplanation), findsNothing);
    expect(find.text(strings.travelerRole), findsNothing);

    await pumpTrip(
      _tripWithStatusAndDate('CANCELLED', DateTime.utc(2030, 1, 1)),
      const [],
    );
    strings = AppLocalizations.of(
      tester.element(find.byType(TripManagementScreen)),
    );
    expect(find.byKey(const Key('edit-trip')), findsNothing);
    expect(find.byKey(const Key('cancel-trip')), findsNothing);
    expect(find.text(strings.tripCannotCancelPickedUp), findsNothing);
    expect(find.text(strings.tripLockedFieldsExplanation), findsNothing);
  });

  testWidgets('my trips finishes loading from its repository dependencies', (
    tester,
  ) async {
    final tripsRepository = _FakeTripsRepository();
    final bookingsRepository = _FakeBookingsRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
          tripsRepositoryProvider.overrideWithValue(tripsRepository),
          bookingsRepositoryProvider.overrideWithValue(bookingsRepository),
          geoCityCatalogProvider.overrideWith(
            (ref) async => _testCityCatalog(),
          ),
        ],
        child: _localizedApp(const MyTripsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byKey(const Key('my-trips-list')), findsOneWidget);
    expect(find.text('Voyageur'), findsOneWidget);
    expect(find.text('Expéditeur'), findsOneWidget);
    expect(bookingsRepository.listAllRequests, [false, true]);
    expect(tripsRepository.requestedMineFilters, [TripListFilter.upcoming]);

    await tester.tap(find.text('Passés'));
    await tester.pumpAndSettle();

    expect(bookingsRepository.listAllRequests, [false, true]);
    expect(tripsRepository.requestedMineFilters, [
      TripListFilter.upcoming,
      TripListFilter.past,
    ]);
  });

  testWidgets('my trips logs failures and allows retry', (tester) async {
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
          myTripsProvider(TripListFilter.upcoming).overrideWith((ref) async {
            attempts++;
            throw const FormatException('invalid trips response');
          }),
          bookingsRepositoryProvider.overrideWithValue(
            _FakeBookingsRepository(),
          ),
        ],
        child: _localizedApp(const MyTripsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(attempts, 1);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(
      find.text(
        'Une erreur est survenue. Vérifiez votre connexion et réessayez.',
      ),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('date selection is full screen and never enables past dates', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/trip-date',
      routes: [
        GoRoute(
          path: '/trip-date',
          builder: (context, state) =>
              TripDatePickerScreen(initialDate: DateTime.utc(2020, 1, 1)),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(_localizedRouter(router));
    await tester.pumpAndSettle();

    final calendar = tester.widget<CalendarDatePicker>(
      find.byKey(const Key('trip-calendar')),
    );
    expect(calendar.firstDate, DateUtils.dateOnly(DateTime.now()));
    expect(calendar.initialDate, DateUtils.dateOnly(DateTime.now()));
    expect(find.byKey(const Key('confirm-trip-date')), findsOneWidget);
  });

  testWidgets('search shows an empty state and an error state', (tester) async {
    const query = TripSearchQuery(
      originCityId: 2_988_507,
      destinationCityId: 2_996_944,
      mode: TripSearchMode.fullBag,
      luggageTypes: ['HOLD'],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tripSearchProvider(query).overrideWith(
            (ref) async => const TripSearchPage(
              trips: [],
              page: 1,
              totalPages: 0,
              total: 0,
            ),
          ),
        ],
        child: _localizedApp(const SearchResultsScreen(query: query)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Aucun trajet trouvé'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        key: const ValueKey('search-error-scope'),
        overrides: [
          tripSearchProvider(query)
              .overrideWith((ref) async => throw StateError('network error')),
        ],
        child: _localizedApp(const SearchResultsScreen(query: query)),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Une erreur est survenue. Vérifiez votre connexion et réessayez.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('search result shows the rating star beneath the traveler name', (
    tester,
  ) async {
    const query = TripSearchQuery(
      originCityId: 2_988_507,
      destinationCityId: 2_996_944,
      mode: TripSearchMode.fullBag,
      luggageTypes: ['HOLD'],
    );
    final traveler = const PublicTraveler(
      id: 'traveler-rated',
      firstName: 'Lina',
      identityVerified: true,
      profilePhotoAvailable: false,
      rating: 4.5,
      reviewCount: 1,
    );
    final trip = Trip(
      id: _trip.id,
      originCity: _trip.originCity,
      destinationCity: _trip.destinationCity,
      originCityId: _trip.originCityId,
      destinationCityId: _trip.destinationCityId,
      departureAt: _trip.departureAt,
      traveler: traveler,
      totalGrams: _trip.totalGrams,
      remainingGrams: _trip.remainingGrams,
      luggageType: _trip.luggageType,
      pricePerKgCents: _trip.pricePerKgCents,
      luggageOptions: _trip.luggageOptions,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tripSearchProvider(query).overrideWith(
            (ref) async =>
                TripSearchPage(trips: [trip], page: 1, totalPages: 1, total: 1),
          ),
        ],
        child: _localizedApp(const SearchResultsScreen(query: query)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Lina'), findsOneWidget);
    expect(find.text('4,5'), findsOneWidget);
    expect(
      find.byKey(const Key('trip-traveler-rating-trip-1')),
      findsOneWidget,
    );
    expect(find.textContaining('/5'), findsNothing);
    expect(find.textContaining('avis'), findsNothing);
    expect(
      tester.getTopLeft(find.text('4,5')).dy,
      greaterThan(tester.getTopLeft(find.text('Lina')).dy),
    );
  });

  testWidgets('profile supports Arabic RTL and signs out', (tester) async {
    _setTallViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
        ],
        child: _localizedApp(const ProfileScreen(), locale: const Locale('ar')),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      Directionality.of(
        tester.element(find.byKey(const Key('profile-about-tab'))),
      ),
      TextDirection.rtl,
    );
    expect(find.text('عرض الملف العام'), findsNothing);

    await tester.tap(find.byKey(const Key('profile-account-tab')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.text('إغلاق حسابي'), findsOneWidget);
    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(
      find.text('حدث خطأ. تحقق من اتصالك وحاول مرة أخرى.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'about-you preview opens the public profile and its public review list',
    (tester) async {
      _setTallViewport(tester);
      final traveler = PublicTraveler(
        id: 'user-1',
        firstName: 'Sam',
        description: 'Voyageur fiable.',
        identityVerified: true,
        profilePhotoAvailable: false,
        rating: 4.5,
        reviewCount: 2,
        age: 27,
        emailVerified: true,
        phoneVerified: false,
        createdAt: DateTime.utc(2021, 4, 1),
        completedTripCount: 1,
      );
      final review = ReviewEntry(
        id: 'review-1',
        bookingId: 'booking-1',
        rating: 5,
        comment: 'Tout était parfait.',
        createdAt: DateTime.utc(2027, 1, 1),
        published: true,
        removed: false,
        personId: 'reviewer-id',
        personName: 'Amina',
        personPhotoAvailable: false,
        personIdentityVerified: true,
        originCity: 'Paris',
        destinationCity: 'Lyon',
      );
      final router = GoRouter(
        initialLocation: '/profile',
        routes: [
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/travelers/:travelerId',
            builder: (context, state) => PublicTravelerScreen(
              travelerId: state.pathParameters['travelerId']!,
            ),
          ),
          GoRoute(
            path: '/travelers/:travelerId/reviews',
            builder: (context, state) => PublicTravelerReviewsScreen(
              travelerId: state.pathParameters['travelerId']!,
            ),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authControllerProvider.overrideWith(
              () => _SignedInController(_profile),
            ),
            localeControllerProvider.overrideWith(_FrenchLocaleController.new),
            publicTravelerRepositoryProvider.overrideWithValue(
              _FakePublicTravelerRepository(traveler),
            ),
            reviewsRepositoryProvider.overrideWithValue(
              _FakeReviewsRepository([review]),
            ),
          ],
          child: MaterialApp.router(
            locale: const Locale('fr'),
            theme: AppTheme.forLocale(const Locale('fr')),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              ...AppLocalizations.localizationsDelegates,
              GlobalMaterialLocalizations.delegate,
            ],
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('profile-public-preview')));
      await tester.pumpAndSettle();
      expect(find.text('Sam'), findsOneWidget);
      expect(find.text('27 ans'), findsOneWidget);
      expect(find.text('Sam a un profil vérifié'), findsOneWidget);
      expect(find.text('Faites connaissance avec Sam'), findsOneWidget);
      expect(find.text('Membre depuis avril 2021'), findsOneWidget);

      await tester.tap(find.byKey(const Key('public-profile-reviews')));
      await tester.pumpAndSettle();
      expect(find.text('Note moyenne sur 5'), findsOneWidget);
      expect(find.text('4,5/5'), findsOneWidget);
      expect(find.text('2 avis'), findsOneWidget);
      expect(find.text('Amina'), findsOneWidget);
      expect(find.text('Excellent'), findsOneWidget);
      expect(find.text('Tout était parfait.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('review-person-review-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('public-profile-reviews')), findsOneWidget);
    },
  );

  testWidgets('pushed profiles hide the footer and restore it on back', (
    tester,
  ) async {
    _setTallViewport(tester);
    final traveler = PublicTraveler(
      id: _profile.id,
      firstName: 'Sam',
      identityVerified: true,
      profilePhotoAvailable: false,
      reviewCount: 0,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
          localeControllerProvider.overrideWith(_FrenchLocaleController.new),
          publicTravelerRepositoryProvider.overrideWithValue(
            _FakePublicTravelerRepository(traveler),
          ),
        ],
        child: const SafarBagApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AppBottomNavigationBar), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-public-preview')));
    await tester.pumpAndSettle();

    expect(find.byType(AppBottomNavigationBar), findsNothing);
    expect(find.text('Sam'), findsOneWidget);
    final backTooltip = MaterialLocalizations.of(
      tester.element(find.text('Sam')),
    ).backButtonTooltip;
    await tester.tap(find.byTooltip(backTooltip));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profile-public-preview')), findsOneWidget);
    expect(find.byType(AppBottomNavigationBar), findsOneWidget);
  });

  testWidgets('account closure requires explicit confirmation', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
        ],
        child: _localizedApp(const ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-account-tab')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -900));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('close-account')));
    await tester.tap(find.byKey(const Key('close-account')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('confirm-close-account')), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirm-close-account')), findsNothing);
  });

  testWidgets('profile editor requires a display name', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
        ],
        child: _localizedApp(const ProfileEditScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-profile')));
    await tester.pumpAndSettle();

    expect(find.text('Ce champ est obligatoire.'), findsOneWidget);
  });

  testWidgets('profile does not offer a theme preference', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
        ],
        child: _localizedApp(const ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-account-tab')));
    await tester.pumpAndSettle();
    expect(find.text('Thème'), findsNothing);
  });

  testWidgets('profile groups all three verification items in one card', (
    tester,
  ) async {
    _setTallViewport(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_profile),
          ),
        ],
        child: _localizedApp(const ProfileScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final verificationCard = find.byKey(const Key('profile-verification-card'));
    await tester.ensureVisible(verificationCard);
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: verificationCard,
        matching: find.text('test@example.com'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: verificationCard,
        matching: find.text('Non renseigné'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: verificationCard,
        matching: find.text('Pièce d’identité'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: verificationCard,
        matching: find.text('Adresse e-mail'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(of: verificationCard, matching: find.text('Téléphone')),
      findsNothing,
    );
    expect(find.textContaining('confirme uniquement'), findsNothing);
  });
}

Widget _localizedApp(Widget child, {Locale locale = const Locale('fr')}) =>
    MaterialApp(
      locale: locale,
      theme: AppTheme.forLocale(locale),
      darkTheme: AppTheme.forLocale(locale),
      themeMode: ThemeMode.dark,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        ...AppLocalizations.localizationsDelegates,
        GlobalMaterialLocalizations.delegate,
      ],
      home: child,
    );

Widget _localizedRouter(
  GoRouter router, {
  Locale locale = const Locale('fr'),
}) => MaterialApp.router(
  locale: locale,
  theme: AppTheme.forLocale(locale),
  darkTheme: AppTheme.forLocale(locale),
  themeMode: ThemeMode.dark,
  routerConfig: router,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: [
    ...AppLocalizations.localizationsDelegates,
    GlobalMaterialLocalizations.delegate,
  ],
);

GoRouter _publishWizardRouter() => GoRouter(
  initialLocation: '/publish-trip',
  routes: [
    GoRoute(
      path: '/publish-trip',
      builder: (context, state) => const PublishTripScreen(),
    ),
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
      path: '/home',
      builder: (context, state) => const Scaffold(body: Text('home-screen')),
    ),
    GoRoute(
      path: '/my-trips',
      builder: (context, state) =>
          const Scaffold(body: Text('my-trips-destination')),
    ),
  ],
);

Future<void> _advancePublishWizardToReview(WidgetTester tester) async {
  await _selectCity(tester, 'trip-origin', 'Paris', 2_988_507);
  await _continueWizard(tester);
  await _selectCity(tester, 'trip-destination', 'Lyon', 2_996_944);
  await _continueWizard(tester);

  await tester.tap(find.byKey(const Key('trip-date')));
  await tester.pumpAndSettle();
  expect(find.byKey(const Key('trip-calendar')), findsOneWidget);
  await tester.tap(find.byKey(const Key('confirm-trip-date')));
  await tester.pumpAndSettle();
  await _chooseTime(tester, 'trip-time');
  await _chooseTime(tester, 'trip-arrival-time', hour: 13);
  await _continueWizard(tester);

  await tester.enterText(
    find.byKey(const Key('trip-luggage-available-HOLD')),
    '12',
  );
  await tester.enterText(
    find.byKey(const Key('trip-luggage-price-HOLD')),
    '12.50',
  );
  await _continueWizard(tester);
  await tester.enterText(find.byKey(const Key('trip-flight-number')), 'AF1234');
  await _continueWizard(tester);
  await _continueWizard(tester);
}

Future<void> _chooseTime(WidgetTester tester, String key, {int? hour}) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
  if (hour != null) {
    final localizations = MaterialLocalizations.of(
      tester.element(find.byKey(Key(key))),
    );
    await tester.tap(find.byTooltip(localizations.inputTimeModeButtonLabel));
    await tester.pumpAndSettle();
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '$hour');
    await tester.enterText(fields.at(1), '00');
  }
  final localizations = MaterialLocalizations.of(
    tester.element(find.byKey(Key(key))),
  );
  await tester.tap(find.text(localizations.okButtonLabel));
  await tester.pumpAndSettle();
}

Future<void> _continueWizard(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(const Key('publish-wizard-next')));
  await tester.tap(find.byKey(const Key('publish-wizard-next')));
  await tester.pumpAndSettle();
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
  expect(find.byKey(Key('city-option-$cityId')), findsOneWidget);
  await tester.tap(find.byKey(Key('city-option-$cityId')));
  await tester.pumpAndSettle();
}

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

void _setTallViewport(WidgetTester tester) {
  final width = double.parse(
    const String.fromEnvironment('MOBILE_TEST_WIDTH', defaultValue: '360'),
  );
  tester.view.physicalSize = Size(width, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _completeSignIn(WidgetTester tester) async {
  final emailContinue = find.byKey(const Key('login-continue-email'));
  if (emailContinue.evaluate().isNotEmpty) {
    await tester.tap(emailContinue);
    await tester.pumpAndSettle();
  }
  await tester.enterText(
    find.byKey(const Key('login-email')),
    'test@example.com',
  );
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pumpAndSettle();
  await tester.enterText(
    find.byKey(const Key('login-password')),
    'test-password123',
  );
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pumpAndSettle();
}

const _profile = UserProfile(
  id: 'user-1',
  email: 'test@example.com',
  identityStatus: 'VERIFIED',
);

const _unverifiedProfile = UserProfile(
  id: 'user-2',
  email: 'unverified@example.com',
  identityStatus: 'UNVERIFIED',
);

final _trip = Trip(
  id: 'trip-1',
  originCity: 'Paris',
  destinationCity: 'Lyon',
  originCityId: 2_988_507,
  destinationCityId: 2_996_944,
  departureAt: DateTime.utc(2030, 1, 1),
  bookingFeeRateBasisPoints: 1_500,
  startingPriceCents: 1_150,
  startingPriceOptionId: 'option-1',
  searchPriceCents: 3_450,
  searchPriceOptionId: 'option-1',
  totalGrams: 10_000,
  remainingGrams: 8_000,
  luggageType: 'HOLD',
  pricePerKgCents: 1_000,
  luggageOptions: [
    TripLuggageOption(
      id: 'option-1',
      luggageType: 'HOLD',
      pricingMode: 'PER_KILO',
      totalGrams: 10_000,
      remainingGrams: 8_000,
      pricePerKgCents: 1_000,
    ),
  ],
);

final _booking = Booking(
  id: 'booking-1',
  tripId: 'trip-1',
  grams: 1_000,
  declaredValueCents: 5_000,
  status: 'REQUESTED',
  expiresAt: DateTime.utc(2030, 1, 2),
  createdAt: DateTime.utc(2029, 12, 1),
  items: const [
    BookingParcel(
      description: 'Livre',
      category: 'BOOKS',
      declaredValueCents: 5_000,
    ),
  ],
  recipient: const BookingRecipient(
    name: 'Récepteur',
    email: 'recipient@example.com',
  ),
  trip: BookingTrip(
    originCity: 'Paris',
    destinationCity: 'Lyon',
    originCityId: 2_988_507,
    destinationCityId: 2_996_944,
    departureAt: DateTime.utc(2030, 1, 1),
    luggageType: 'HOLD',
    pricePerKgCents: 1_000,
    traveler: const PublicTraveler(
      id: 'traveler-1',
      firstName: 'Samir',
      description: 'Voyageur fiable.',
      identityVerified: true,
      profilePhotoAvailable: false,
      reviewCount: 0,
    ),
  ),
);

Trip _tripForJourneyCard({required bool instantBooking}) => Trip(
  id: _trip.id,
  originCity: _trip.originCity,
  destinationCity: _trip.destinationCity,
  originCityId: _trip.originCityId,
  destinationCityId: _trip.destinationCityId,
  departureAt: _trip.departureAt,
  departureLocalAt: DateTime(2030, 1, 1, 10),
  arrivalLocalAt: DateTime(2030, 1, 1, 12),
  totalGrams: _trip.totalGrams,
  remainingGrams: _trip.remainingGrams,
  luggageType: _trip.luggageType,
  pricePerKgCents: _trip.pricePerKgCents,
  instantBooking: instantBooking,
  luggageOptions: _trip.luggageOptions,
);

Trip _tripWithStatusAndDate(String status, DateTime departureAt) => Trip(
  id: _trip.id,
  originCity: _trip.originCity,
  destinationCity: _trip.destinationCity,
  originCityId: _trip.originCityId,
  destinationCityId: _trip.destinationCityId,
  departureAt: departureAt,
  departureLocalAt: departureAt.toLocal(),
  totalGrams: _trip.totalGrams,
  remainingGrams: _trip.remainingGrams,
  luggageType: _trip.luggageType,
  pricePerKgCents: _trip.pricePerKgCents,
  status: status,
  luggageOptions: _trip.luggageOptions,
);

Booking _bookingWithSender(String senderId, String firstName) => Booking(
  id: 'booking-$senderId',
  tripId: _trip.id,
  grams: 1_000,
  declaredValueCents: 0,
  status: 'PAID',
  expiresAt: null,
  createdAt: DateTime.utc(2030),
  items: const [],
  recipient: _booking.recipient,
  trip: _booking.trip,
  sender: PublicTraveler(
    id: senderId,
    firstName: firstName,
    identityVerified: false,
    profilePhotoAvailable: false,
    reviewCount: 0,
  ),
);

Booking _bookingWithStatus(String status, {BookingDelivery? delivery}) =>
    Booking(
      id: _booking.id,
      tripId: _booking.tripId,
      grams: _booking.grams,
      declaredValueCents: _booking.declaredValueCents,
      status: status,
      expiresAt: _booking.expiresAt,
      createdAt: _booking.createdAt,
      items: _booking.items,
      recipient: _booking.recipient,
      trip: _booking.trip,
      delivery: delivery,
    );

class _FrenchLocaleController extends LocaleController {
  @override
  Locale build() => const Locale('fr');
}

class _SignedOutController extends AuthController {
  @override
  Future<UserProfile?> build() async => null;
}

class _SignedInController extends AuthController {
  _SignedInController(this.user);

  final UserProfile user;

  @override
  Future<UserProfile?> build() async => user;

  @override
  Future<void> signOut() async => state = const AsyncData(null);
}

class _SignInController extends AuthController {
  _SignInController(this.user);

  final UserProfile user;

  @override
  Future<UserProfile?> build() async => null;

  @override
  Future<void> signIn(String email, String password) async {
    state = AsyncData(user);
  }

  @override
  Future<void> signOut() async => state = const AsyncData(null);
}

class _FakeTokenStore extends TokenStore {
  _FakeTokenStore() : super(const FlutterSecureStorage());

  final StreamController<void> _expired = StreamController<void>.broadcast();

  @override
  Stream<void> get sessionExpired => _expired.stream;

  @override
  bool get hasSession => true;

  @override
  Future<AuthTokens?> read() async => const AuthTokens(
    accessToken: 'access-token',
    refreshToken: 'refresh-token',
  );

  void expire() => _expired.add(null);

  @override
  Future<void> dispose() async {
    await _expired.close();
    await super.dispose();
  }
}

class _FakeBookingsRepository implements BookingsRepository {
  final List<String> acceptedBookingIds = [];
  final List<BookingRequestDraft> requestedDrafts = [];
  final List<bool> listAllRequests = [];
  final List<String> pickupBookingIds = [];
  final List<String> refusedAtInspectionIds = [];
  final List<List<String>> markedResponseIds = [];
  final List<String> resentCodeBookingIds = [];
  final List<(String, String)> confirmedDeliveries = [];
  final List<(String, String)> openedDisputes = [];

  @override
  Future<Booking> getById(String id) async => _booking;

  @override
  Future<Booking> accept(String id) async {
    acceptedBookingIds.add(id);
    return _booking;
  }

  @override
  Future<Booking> cancel(String id) async => _booking;

  @override
  Future<Booking> refuseAtInspection(String id, String reason) async {
    refusedAtInspectionIds.add(id);
    return _bookingWithStatus('REFUSED_AT_INSPECTION');
  }

  @override
  Future<Booking> reject(String id) async => _booking;

  @override
  Future<Booking> confirmPickup(String id) async {
    pickupBookingIds.add(id);
    return _bookingWithStatus('PICKED_UP');
  }

  @override
  Future<Booking> confirmDelivery(String id, String code) async {
    confirmedDeliveries.add((id, code));
    return _bookingWithStatus('DELIVERED');
  }

  @override
  Future<Booking> resendDeliveryCode(String id) async {
    resentCodeBookingIds.add(id);
    return _bookingWithStatus('PICKED_UP');
  }

  @override
  Future<Booking> openDispute(String id, String reason) async {
    openedDisputes.add((id, reason));
    return _bookingWithStatus('DISPUTED');
  }

  @override
  Future<BookingPage> list({
    required bool received,
    required int page,
    int limit = 20,
  }) async => BookingPage(
    bookings: received ? [_booking] : const [],
    page: 1,
    totalPages: 1,
  );

  @override
  Future<List<Booking>> listAll({required bool received}) async {
    listAllRequests.add(received);
    return received ? [_booking] : const [];
  }

  @override
  Future<void> markSentResponsesSeen(List<String> bookingIds) async {
    markedResponseIds.add(bookingIds);
  }

  @override
  Future<BookingActivitySummary> activitySummary() async =>
      const BookingActivitySummary(
        pendingBookingRequests: 0,
        unseenBookingResponses: 0,
        unreadMessages: 0,
      );

  @override
  Future<Booking> request(BookingRequestDraft draft) async {
    requestedDrafts.add(draft);
    return _booking;
  }
}

class _FakeTripsRepository implements TripsRepository {
  final List<TripDraft> createdDrafts = [];
  final List<TripListFilter> requestedMineFilters = [];

  @override
  Future<TripCancellation> cancel(String id) async =>
      TripCancellation(trip: _trip, affectedPeople: 0);

  @override
  Future<void> create(TripDraft draft) async {
    createdDrafts.add(draft);
  }

  @override
  Future<Trip> getById(
    String id, {
    int? grams,
    List<String>? luggageTypes,
    List<TripLuggageSelection>? luggageSelections,
  }) async => _trip;

  @override
  Future<Trip> getMineById(String id) async => _trip;

  @override
  Future<Trip> update(String id, TripDraft draft) async => _trip;

  @override
  Future<int> quoteOption(String tripId, String optionId, int grams) async {
    final transport = (1_000 * grams + 500) ~/ 1_000;
    final fee = (transport * 1_500 + 5_000) ~/ 10_000;
    return transport + fee;
  }

  @override
  Future<int> quoteLuggageBundle(
    String tripId,
    List<TripLuggageSelection> selections,
  ) async {
    final transport = selections.fold<int>(0, (sum, selection) {
      final option = _trip.luggageOptions.firstWhere(
        (candidate) => candidate.luggageType == selection.luggageType,
      );
      return sum +
          (selection.mode == LuggageSelectionMode.full
              ? option.pricePerBagCents ?? 0
              : ((option.pricePerKgCents ?? 0) * selection.grams! + 500) ~/
                    1_000);
    });
    return transport + (transport * 1_500 + 5_000) ~/ 10_000;
  }

  @override
  Future<MyTripsPage> findMine(TripListFilter filter) async {
    requestedMineFilters.add(filter);
    return const MyTripsPage(
      trips: [],
      summary: MyTripsSummary(realizedEarningsCents: 0, totalTrips: 0),
    );
  }

  @override
  Future<TripSearchPage> search(TripSearchQuery query) async =>
      const TripSearchPage(trips: [], page: 1, totalPages: 0, total: 0);
}

class _FakeAuthRepository implements AuthRepository {
  String? requestedEmail;
  String? signedInEmail;
  String? signedInPassword;
  String? registeredEmail;
  String? registeredPhone;

  @override
  Future<UserProfile> currentProfile() async => _profile;

  @override
  Future<void> requestRegistrationCode(String email) async {
    requestedEmail = email;
  }

  @override
  Future<String> verifyRegistrationCode(String email, String code) async =>
      'registration-verification-token';

  @override
  Future<UserProfile> register({
    required String email,
    required String verificationToken,
    required String firstName,
    required String lastName,
    required String birthDate,
    required String salutation,
    required String password,
    required String phone,
  }) async {
    registeredEmail = email;
    registeredPhone = phone;
    return _profile;
  }

  @override
  Future<UserProfile> signIn(String email, String password) async {
    signedInEmail = email;
    signedInPassword = password;
    return _profile;
  }

  @override
  Future<void> requestPasswordReset(String email) async {}

  @override
  Future<void> resetPassword(
    String email,
    String code,
    String password,
  ) async {}
}

class _FakePublicTravelerRepository implements PublicTravelerRepository {
  _FakePublicTravelerRepository(this.traveler);

  final PublicTraveler traveler;

  @override
  Future<PublicTraveler> getById(String id) async => traveler;

  @override
  Future<Uint8List> getPhoto(String id) async => Uint8List(0);
}

class _FakeReviewsRepository implements ReviewsRepository {
  _FakeReviewsRepository(this.publicReviews);

  final List<ReviewEntry> publicReviews;

  @override
  Future<BookingReviewStatus> getBookingStatus(String bookingId) async =>
      const BookingReviewStatus(eligible: false, submitted: false);

  @override
  Future<void> submit(String bookingId, int rating, String? comment) async {}

  @override
  Future<List<ReviewEntry>> listReceived() async => const [];

  @override
  Future<List<ReviewEntry>> listPublicReceived(String travelerId) async =>
      publicReviews;

  @override
  Future<List<ReviewEntry>> listGiven() async => const [];

  @override
  Future<void> report(String reviewId, String reason) async {}
}
