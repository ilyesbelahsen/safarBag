import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../common/app_badge.dart';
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
      appBar: AppBar(title: Text(strings.publicTravelerProfile)),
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
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          PublicTravelerAvatar(
                            travelerId: profile.id,
                            firstName: profile.firstName,
                            radius: AppSpacing.avatarProfileRadius,
                            photoAvailable: profile.profilePhotoAvailable,
                            identityVerified: profile.identityVerified,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            name,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 8),
                          AppBadge(
                            label: Text(
                              profile.identityVerified
                                  ? strings.profileVerified
                                  : strings.profileNotVerified,
                            ),
                            tone: profile.identityVerified
                                ? AppBadgeTone.success
                                : AppBadgeTone.neutral,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            rating == null || profile.reviewCount == 0
                                ? strings.newTraveler
                                : strings.travelerRating(
                                    rating.toStringAsFixed(1),
                                    profile.reviewCount.toString(),
                                  ),
                          ),
                          if (profile.description?.isNotEmpty == true) ...[
                            const Divider(height: 32),
                            Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                profile.description!,
                                textAlign: TextAlign.start,
                              ),
                            ),
                          ],
                          if (profile.reviewCount > 0 && rating != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              strings.reviewCount(
                                profile.reviewCount.toString(),
                              ),
                              style: Theme.of(context).textTheme.bodySmall,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
