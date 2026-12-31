import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import 'app_router.dart';
import 'auth/auth_controller.dart';
import 'notifications/push_notifications_service.dart';
import 'settings/locale_controller.dart';
import 'theme/app_theme.dart';

class SafarBagApp extends ConsumerStatefulWidget {
  const SafarBagApp({super.key});

  @override
  ConsumerState<SafarBagApp> createState() => _SafarBagAppState();
}

class _SafarBagAppState extends ConsumerState<SafarBagApp> {
  late final StreamSubscription<PushNotificationDestination> _tapSubscription;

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
      if (next.value != null) {
        final destination = PushNotificationsService.instance
            .takeDeferredDestination();
        if (destination != null) _goToDestination(destination);
      }
    });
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
