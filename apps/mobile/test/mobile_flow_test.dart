import 'dart:async';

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
import 'package:safarbag_mobile/src/bookings/booking_request_screen.dart';
import 'package:safarbag_mobile/src/bookings/bookings_repository.dart';
import 'package:safarbag_mobile/src/bookings/my_bookings_screen.dart';
import 'package:safarbag_mobile/src/profile/profile_screen.dart';
import 'package:safarbag_mobile/src/trips/publish_trip_screen.dart';
import 'package:safarbag_mobile/src/trips/search_results_screen.dart';
import 'package:safarbag_mobile/src/trips/trip_detail_screen.dart';
import 'package:safarbag_mobile/src/trips/trip_search_query.dart';
import 'package:safarbag_mobile/src/trips/trip.dart';
import 'package:safarbag_mobile/src/trips/trips_repository.dart';

void main() {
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
        ],
        child: const SafarBagApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('departure-city')), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsNothing);

    await tester.tap(find.text('Mes trajets'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('login-email')), findsOneWidget);
    await tester.tap(find.byKey(const Key('close-login')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('departure-city')), findsOneWidget);
    expect(find.byKey(const Key('login-email')), findsNothing);

    await tester.tap(find.byKey(const Key('guest-language-menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('العربية'));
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
    expect(find.text('test@example.com'), findsOneWidget);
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
          ],
          child: const SafarBagApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Profil'));
      await tester.pumpAndSettle();
      expect(find.text('test@example.com'), findsOneWidget);

      tokenStore.expire();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('departure-city')), findsOneWidget);
      expect(find.text('test@example.com'), findsNothing);
    },
  );

  testWidgets('login requests an email code', (tester) async {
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

    await tester.enterText(
      find.byKey(const Key('login-email')),
      'test@example.com',
    );
    await tester.tap(find.byKey(const Key('login-submit')));
    await tester.pumpAndSettle();

    expect(repository.requestedEmail, 'test@example.com');
    expect(find.byKey(const Key('login-code')), findsOneWidget);
  });

  testWidgets('unverified users cannot publish trips', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(
            () => _SignedInController(_unverifiedProfile),
          ),
        ],
        child: _localizedApp(const PublishTripScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final publishButton = tester.widget<ElevatedButton>(
      find.byKey(const Key('publish-trip-submit')),
    );
    expect(publishButton.onPressed, isNull);
    expect(find.textContaining('Une vérification séparée'), findsOneWidget);
    expect(find.byKey(const Key('trip-origin')), findsOneWidget);
  });

  testWidgets(
    'guest trip form survives login and requires a second publish confirmation',
    (tester) async {
      _setTallViewport(tester);
      final authRepository = _FakeAuthRepository();
      final tripsRepository = _FakeTripsRepository();
      final router = GoRouter(
        initialLocation: '/publish-trip',
        routes: [
          GoRoute(
            path: '/publish-trip',
            builder: (context, state) => const PublishTripScreen(),
          ),
          GoRoute(
            path: '/my-trips',
            builder: (context, state) =>
                const Scaffold(body: Text('my-trips-destination')),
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
            tripsRepositoryProvider.overrideWithValue(tripsRepository),
          ],
          child: _localizedRouter(router),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('trip-origin')), 'Paris');
      await tester.enterText(find.byKey(const Key('trip-destination')), 'Lyon');
      await tester.enterText(find.byKey(const Key('trip-capacity')), '12000');
      await tester.enterText(find.byKey(const Key('trip-price')), '12.50');
      await tester.ensureVisible(find.byKey(const Key('publish-trip-submit')));
      await tester.tap(find.byKey(const Key('publish-trip-submit')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login-email')), findsOneWidget);
      await _completeSignIn(tester);
      expect(tripsRepository.createdDrafts, isEmpty);
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('trip-origin')))
            .controller!
            .text,
        'Paris',
      );
      expect(
        tester
            .widget<TextFormField>(find.byKey(const Key('trip-destination')))
            .controller!
            .text,
        'Lyon',
      );

      await tester.ensureVisible(find.byKey(const Key('publish-trip-submit')));
      await tester.tap(find.byKey(const Key('publish-trip-submit')));
      await tester.pumpAndSettle();
      expect(tripsRepository.createdDrafts, hasLength(1));
      expect(find.text('my-trips-destination'), findsOneWidget);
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

    final requestButton = tester.widget<ElevatedButton>(
      find.byKey(const Key('booking-submit')),
    );
    expect(requestButton.onPressed, isNull);
    expect(find.textContaining('Une vérification séparée'), findsOneWidget);
    expect(find.byKey(const Key('recipient-name')), findsOneWidget);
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
          GoRoute(
            path: '/trips/:tripId',
            builder: (context, state) =>
                TripDetailScreen(tripId: state.pathParameters['tripId']!),
          ),
          GoRoute(
            path: '/trips/:tripId/book',
            name: 'bookingRequest',
            builder: (context, state) =>
                BookingRequestScreen(tripId: state.pathParameters['tripId']!),
          ),
          GoRoute(
            path: '/bookings',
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
            tripDetailProvider('trip-1').overrideWith((ref) async => _trip),
            bookingsRepositoryProvider.overrideWithValue(bookingsRepository),
          ],
          child: _localizedRouter(router),
        ),
      );
      await tester.pumpAndSettle();

      final requestButton = tester.widget<ElevatedButton>(
        find.byKey(const Key('request-booking')),
      );
      expect(requestButton.onPressed, isNotNull);
      await tester.tap(find.byKey(const Key('request-booking')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('booking-grams')), findsOneWidget);

      await tester.enterText(find.byKey(const Key('booking-grams')), '1000');
      await tester.enterText(
        find.byKey(const Key('parcel-description-0')),
        'Books',
      );
      await tester.enterText(find.byKey(const Key('parcel-value-0')), '25');
      await tester.enterText(find.byKey(const Key('recipient-name')), 'Alex');
      await tester.enterText(
        find.byKey(const Key('recipient-email')),
        'alex@example.com',
      );
      await tester.ensureVisible(find.byKey(const Key('booking-submit')));
      await tester.tap(find.byKey(const Key('booking-submit')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('login-email')), findsOneWidget);
      await _completeSignIn(tester);
      expect(bookingsRepository.requestedDrafts, isEmpty);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const Key('parcel-description-0')),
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

      await tester.ensureVisible(find.byKey(const Key('booking-submit')));
      await tester.tap(find.byKey(const Key('booking-submit')));
      await tester.pumpAndSettle();
      expect(bookingsRepository.requestedDrafts, hasLength(1));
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
        child: _localizedApp(const MyBookingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reçues'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('accept-booking-booking-1')));
    await tester.pumpAndSettle();

    expect(repository.acceptedBookingIds, ['booking-1']);
  });

  testWidgets('search shows an empty state and an error state', (tester) async {
    const query = TripSearchQuery(departure: 'Paris', arrival: 'Lyon');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tripSearchProvider(query).overrideWith(
            (ref) async =>
                const TripSearchPage(trips: [], page: 1, totalPages: 0),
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

  testWidgets('profile supports Arabic RTL and signs out', (tester) async {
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
      Directionality.of(tester.element(find.byType(ListTile))),
      TextDirection.rtl,
    );
    expect(find.text('تم التحقق من الهوية'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sign-out')));
    await tester.pumpAndSettle();
    expect(
      find.text('حدث خطأ. تحقق من اتصالك وحاول مرة أخرى.'),
      findsOneWidget,
    );
  });
}

Widget _localizedApp(Widget child, {Locale locale = const Locale('fr')}) =>
    MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: child,
    );

Widget _localizedRouter(GoRouter router) => MaterialApp.router(
  routerConfig: router,
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
);

void _setTallViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _completeSignIn(WidgetTester tester) async {
  await tester.enterText(
    find.byKey(const Key('login-email')),
    'test@example.com',
  );
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('login-code')), '123456');
  await tester.tap(find.byKey(const Key('login-submit')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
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
  departureAt: DateTime.utc(2030, 1, 1),
  totalGrams: 10_000,
  remainingGrams: 8_000,
  luggageType: 'HOLD',
  pricePerKgCents: 1_000,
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
    departureAt: DateTime.utc(2030, 1, 1),
    luggageType: 'HOLD',
    pricePerKgCents: 1_000,
  ),
);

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
  Future<void> signIn(String email, String code) async {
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

  @override
  Future<Booking> accept(String id) async {
    acceptedBookingIds.add(id);
    return _booking;
  }

  @override
  Future<Booking> cancel(String id) async => _booking;

  @override
  Future<Booking> reject(String id) async => _booking;

  @override
  Future<BookingPage> list({required bool received, required int page}) async =>
      BookingPage(
        bookings: received ? [_booking] : const [],
        page: 1,
        totalPages: 1,
      );

  @override
  Future<Booking> request(BookingRequestDraft draft) async {
    requestedDrafts.add(draft);
    return _booking;
  }
}

class _FakeTripsRepository implements TripsRepository {
  final List<TripDraft> createdDrafts = [];

  @override
  Future<Trip> cancel(String id) async => _trip;

  @override
  Future<Trip> create(TripDraft draft) async {
    createdDrafts.add(draft);
    return _trip;
  }

  @override
  Future<Trip> getById(String id) async => _trip;

  @override
  Future<List<Trip>> findMine() async => const [];

  @override
  Future<TripSearchPage> search(TripSearchQuery query) async =>
      const TripSearchPage(trips: [], page: 1, totalPages: 0);
}

class _FakeAuthRepository implements AuthRepository {
  String? requestedEmail;

  @override
  Future<UserProfile> currentProfile() async => _profile;

  @override
  Future<void> requestCode(String email) async {
    requestedEmail = email;
  }

  @override
  Future<UserProfile> signIn(String email, String code) async => _profile;
}
