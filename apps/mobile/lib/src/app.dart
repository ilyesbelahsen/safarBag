import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'app_router.dart';
import 'auth/auth_controller.dart';
import 'common/app_icons.dart';
import 'notifications/push_notifications_service.dart';
import 'settings/locale_controller.dart';
import 'theme/app_theme.dart';
import 'theme/colors.dart';

class SafarBagApp extends ConsumerStatefulWidget {
  const SafarBagApp({super.key});

  @override
  ConsumerState<SafarBagApp> createState() => _SafarBagAppState();
}

class _SafarBagAppState extends ConsumerState<SafarBagApp> {
  late final StreamSubscription<PushNotificationDestination> _tapSubscription;
  bool _startupComplete = false;

  @override
  void initState() {
    super.initState();
    final notifications = PushNotificationsService.instance;
    _tapSubscription = notifications.notificationTaps.listen(_openDestination);
    unawaited(
      notifications.takeInitialDestination().then((destination) {
        if (destination != null) _openDestination(destination);
      }),
    );
  }

  @override
  void dispose() {
    unawaited(_tapSubscription.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authControllerProvider, (_, next) {
      if (!_startupComplete && !next.isLoading) {
        setState(() => _startupComplete = true);
      }
      if (next.value != null) {
        final destination = PushNotificationsService.instance
            .takeDeferredDestination();
        if (destination != null) _goToDestination(destination);
      }
    });
    final auth = ref.watch(authControllerProvider);
    if (!auth.isLoading) _startupComplete = true;
    final locale = ref.watch(localeControllerProvider);
    final theme = AppTheme.forLocale(locale);
    return MaterialApp.router(
      title: 'SafarBag',
      theme: theme,
      darkTheme: theme,
      themeMode: ThemeMode.dark,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) => _startupComplete
          ? child ?? const SizedBox.shrink()
          : const _StartupSplashScreen(),
    );
  }

  void _openDestination(PushNotificationDestination destination) {
    final auth = ref.read(authControllerProvider);
    if (auth.value == null) {
      PushNotificationsService.instance.deferDestination(destination);
      ref.read(appRouterProvider).go('/home');
      return;
    }
    _goToDestination(destination);
  }

  void _goToDestination(PushNotificationDestination destination) {
    ref.read(appRouterProvider).go(destination.route);
  }
}

class _StartupSplashScreen extends StatelessWidget {
  const _StartupSplashScreen();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: AppColors.background,
    child: SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 104,
              height: 104,
              decoration: const BoxDecoration(
                color: AppColors.action,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                AppIcons.luggage,
                color: AppColors.onAction,
                size: 52,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'SafarBag',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
            const SizedBox(height: 48),
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
