import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import '../notifications/push_notifications_repository.dart';
import '../notifications/push_notifications_service.dart';
import '../settings/locale_controller.dart';
import 'auth_repository.dart';
import 'user_profile.dart';

final authControllerProvider =
    AsyncNotifierProvider<AuthController, UserProfile?>(AuthController.new);

class AuthController extends AsyncNotifier<UserProfile?> {
  bool _signingOut = false;

  @override
  Future<UserProfile?> build() async {
    final tokenStore = ref.read(tokenStoreProvider);
    final expirationSubscription = tokenStore.sessionExpired.listen((_) {
      state = const AsyncData(null);
    });
    ref.onDispose(() => unawaited(expirationSubscription.cancel()));
    final tokenRefreshSubscription = PushNotificationsService.instance
        .tokenRefreshes
        .listen((token) => unawaited(_syncPushDevice(token: token)));
    ref.onDispose(() => unawaited(tokenRefreshSubscription.cancel()));

    if (await tokenStore.read() == null) return null;
    try {
      final profile = await ref.read(authRepositoryProvider).currentProfile();
      unawaited(_syncPushDevice());
      return profile;
    } catch (error) {
      if (!tokenStore.hasSession) return null;
      rethrow;
    }
  }

  Future<void> signIn(String email, String password) async {
    state = const AsyncLoading();
    try {
      final profile = await ref
          .read(authRepositoryProvider)
          .signIn(email, password);
      unawaited(_syncPushDevice());
      state = AsyncData(profile);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> register({
    required String email,
    required String verificationToken,
    required String firstName,
    required String lastName,
    required String birthDate,
    required String salutation,
    required String password,
    required String phone,
  }) async {
    state = const AsyncLoading();
    try {
      final profile = await ref
          .read(authRepositoryProvider)
          .register(
            email: email,
            verificationToken: verificationToken,
            firstName: firstName,
            lastName: lastName,
            birthDate: birthDate,
            salutation: salutation,
            password: password,
            phone: phone,
          );
      unawaited(_syncPushDevice());
      state = AsyncData(profile);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> retrySession() async {
    state = const AsyncLoading();
    try {
      final profile = await ref.read(authRepositoryProvider).currentProfile();
      unawaited(_syncPushDevice());
      state = AsyncData(profile);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> signOut() => _signOut(accountClosed: false);

  Future<void> signOutAfterAccountClosure() =>
      _signOut(accountClosed: true);

  Future<void> _signOut({required bool accountClosed}) async {
    _signingOut = true;
    try {
      final pushService = PushNotificationsService.instance;
      if (accountClosed) {
        await pushService.forgetDeviceToken();
      } else {
        await pushService.disable(
          ref.read(pushNotificationsRepositoryProvider),
        );
      }
      await ref.read(tokenStoreProvider).clear();
      state = const AsyncData(null);
    } finally {
      _signingOut = false;
    }
  }

  Future<void> _syncPushDevice({String? token}) async {
    if (_signingOut) return;
    try {
      await PushNotificationsService.instance.sync(
        ref.read(pushNotificationsRepositoryProvider),
        locale: ref.read(localeControllerProvider).languageCode,
        token: token,
      );
    } catch (error) {
      debugPrint('Unable to sync the SafarBag push device: $error');
    }
  }

  void updateProfile(UserProfile profile) {
    state = AsyncData(profile);
  }
}
