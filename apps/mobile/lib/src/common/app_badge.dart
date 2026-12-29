import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

enum AppBadgeTone { neutral, newItem, emphasized, warning, success, error }

class AppBadge extends StatelessWidget {
  const AppBadge({
    required this.label,
    this.tone = AppBadgeTone.neutral,
    super.key,
  });

  final Widget label;
  final AppBadgeTone tone;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (tone) {
      AppBadgeTone.neutral => (AppColors.selection, AppColors.textPrimary),
      AppBadgeTone.newItem => (AppColors.badgeBackground, AppColors.badgeText),
      AppBadgeTone.emphasized => (AppColors.action, AppColors.onAction),
      AppBadgeTone.warning => (AppColors.warning, AppColors.background),
      AppBadgeTone.success => (AppColors.success, AppColors.background),
      AppBadgeTone.error => (AppColors.error, AppColors.background),
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadii.badge),
      ),
      alignment: Alignment.center,
      child: DefaultTextStyle.merge(
        style: AppTypography.badge.copyWith(color: foreground),
        child: label,
      ),
    );
  }
}
