import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../auth/user_profile.dart';
import '../common/app_badge.dart';
import '../common/app_icons.dart';
import '../common/app_state_view.dart';
import '../common/app_statistics_card.dart';
import '../core/api_failure.dart';
import '../settings/locale_controller.dart';
import '../trips/recent_searches.dart';
import 'profile_avatar.dart';
import 'profile_repository.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(strings.profileTitle),
          toolbarHeight: 36,
          backgroundColor: AppColors.header,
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
              ProfileAvatar(user: user, radius: AppSpacing.avatarProfileRadius),
              const SizedBox(height: 12),
              Text(
                displayName,
                key: const Key('profile-display-name'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              AppBadge(
                label: Text(
                  identityVerified
                      ? strings.profileVerified
                      : strings.profileNotVerified,
                ),
                tone: identityVerified
                    ? AppBadgeTone.success
                    : AppBadgeTone.neutral,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.titleToContent),
        AppStatisticsCard(
          items: [
            AppStatistic(
              icon: AppIcons.savings,
              label: strings.savingsToDate,
              value: user.savingsAvailable ? '—' : strings.savingsUnavailable,
            ),
            AppStatistic(
              icon: AppIcons.plane,
              label: strings.tripsTotal,
              value: user.totalTrips.toString(),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        _SectionTitle(title: strings.personalInformation),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(AppIcons.edit),
                title: Text(strings.editPersonalInformation),
                trailing: Icon(AppIcons.forward(context)),
                onTap: () => context.push('/profile/edit'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(AppIcons.camera),
                title: Text(strings.editProfilePhoto),
                trailing: Icon(AppIcons.forward(context)),
                onTap: () => context.push('/profile/photo'),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        _SectionTitle(title: strings.verification),
        Card(
          child: Column(
            children: [
              _VerificationRow(
                icon: AppIcons.mail,
                label: strings.emailLabel,
                verified: user.emailVerified,
                strings: strings,
              ),
              const Padding(
                padding: EdgeInsetsDirectional.only(start: 64),
                child: Divider(height: 1),
              ),
              _VerificationRow(
                icon: AppIcons.phone,
                label: strings.phoneLabel,
                verified: user.phoneVerified,
                strings: strings,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _IdentityVerificationCard(user: user),
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(strings.emailAuthenticationNotice),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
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
        const SizedBox(height: AppSpacing.xxl),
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
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(context).identityRequestFailed,
        );
      }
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
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Row(
                children: [
                  const Icon(AppIcons.badge),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: Text(strings.identityStatus)),
                  const SizedBox(width: AppSpacing.sm),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppSpacing.trailingBadgeMaxWidth,
                    ),
                    child: AppBadge(
                      label: Text(
                        statusLabel,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      tone: verified
                          ? AppBadgeTone.success
                          : AppBadgeTone.neutral,
                    ),
                  ),
                ],
              ),
            ),
            if (status == 'REJECTED' &&
                widget.user.identityReviewReason?.isNotEmpty == true) ...[
              const SizedBox(height: AppSpacing.xs),
              Text(widget.user.identityReviewReason!),
            ],
            if (status == 'PENDING') ...[
              const SizedBox(height: AppSpacing.sm),
              Text(strings.identityPendingHelp),
            ],
            if (canRequest) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(strings.identityRequestHelp),
              const SizedBox(height: AppSpacing.md),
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
              const SizedBox(height: AppSpacing.sm),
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
    final locale = ref.watch(localeControllerProvider);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(AppIcons.star),
                title: Text(strings.reviews),
                trailing: Icon(AppIcons.forward(context)),
                onTap: () => context.push('/profile/reviews'),
              ),
              _InfoTile(
                icon: AppIcons.help,
                title: strings.help,
                onTap: () => _showInfo(context, strings.help, strings.helpBody),
              ),
              ListTile(
                leading: const Icon(AppIcons.mail),
                title: Text(strings.communicationPreferences),
                trailing: Icon(AppIcons.forward(context)),
                onTap: () => context.push('/profile/communication'),
              ),
              ListTile(
                key: const Key('profile-password'),
                leading: const Icon(AppIcons.lock),
                title: Text(strings.authResetPassword),
                trailing: Icon(AppIcons.forward(context)),
                onTap: () => context.push('/profile/password'),
              ),
              ListTile(
                leading: const Icon(AppIcons.house),
                title: Text(strings.postalAddress),
                subtitle: user.postalAddress?.isNotEmpty == true
                    ? Text(user.postalAddress!)
                    : null,
                trailing: Icon(AppIcons.forward(context)),
                onTap: () => context.push('/profile/edit'),
              ),
              _ComingSoonTile(
                icon: AppIcons.bank,
                title: strings.payoutMethod,
                subtitle: strings.comingSoon,
              ),
              _ComingSoonTile(
                icon: AppIcons.wallet,
                title: strings.transfersReceived,
                subtitle: strings.comingSoon,
              ),
              _ComingSoonTile(
                icon: AppIcons.card,
                title: strings.paymentMethod,
                subtitle: strings.comingSoon,
              ),
              _ComingSoonTile(
                icon: AppIcons.receipt,
                title: strings.paymentsAndRefunds,
                subtitle: strings.comingSoon,
              ),
              _InfoTile(
                icon: AppIcons.document,
                title: strings.terms,
                onTap: () =>
                    _showInfo(context, strings.terms, strings.termsBody),
              ),
              _InfoTile(
                icon: AppIcons.shield,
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
          isExpanded: true,
          decoration: InputDecoration(
            labelText: strings.language,
            prefixIcon: const Icon(AppIcons.languages),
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
          icon: const Icon(AppIcons.logout),
          label: Text(strings.signOut),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          key: const Key('close-account'),
          onPressed: () => _confirmAccountClosure(context, ref),
          icon: const Icon(AppIcons.delete),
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
        await ref
            .read(authControllerProvider.notifier)
            .signOutAfterAccountClosure();
        if (context.mounted) {
          _showMessage(context, strings.accountClosedLocalDataError);
        }
        return;
      }
      await ref
          .read(authControllerProvider.notifier)
          .signOutAfterAccountClosure();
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
        await ref
            .read(authControllerProvider.notifier)
            .signOutAfterAccountClosure();
        if (context.mounted) {
          _showMessage(context, strings.accountClosedLocalDataError);
        }
      } else if (context.mounted) {
        _showMessage(context, strings.closeAccountFailed);
      }
    }
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.sm,
    ),
    child: Row(
      children: [
        Icon(icon),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Text(label)),
        const SizedBox(width: AppSpacing.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 132),
          child: AppBadge(
            label: Text(
              verified
                  ? strings.verificationVerified
                  : strings.verificationUnverified,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            tone: verified ? AppBadgeTone.success : AppBadgeTone.neutral,
          ),
        ),
      ],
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
    trailing: Icon(AppIcons.forward(context)),
    onTap: onTap,
  );
}

class _LoadFailure extends StatelessWidget {
  const _LoadFailure({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => AppStateView(
    icon: AppIcons.error,
    message: AppLocalizations.of(context).genericError,
    action: TextButton(
      onPressed: onRetry,
      child: Text(AppLocalizations.of(context).retry),
    ),
  );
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
