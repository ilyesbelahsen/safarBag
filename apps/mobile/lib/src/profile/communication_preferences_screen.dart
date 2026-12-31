import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../core/api_failure.dart';
import 'profile_repository.dart';
import '../notifications/push_notifications_repository.dart';
import '../notifications/push_notifications_service.dart';

class CommunicationPreferencesScreen extends ConsumerStatefulWidget {
  const CommunicationPreferencesScreen({super.key});

  @override
  ConsumerState<CommunicationPreferencesScreen> createState() =>
      _CommunicationPreferencesScreenState();
}

class _CommunicationPreferencesScreenState
    extends ConsumerState<CommunicationPreferencesScreen> {
  bool _saving = false;
  bool _notificationsEnabled = false;
  bool _permissionLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotificationPermission();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(strings.communicationPreferences)),
      body: user == null
          ? Center(child: Text(strings.genericError))
          : ListView(
              children: [
                SwitchListTile(
                  key: const Key('email-product-updates'),
                  title: Text(strings.productUpdates),
                  value: user.emailProductUpdates,
                  onChanged: _saving
                      ? null
                      : (value) => _update(
                          emailProductUpdates: value,
                          emailPromotions: user.emailPromotions,
                        ),
                ),
                SwitchListTile(
                  key: const Key('email-promotions'),
                  title: Text(strings.promotionalEmails),
                  value: user.emailPromotions,
                  onChanged: _saving
                      ? null
                      : (value) => _update(
                          emailProductUpdates: user.emailProductUpdates,
                          emailPromotions: value,
                        ),
                ),
                const Divider(),
                SwitchListTile(
                  key: const Key('push-notifications-enabled'),
                  title: Text(strings.pushNotificationsTitle),
                  subtitle: Text(
                    PushNotificationsService.instance.isConfigured
                        ? strings.pushNotificationsDescription
                        : strings.pushSetupUnavailable,
                  ),
                  value: _notificationsEnabled,
                  onChanged:
                      _saving ||
                          _permissionLoading ||
                          !PushNotificationsService.instance.isConfigured
                      ? null
                      : _setNotificationsEnabled,
                ),
                SwitchListTile(
                  key: const Key('push-messages'),
                  title: Text(strings.pushMessages),
                  value: user.pushMessages,
                  onChanged: _saving
                      ? null
                      : (value) => _updatePushPreferences(
                          pushMessages: value,
                          pushBookingUpdates: user.pushBookingUpdates,
                        ),
                ),
                SwitchListTile(
                  key: const Key('push-booking-updates'),
                  title: Text(strings.pushBookingUpdates),
                  value: user.pushBookingUpdates,
                  onChanged: _saving
                      ? null
                      : (value) => _updatePushPreferences(
                          pushMessages: user.pushMessages,
                          pushBookingUpdates: value,
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(strings.pushPrivatePreviewNote),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(strings.transactionalEmailNote),
                ),
                if (_saving)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(child: CircularProgressIndicator()),
                  ),
              ],
            ),
    );
  }

  Future<void> _loadNotificationPermission() async {
    try {
      final enabled = await PushNotificationsService.instance.hasPermission();
      if (mounted) setState(() => _notificationsEnabled = enabled);
    } on PlatformException {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).pushNotificationUpdateFailed,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _permissionLoading = false);
    }
  }

  Future<void> _setNotificationsEnabled(bool enabled) async {
    setState(() => _saving = true);
    try {
      if (enabled) {
        final granted = await PushNotificationsService.instance.enable(
          ref.read(pushNotificationsRepositoryProvider),
          locale: Localizations.localeOf(context).languageCode,
        );
        if (!granted && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context).pushPermissionDenied,
              ),
            ),
          );
        }
        if (mounted) setState(() => _notificationsEnabled = granted);
      } else {
        await PushNotificationsService.instance.disable(
          ref.read(pushNotificationsRepositoryProvider),
        );
        if (mounted) setState(() => _notificationsEnabled = false);
      }
    } on ApiFailure {
      _showPushUpdateFailure();
    } on FirebaseException {
      _showPushUpdateFailure();
    } on PlatformException {
      _showPushUpdateFailure();
    } on StateError {
      _showPushUpdateFailure();
    } on TimeoutException {
      _showPushUpdateFailure();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _updatePushPreferences({
    required bool pushMessages,
    required bool pushBookingUpdates,
  }) async {
    setState(() => _saving = true);
    try {
      final preferences = await ref
          .read(pushNotificationsRepositoryProvider)
          .updatePreferences(
            pushMessages: pushMessages,
            pushBookingUpdates: pushBookingUpdates,
          );
      final user = ref.read(authControllerProvider).value;
      if (user != null) {
        ref
            .read(authControllerProvider.notifier)
            .updateProfile(
              user.copyWith(
                pushMessages: preferences['pushMessages'] as bool,
                pushBookingUpdates: preferences['pushBookingUpdates'] as bool,
              ),
            );
      }
    } on ApiFailure {
      _showPushUpdateFailure();
    } on FormatException {
      _showPushUpdateFailure();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showPushUpdateFailure() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          AppLocalizations.of(context).pushNotificationUpdateFailed,
        ),
      ),
    );
  }

  Future<void> _update({
    required bool emailProductUpdates,
    required bool emailPromotions,
  }) async {
    setState(() => _saving = true);
    try {
      final profile = await ref
          .read(profileRepositoryProvider)
          .updateCommunicationPreferences(
            emailProductUpdates: emailProductUpdates,
            emailPromotions: emailPromotions,
          );
      ref.read(authControllerProvider.notifier).updateProfile(profile);
    } on ApiFailure {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).profileUpdateFailed),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
