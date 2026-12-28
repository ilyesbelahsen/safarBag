import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'auth/auth_controller.dart';
import 'auth/login_screen.dart';
import 'bookings/booking_request_screen.dart';
import 'bookings/my_bookings_screen.dart';
import 'profile/profile_screen.dart';
import 'trips/home_screen.dart';
import 'trips/my_trips_screen.dart';
import 'trips/publish_trip_screen.dart';
import 'trips/search_results_screen.dart';
import 'trips/trip_detail_screen.dart';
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
      final auth = ref.read(authControllerProvider);
      final path = state.uri.path;
      final onLoginRoute = path == '/login';
      final onLoadingRoute = path == '/loading';
      if (auth.isLoading) return path == '/loading' ? null : '/loading';
      if (auth.hasError) return onLoginRoute ? null : '/login';

      final user = auth.value;
      if (user == null) return onLoginRoute ? null : '/login';
      if (onLoginRoute || onLoadingRoute) return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/loading',
        builder: (context, state) => const LoadingScreen(),
      ),
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/home',
            name: 'home',
            builder: (context, state) => const HomeScreen(),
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
            path: '/bookings',
            name: 'bookings',
            builder: (context, state) => const MyBookingsScreen(),
          ),
          GoRoute(
            path: '/profile',
            name: 'profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class RouterRefresh extends ChangeNotifier {
  void notify() => notifyListeners();
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}

class AppShell extends StatelessWidget {
  const AppShell({required this.location, required this.child, super.key});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final selectedIndex = switch (location) {
      '/publish-trip' => 1,
      '/my-trips' => 2,
      '/bookings' => 3,
      '/profile' => 4,
      _ => 0,
    };
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: (index) {
          const destinations = [
            '/home',
            '/publish-trip',
            '/my-trips',
            '/bookings',
            '/profile',
          ];
          context.go(destinations[index]);
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.search),
            label: strings.searchTrips,
          ),
          NavigationDestination(
            icon: const Icon(Icons.add_circle_outline),
            label: strings.publishTrip,
          ),
          NavigationDestination(
            icon: const Icon(Icons.flight_outlined),
            label: strings.myTrips,
          ),
          NavigationDestination(
            icon: const Icon(Icons.inventory_2_outlined),
            label: strings.myBookings,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            label: strings.profileTitle,
          ),
        ],
      ),
    );
  }
}
