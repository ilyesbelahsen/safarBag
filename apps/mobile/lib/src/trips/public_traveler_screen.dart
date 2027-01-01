import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../common/app_state_view.dart';
import '../theme/spacing.dart';
import 'public_traveler_avatar.dart';
import 'public_traveler_repository.dart';

class PublicTravelerScreen extends ConsumerWidget {
  const PublicTravelerScreen({required this.travelerId, super.key});

  final String travelerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final traveler = ref.watch(publicTravelerProvider(travelerId));
    return Scaffold(
      appBar: AppBar(),
      body: traveler.when(
        loading: () => Center(
          child: Semantics(
            label: strings.loading,
            child: const CircularProgressIndicator(),
          ),
        ),
        error: (_, _) => AppStateView(
          icon: AppIcons.error,
          message: strings.genericError,
          action: TextButton(
            onPressed: () => ref.invalidate(publicTravelerProvider(travelerId)),
            child: Text(strings.retry),
          ),
        ),
        data: (profile) {
          final name = profile.firstName?.isNotEmpty == true
              ? profile.firstName!
              : strings.travelerNameUnavailable;
          final rating = profile.rating;
          final locale = Localizations.localeOf(context).toLanguageTag();
          final memberSince = profile.createdAt == null
              ? null
              : strings.publicProfileMemberSince(
                  DateFormat.yMMMM(locale).format(profile.createdAt!.toLocal()),
                );
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    children: [
                      PublicTravelerAvatar(
                        travelerId: profile.id,
                        firstName: profile.firstName,
                        radius: AppSpacing.avatarStandardRadius,
                        photoAvailable: profile.profilePhotoAvailable,
                        identityVerified: profile.identityVerified,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            if (profile.age != null) ...[
                              const SizedBox(height: 4),
                              Text(strings.publicProfileAge(profile.age!)),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const Key('public-profile-reviews'),
                      onTap: () =>
                          context.push('/travelers/${profile.id}/reviews'),
                      child: ListTile(
                        leading: rating == null || profile.reviewCount == 0
                            ? null
                            : Icon(
                                AppIcons.star,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                        title: Text(
                          rating == null || profile.reviewCount == 0
                              ? strings.newTraveler
                              : strings.travelerRating(
                                  NumberFormat('0.0', locale).format(rating),
                                  profile.reviewCount.toString(),
                                ),
                        ),
                        subtitle: Text(
                          strings.reviewCount(profile.reviewCount.toString()),
                        ),
                        trailing: Icon(AppIcons.forward(context)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            profile.identityVerified
                                ? strings.publicProfileVerifiedTitle(name)
                                : strings.publicProfileUnverifiedTitle(name),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          _VerificationRow(
                            label: strings.publicProfileIdentity,
                            verified: profile.identityVerified,
                          ),
                          _VerificationRow(
                            label: strings.emailLabel,
                            verified: profile.emailVerified ?? false,
                          ),
                          _VerificationRow(
                            label: strings.phoneLabel,
                            verified: profile.phoneVerified ?? false,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    strings.publicProfileMeet(name),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        profile.description?.trim().isNotEmpty == true
                            ? profile.description!
                            : strings.publicProfileNoDescription,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    strings.publicProfileCompletedTrips(
                      profile.completedTripCount ?? 0,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (memberSince != null) ...[
                    const SizedBox(height: 16),
                    Center(
                      child: Text(
                        memberSince,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _VerificationRow extends StatelessWidget {
  const _VerificationRow({required this.label, required this.verified});

  final String label;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final color = verified
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: 12),
          Icon(
            verified ? AppIcons.verified : AppIcons.close,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            verified
                ? strings.verificationVerified
                : strings.verificationUnverified,
            style: TextStyle(color: color),
          ),
        ],
      ),
    );
  }
}
