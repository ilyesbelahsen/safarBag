import 'package:material_ui/material_ui.dart';

import 'app_icons.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

class AppSearchSummaryBar extends StatelessWidget {
  const AppSearchSummaryBar({
    required this.summary,
    required this.onTap,
    super.key,
  });

  final String summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final backIcon = AppIcons.back(context);
    return Material(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(AppRadii.large),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.large),
        child: SizedBox(
          height: AppSpacing.searchSummaryHeight,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Icon(backIcon, color: AppColors.accent),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.secondary.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(AppIcons.filters, color: AppColors.accent),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
