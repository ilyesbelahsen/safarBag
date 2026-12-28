import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:safarbag_mobile/l10n/generated/app_localizations.dart';
import 'package:safarbag_mobile/src/app.dart';
import 'package:safarbag_mobile/src/auth/auth_controller.dart';
import 'package:safarbag_mobile/src/auth/auth_repository.dart';
import 'package:safarbag_mobile/src/auth/login_screen.dart';
import 'package:safarbag_mobile/src/auth/user_profile.dart';
import 'package:safarbag_mobile/src/bookings/booking.dart';
import 'package:safarbag_mobile/src/bookings/booking_request_screen.dart';
import 'package:safarbag_mobile/src/bookings/bookings_repository.dart';
import 'package:safarbag_mobile/src/bookings/my_bookings_screen.dart';
import 'package:safarbag_mobile/src/profile/profile_screen.dart';
import 'package:safarbag_mobile/src/trips/publish_trip_screen.dart';
import 'package:safarbag_mobile/src/trips/search_results_screen.dart';
import 'package:safarbag_mobile/src/trips/trip_search_query.dart';
import 'package:safarbag_mobile/src/trips/trip.dart';
import 'package:safarbag_mobile/src/trips/trips_repository.dart';

void main() {
  testWidgets('restores a signed-out session to the login screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_SignedOutController.new),
        ],
        child: const SafarBagApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('login-email')), findsOneWidget);
    expect(find.byKey(const Key('login-submit')), findsOneWidget);
  });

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

class _FakeBookingsRepository implements BookingsRepository {
  final List<String> acceptedBookingIds = [];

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
  Future<Booking> request(BookingRequestDraft draft) async => _booking;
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
