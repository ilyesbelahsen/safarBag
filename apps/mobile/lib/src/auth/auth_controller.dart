import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import 'auth_repository.dart';
import 'user_profile.dart';

final authControllerProvider =
    AsyncNotifierProvider<AuthController, UserProfile?>(AuthController.new);

class AuthController extends AsyncNotifier<UserProfile?> {
  @override
  Future<UserProfile?> build() async {
    final tokenStore = ref.read(tokenStoreProvider);
    final expirationSubscription = tokenStore.sessionExpired.listen((_) {
      state = const AsyncData(null);
    });
    ref.onDispose(() => unawaited(expirationSubscription.cancel()));

    if (await tokenStore.read() == null) return null;
    try {
      return await ref.read(authRepositoryProvider).currentProfile();
    } catch (error) {
      if (!tokenStore.hasSession) return null;
      rethrow;
    }
  }

  Future<void> signIn(String email, String code) async {
    state = const AsyncLoading();
    try {
      final profile = await ref
          .read(authRepositoryProvider)
          .signIn(email, code);
      state = AsyncData(profile);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> retrySession() async {
    state = const AsyncLoading();
    try {
      final profile = await ref.read(authRepositoryProvider).currentProfile();
      state = AsyncData(profile);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  Future<void> signOut() async {
    await ref.read(tokenStoreProvider).clear();
    state = const AsyncData(null);
  }

  void updateProfile(UserProfile profile) {
    state = AsyncData(profile);
  }
}
