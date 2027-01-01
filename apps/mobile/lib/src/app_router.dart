import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'auth/auth_controller.dart';
import 'auth/login_prompt.dart';
import 'auth/password_reset_screen.dart';
import 'bookings/booking_request_screen.dart';
import 'bookings/bookings_repository.dart';
import 'common/app_bottom_navigation_bar.dart';
import 'common/app_icons.dart';
import 'messages/booking_conversation_screen.dart';
import 'messages/messages_screen.dart';
import 'profile/profile_screen.dart';
import 'profile/profile_edit_screen.dart';
import 'profile/profile_photo_screen.dart';
import 'profile/communication_preferences_screen.dart';
import 'profile/reviews_screen.dart';
import 'trips/city_picker_screen.dart';
import 'trips/home_screen.dart';
import 'trips/luggage_search_screen.dart';
import 'trips/my_trips_screen.dart';
import 'trips/publish_trip_screen.dart';
import 'trips/public_traveler_screen.dart';
import 'trips/search_results_screen.dart';
import 'trips/trip_detail_screen.dart';
import 'trips/trip_management_screen.dart';
import 'trips/edit_trip_screen.dart';
import 'trips/trip_date_picker_screen.dart';
import 'trips/trip_search_query.dart';

final routerRefreshProvider = Provider<RouterRefresh>((ref) {
  final refresh = RouterRefresh();
  ref.listen(authControllerProvider, (_, _) => refresh.notify());
  ref.onDispose(refresh.dispose);
  return refresh;
});

final appRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(routerRefreshProvider);
  final router = GoRouter(
    initialLocation: '/home',
    refreshListenable: refresh,
    redirect: (context, state) {
      final path = state.uri.path;
      const privateRoutes = {'/my-trips', '/messages', '/profile'};
      if (privateRoutes.contains(path) ||
          path.startsWith('/messages/') ||
          path.startsWith('/profile/') ||
          path.startsWith('/journeys/')) {
        final auth = ref.read(authControllerProvider);
        if (auth.isLoading || auth.value == null) return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/city-picker',
        name: 'cityPicker',
        builder: (context, state) => const CityPickerScreen(),
      ),
      GoRoute(
        path: '/trip-date',
        name: 'tripDate',
        builder: (context, state) => TripDatePickerScreen(
          initialDate: DateTime.tryParse(
            state.uri.queryParameters['initial'] ?? '',
          ),
          allowPreviousDay:
              state.uri.queryParameters['allowPreviousDay'] == 'true',
        ),
      ),
      GoRoute(
        path: '/trips/:tripId/book',
        name: 'bookingRequest',
        builder: (context, state) => BookingRequestScreen(
          tripId: state.pathParameters['tripId']!,
          initialGrams: _positiveInt(state.uri.queryParameters['grams']),
          initialLuggageSelections: state.uri.queryParameters['luggage'] == null
              ? null
              : decodeLuggageSelections(state.uri.queryParameters['luggage']!),
        ),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/home',
            name: 'home',
            builder: (context, state) => HomeScreen(
              initialQuery: state.uri.queryParameters['originCityId'] == null
                  ? null
                  : TripSearchQuery.fromRoute(state.uri.queryParameters),
            ),
          ),
          GoRoute(
            path: '/luggage-search',
            name: 'luggageSearch',
            builder: (context, state) => LuggageSearchScreen(
              initialSelections:
                  state.extra as List<TripLuggageSelection>? ?? const [],
            ),
          ),
          GoRoute(
            path: '/search-results',
            name: 'searchResults',
            builder: (context, state) => SearchResultsScreen(
              query: TripSearchQuery.fromRoute(state.uri.queryParameters),
            ),
          ),
          GoRoute(
            path: '/trips/:tripId',
            name: 'tripDetail',
            builder: (context, state) => TripDetailScreen(
              tripId: state.pathParameters['tripId']!,
              initialGrams: _positiveInt(state.uri.queryParameters['grams']),
              initialLuggageTypes: state.uri.queryParameters['luggageTypes']
                  ?.split(','),
              initialLuggageSelections:
                  state.uri.queryParameters['luggage'] == null
                  ? null
                  : decodeLuggageSelections(
                      state.uri.queryParameters['luggage']!,
                    ),
            ),
          ),
          GoRoute(
            path: '/journeys/:tripId',
            name: 'journeyDetail',
            builder: (context, state) => TripManagementScreen(
              tripId: state.pathParameters['tripId']!,
              bookingId: state.uri.queryParameters['bookingId'],
            ),
          ),
          GoRoute(
            path: '/journeys/:tripId/edit',
            name: 'editTrip',
            builder: (context, state) =>
                EditTripScreen(tripId: state.pathParameters['tripId']!),
          ),
          GoRoute(
            path: '/publish-trip',
            name: 'publishTrip',
            builder: (context, state) => const PublishTripScreen(),
          ),
          GoRoute(
            path: '/my-trips',
            name: 'myTrips',
            builder: (context, state) => const MyTripsScreen(),
          ),
          GoRoute(
            path: '/messages',
            name: 'messages',
            builder: (context, state) => const MessagesScreen(),
          ),
          GoRoute(
            path: '/messages/:conversationId',
            name: 'conversation',
            builder: (context, state) => BookingConversationScreen(
              conversationId: state.pathParameters['conversationId']!,
            ),
          ),
          GoRoute(
            path: '/travelers/:travelerId',
            name: 'publicTraveler',
            builder: (context, state) => PublicTravelerScreen(
              travelerId: state.pathParameters['travelerId']!,
            ),
          ),
          GoRoute(
            path: '/travelers/:travelerId/reviews',
            name: 'publicTravelerReviews',
            builder: (context, state) => PublicTravelerReviewsScreen(
              travelerId: state.pathParameters['travelerId']!,
            ),
          ),
          GoRoute(
            path: '/profile',
            name: 'profile',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: '/profile/edit',
            name: 'profileEdit',
            builder: (context, state) => const ProfileEditScreen(),
          ),
          GoRoute(
            path: '/profile/photo',
            name: 'profilePhoto',
            builder: (context, state) => const ProfilePhotoScreen(),
          ),
          GoRoute(
            path: '/profile/communication',
            name: 'profileCommunication',
            builder: (context, state) => const CommunicationPreferencesScreen(),
          ),
          GoRoute(
            path: '/profile/password',
            name: 'profilePassword',
            builder: (context, state) => const PasswordResetScreen(),
          ),
          GoRoute(
            path: '/profile/reviews',
            name: 'reviews',
            builder: (context, state) => const ReviewsScreen(),
          ),
          GoRoute(
            path: '/profile/reviews/new/:bookingId',
            name: 'writeReview',
            builder: (context, state) => ReviewComposerScreen(
              bookingId: state.pathParameters['bookingId']!,
            ),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

int? _positiveInt(String? value) {
  final parsed = int.tryParse(value ?? '');
  return parsed != null && parsed > 0 ? parsed : null;
}

class RouterRefresh extends ChangeNotifier {
  void notify() => notifyListeners();
}

class AppShell extends ConsumerStatefulWidget {
  const AppShell({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  late final Timer _activityRefreshTimer;

  @override
  void initState() {
    super.initState();
    _activityRefreshTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => ref.invalidate(activitySummaryProvider),
    );
  }

  @override
  void dispose() {
    _activityRefreshTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final authenticated = ref.watch(authControllerProvider).value != null;
    final activity = authenticated
        ? ref.watch(activitySummaryProvider).value
        : null;
    final showBottomNavigation = _primaryNavigationPaths.contains(
      widget.location,
    );
    final selectedIndex = switch (widget.location) {
      '/publish-trip' => 1,
      '/my-trips' => 2,
      '/messages' => 3,
      final path when path.startsWith('/profile') => 4,
      final path when path.startsWith('/messages/') => 3,
      _ => 0,
    };
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: showBottomNavigation
          ? AppBottomNavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) async {
                const destinations = [
                  '/home',
                  '/publish-trip',
                  '/my-trips',
                  '/messages',
                  '/profile',
                ];
                final destination = destinations[index];
                if (destination == '/my-trips' ||
                    destination == '/messages' ||
                    destination == '/profile') {
                  if (!await requireSignIn(context, ref) || !context.mounted) {
                    return;
                  }
                }
                context.go(destination);
              },
              destinations: [
                AppNavDestination(
                  icon: AppIcons.search,
                  label: strings.navSearch,
                ),
                AppNavDestination(
                  icon: AppIcons.publish,
                  label: strings.navPublish,
                ),
                AppNavDestination(
                  icon: AppIcons.plane,
                  label: strings.myTrips,
                  badgeCount: activity?.tripBadgeCount ?? 0,
                ),
                AppNavDestination(
                  icon: AppIcons.messages,
                  label: strings.navMessages,
                  badgeCount: activity?.unreadMessages ?? 0,
                ),
                AppNavDestination(
                  icon: AppIcons.profile,
                  label: strings.profileTitle,
                ),
              ],
            )
          : null,
    );
  }
}

const _primaryNavigationPaths = {
  '/home',
  '/publish-trip',
  '/my-trips',
  '/messages',
  '/profile',
};
