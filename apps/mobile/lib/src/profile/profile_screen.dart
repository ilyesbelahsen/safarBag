import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../auth/user_profile.dart';
import '../settings/locale_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);

    return Scaffold(
      appBar: AppBar(title: Text(strings.profileTitle)),
      body: auth.when(
        data: (user) => user == null
            ? Center(child: Text(strings.genericError))
            : _ProfileContent(user: user),
        error: (_, _) => _LoadFailure(
          onRetry: ref.read(authControllerProvider.notifier).retrySession,
        ),
        loading: () => Center(
          child: Semantics(
            label: strings.loading,
            child: const CircularProgressIndicator(),
          ),
        ),
      ),
    );
  }
}

class _ProfileContent extends ConsumerWidget {
  const _ProfileContent({required this.user});

  final UserProfile user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final locale = ref.watch(localeControllerProvider);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        CircleAvatar(
          radius: 36,
          backgroundColor: const Color(0xFFFFE2D8),
          child: Text(
            user.email.isEmpty ? '?' : user.email[0].toUpperCase(),
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          user.email,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 24),
        Card(
          child: ListTile(
            leading: const Icon(Icons.verified_user_outlined),
            title: Text(strings.identityStatus),
            subtitle: Text(_identityLabel(strings, user.identityStatus)),
          ),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(strings.emailAuthenticationNotice),
          ),
        ),
        const SizedBox(height: 24),
        DropdownButtonFormField<String>(
          key: const Key('language-selector'),
          initialValue: locale.languageCode,
          decoration: InputDecoration(
            labelText: strings.language,
            prefixIcon: const Icon(Icons.language),
          ),
          items: [
            DropdownMenuItem(value: 'fr', child: Text(strings.french)),
            DropdownMenuItem(value: 'ar', child: Text(strings.arabic)),
          ],
          onChanged: (languageCode) {
            if (languageCode != null) {
              ref
                  .read(localeControllerProvider.notifier)
                  .setLanguage(languageCode);
            }
          },
        ),
        const SizedBox(height: 24),
        OutlinedButton.icon(
          key: const Key('sign-out'),
          onPressed: () => _signOut(context, ref),
          icon: const Icon(Icons.logout),
          label: Text(strings.signOut),
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.secondary,
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }

  String _identityLabel(AppLocalizations strings, String status) =>
      switch (status) {
        'VERIFIED' => strings.verified,
        'PENDING' => strings.pending,
        'REJECTED' => strings.rejected,
        _ => strings.unverified,
      };

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).genericError)),
        );
      }
    }
  }
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(strings.genericError),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: Text(strings.retry)),
          ],
        ),
      ),
    );
  }
}
