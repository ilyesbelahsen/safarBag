import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../core/api_failure.dart';
import 'profile_repository.dart';

class CommunicationPreferencesScreen extends ConsumerStatefulWidget {
  const CommunicationPreferencesScreen({super.key});

  @override
  ConsumerState<CommunicationPreferencesScreen> createState() =>
      _CommunicationPreferencesScreenState();
}

class _CommunicationPreferencesScreenState
    extends ConsumerState<CommunicationPreferencesScreen> {
  bool _saving = false;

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
