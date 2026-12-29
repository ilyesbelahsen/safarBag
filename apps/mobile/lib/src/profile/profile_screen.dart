import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../auth/user_profile.dart';
import '../core/api_failure.dart';
import '../settings/locale_controller.dart';
import '../settings/theme_mode_controller.dart';
import '../trips/recent_searches.dart';
import 'profile_avatar.dart';
import 'profile_repository.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.profileTitle),
          bottom: TabBar(
            tabs: [
              Tab(
                key: const Key('profile-about-tab'),
                text: strings.profileAboutYou,
              ),
              Tab(
                key: const Key('profile-account-tab'),
                text: strings.profileAccount,
              ),
            ],
          ),
        ),
        body: auth.when(
          data: (user) => user == null
              ? Center(child: Text(strings.genericError))
              : TabBarView(
                  children: [
                    _AboutProfileTab(user: user),
                    _AccountProfileTab(user: user),
                  ],
                ),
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
      ),
    );
  }
}

class _AboutProfileTab extends ConsumerWidget {
  const _AboutProfileTab({required this.user});

  final UserProfile user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final identityVerified = user.identityStatus == 'VERIFIED';
    final name = user.name?.trim();
    final displayName = name == null || name.isEmpty ? user.email : name;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: Column(
            children: [
              ProfileAvatar(user: user, radius: 42),
              const SizedBox(height: 12),
              Text(
                displayName,
                key: const Key('profile-display-name'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Chip(
                avatar: Icon(
                  identityVerified
                      ? Icons.verified_user_outlined
                      : Icons.person_outline,
                  size: 18,
                ),
                label: Text(
                  identityVerified
                      ? strings.profileVerified
                      : strings.profileNotVerified,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
            child: Row(
              children: [
                Expanded(
                  child: _ProfileMetric(
                    label: strings.savingsToDate,
                    value: user.savingsAvailable
                        ? '—'
                        : strings.savingsUnavailable,
                  ),
                ),
                Expanded(
                  child: _ProfileMetric(
                    label: strings.tripsTotal,
                    value: user.totalTrips.toString(),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _SectionTitle(title: strings.personalInformation),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: Text(strings.editPersonalInformation),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/profile/edit'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: Text(strings.editProfilePhoto),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/profile/photo'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionTitle(title: strings.verification),
        Card(
          child: Column(
            children: [
              _VerificationRow(
                icon: Icons.email_outlined,
                label: strings.emailLabel,
                verified: user.emailVerified,
                strings: strings,
              ),
              const Divider(height: 1),
              _VerificationRow(
                icon: Icons.phone_outlined,
                label: strings.phoneLabel,
                verified: user.phoneVerified,
                strings: strings,
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _IdentityVerificationCard(user: user),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(strings.emailAuthenticationNotice),
          ),
        ),
        const SizedBox(height: 16),
        _SectionTitle(title: strings.shortDescription),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              user.description?.isNotEmpty == true
                  ? user.description!
                  : strings.noDescription,
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _IdentityVerificationCard extends ConsumerStatefulWidget {
  const _IdentityVerificationCard({required this.user});

  final UserProfile user;

  @override
  ConsumerState<_IdentityVerificationCard> createState() =>
      _IdentityVerificationCardState();
}

class _IdentityVerificationCardState
    extends ConsumerState<_IdentityVerificationCard> {
  bool _submitting = false;
  String? _error;

  Future<void> _requestVerification() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final profile = await ref
          .read(profileRepositoryProvider)
          .requestIdentityVerification();
      if (!mounted) return;
      ref.read(authControllerProvider.notifier).updateProfile(profile);
    } catch (_) {
      if (mounted) setState(() => _error = AppLocalizations.of(context).identityRequestFailed);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final status = widget.user.identityStatus;
    final verified = status == 'VERIFIED';
    final statusLabel = switch (status) {
      'VERIFIED' => strings.verificationVerified,
      'PENDING' => strings.identityPending,
      'REJECTED' => strings.identityRejected,
      _ => strings.verificationUnverified,
    };
    final canRequest = status == 'UNVERIFIED' || status == 'REJECTED';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.badge_outlined),
              title: Text(strings.identityStatus),
              trailing: Text(
                statusLabel,
                style: TextStyle(
                  color: verified
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              subtitle: status == 'REJECTED'
                  ? Text(widget.user.identityReviewReason ?? '')
                  : null,
            ),
            if (status == 'PENDING') Text(strings.identityPendingHelp),
            if (canRequest) ...[
              Text(strings.identityRequestHelp),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _submitting ? null : _requestVerification,
                child: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(strings.identityRequest),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AccountProfileTab extends ConsumerWidget {
  const _AccountProfileTab({required this.user});

  final UserProfile user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final themeState = ref.watch(themeModeControllerProvider);
    final themeMode = themeState.value ?? ThemeMode.system;
    final locale = ref.watch(localeControllerProvider);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Column(
            children: [
              _ComingSoonTile(
                icon: Icons.star_outline,
                title: strings.reviews,
                subtitle: strings.comingSoon,
              ),
              _InfoTile(
                icon: Icons.help_outline,
                title: strings.help,
                onTap: () => _showInfo(context, strings.help, strings.helpBody),
              ),
              ListTile(
                leading: const Icon(Icons.mark_email_unread_outlined),
                title: Text(strings.communicationPreferences),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/profile/communication'),
              ),
              ListTile(
                key: const Key('profile-password'),
                leading: const Icon(Icons.lock_outline),
                title: Text(strings.authResetPassword),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/profile/password'),
              ),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: Text(strings.theme),
                subtitle: Text(_themeLabel(strings, themeMode)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _chooseTheme(context, ref, themeMode),
              ),
              if (themeState.hasError)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Text(
                    strings.genericError,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.home_outlined),
                title: Text(strings.postalAddress),
                subtitle: user.postalAddress?.isNotEmpty == true
                    ? Text(user.postalAddress!)
                    : null,
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/profile/edit'),
              ),
              _ComingSoonTile(
                icon: Icons.account_balance_outlined,
                title: strings.payoutMethod,
                subtitle: strings.comingSoon,
              ),
              _ComingSoonTile(
                icon: Icons.payments_outlined,
                title: strings.transfersReceived,
                subtitle: strings.comingSoon,
              ),
              _ComingSoonTile(
                icon: Icons.credit_card_outlined,
                title: strings.paymentMethod,
                subtitle: strings.comingSoon,
              ),
              _ComingSoonTile(
                icon: Icons.receipt_long_outlined,
                title: strings.paymentsAndRefunds,
                subtitle: strings.comingSoon,
              ),
              _InfoTile(
                icon: Icons.description_outlined,
                title: strings.terms,
                onTap: () =>
                    _showInfo(context, strings.terms, strings.termsBody),
              ),
              _InfoTile(
                icon: Icons.privacy_tip_outlined,
                title: strings.dataProtection,
                onTap: () => _showInfo(
                  context,
                  strings.dataProtection,
                  strings.privacyPolicyBody,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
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
        const SizedBox(height: 20),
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
        const SizedBox(height: 12),
        TextButton.icon(
          key: const Key('close-account'),
          onPressed: () => _confirmAccountClosure(context, ref),
          icon: const Icon(Icons.delete_outline),
          label: Text(strings.closeMyAccount),
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
        ),
      ],
    );
  }

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(authControllerProvider.notifier).signOut();
    } catch (_) {
      if (context.mounted) {
        _showMessage(context, AppLocalizations.of(context).genericError);
      }
    }
  }

  Future<void> _confirmAccountClosure(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final strings = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.closeAccountTitle),
        content: Text(strings.closeAccountWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            key: const Key('confirm-close-account'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.closeMyAccount),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    var accountClosed = false;
    try {
      await ref.read(profileRepositoryProvider).closeAccount();
      accountClosed = true;
      ref.invalidate(profilePhotoProvider(user.id));
      try {
        await ref
            .read(recentSearchesProvider.notifier)
            .clearForAccountClosure();
      } catch (_) {
        await ref.read(authControllerProvider.notifier).signOut();
        if (context.mounted) {
          _showMessage(context, strings.accountClosedLocalDataError);
        }
        return;
      }
      await ref.read(authControllerProvider.notifier).signOut();
      if (context.mounted) {
        _showMessage(context, strings.accountClosed);
      }
    } on ApiFailure catch (error) {
      if (context.mounted) {
        _showMessage(
          context,
          error.statusCode == 409
              ? strings.closeAccountBlocked
              : strings.closeAccountFailed,
        );
      }
    } catch (_) {
      if (accountClosed) {
        await ref.read(authControllerProvider.notifier).signOut();
        if (context.mounted) {
          _showMessage(context, strings.accountClosedLocalDataError);
        }
      } else if (context.mounted) {
        _showMessage(context, strings.closeAccountFailed);
      }
    }
  }

  Future<void> _chooseTheme(
    BuildContext context,
    WidgetRef ref,
    ThemeMode current,
  ) async {
    final strings = AppLocalizations.of(context);
    final selected = await showDialog<ThemeMode>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(strings.theme),
        children: [
          RadioGroup<ThemeMode>(
            groupValue: current,
            onChanged: (value) {
              if (value != null) Navigator.pop(context, value);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ThemeChoice(mode: ThemeMode.light, label: strings.themeLight),
                _ThemeChoice(mode: ThemeMode.dark, label: strings.themeDark),
                _ThemeChoice(
                  mode: ThemeMode.system,
                  label: strings.themeSystem,
                ),
              ],
            ),
          ),
        ],
      ),
    );
    if (selected == null || !context.mounted) return;
    try {
      await ref
          .read(themeModeControllerProvider.notifier)
          .setThemeMode(selected);
    } catch (_) {
      if (context.mounted) _showMessage(context, strings.genericError);
    }
  }

  String _themeLabel(AppLocalizations strings, ThemeMode mode) =>
      switch (mode) {
        ThemeMode.light => strings.themeLight,
        ThemeMode.dark => strings.themeDark,
        ThemeMode.system => strings.themeSystem,
      };
}

class _ProfileMetric extends StatelessWidget {
  const _ProfileMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(value, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(label, textAlign: TextAlign.center),
    ],
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(title, style: Theme.of(context).textTheme.titleMedium),
  );
}

class _VerificationRow extends StatelessWidget {
  const _VerificationRow({
    required this.icon,
    required this.label,
    required this.verified,
    required this.strings,
  });

  final IconData icon;
  final String label;
  final bool verified;
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    trailing: Text(
      verified ? strings.verificationVerified : strings.verificationUnverified,
      style: TextStyle(
        color: verified
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

class _ComingSoonTile extends StatelessWidget {
  const _ComingSoonTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
  );
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({required this.mode, required this.label});

  final ThemeMode mode;
  final String label;

  @override
  Widget build(BuildContext context) =>
      RadioListTile<ThemeMode>(value: mode, title: Text(label));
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

Future<void> _showInfo(BuildContext context, String title, String body) =>
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(AppLocalizations.of(context).close),
          ),
        ],
      ),
    );

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
