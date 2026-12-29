import 'package:material_ui/material_ui.dart';

import 'app_icons.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

class AppAvatar extends StatelessWidget {
  const AppAvatar({
    required this.radius,
    this.image,
    this.initial,
    this.fallbackIcon = AppIcons.profile,
    this.verified = false,
    super.key,
  });

  final double radius;
  final ImageProvider<Object>? image;
  final String? initial;
  final IconData fallbackIcon;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final fallback = initial == null || initial!.isEmpty
        ? Icon(fallbackIcon, color: AppColors.icon)
        : Text(
            initial!.substring(0, 1).toUpperCase(),
            style: Theme.of(context).textTheme.titleLarge,
          );

    return SizedBox.square(
      dimension: radius * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                border: Border.fromBorderSide(
                  BorderSide(color: AppColors.accent, width: 2),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxs),
                child: CircleAvatar(
                  radius: radius - AppSpacing.xxs,
                  backgroundColor: AppColors.elevated,
                  backgroundImage: image,
                  child: image == null ? fallback : null,
                ),
              ),
            ),
          ),
          if (verified)
            PositionedDirectional(
              end: 0,
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.all(AppSpacing.xxs),
                decoration: const BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                  border: Border.fromBorderSide(
                    BorderSide(color: AppColors.background, width: 2),
                  ),
                ),
                child: Icon(
                  AppIcons.verified,
                  size: radius < AppSpacing.avatarCompactThreshold
                      ? AppSpacing.verifiedIconSmall
                      : AppSpacing.verifiedIconLarge,
                  color: AppColors.background,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
