import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../common/app_icons.dart';
import '../theme/spacing.dart';
import 'public_traveler_avatar.dart';
import 'trip.dart';

class PublicTravelerSummary extends StatelessWidget {
  const PublicTravelerSummary({required this.traveler, super.key});

  final PublicTraveler traveler;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return InkWell(
      key: Key('public-traveler-summary-${traveler.id}'),
      onTap: () => context.push('/travelers/${traveler.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            PublicTravelerAvatar(
              travelerId: traveler.id,
              firstName: traveler.firstName,
              radius: AppSpacing.avatarStandardRadius,
              photoAvailable: traveler.profilePhotoAvailable,
              identityVerified: traveler.identityVerified,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    traveler.firstName ?? strings.travelerNameUnavailable,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    traveler.identityVerified
                        ? strings.profileVerified
                        : strings.profileNotVerified,
                  ),
                  if (traveler.description?.isNotEmpty == true)
                    Text(
                      traveler.description!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            Icon(AppIcons.forward(context)),
          ],
        ),
      ),
    );
  }
}
