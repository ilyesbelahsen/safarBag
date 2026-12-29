import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

class AppStateView extends StatelessWidget {
  const AppStateView({
    this.icon,
    this.title,
    this.message,
    this.details,
    this.action,
    super.key,
  });

  final IconData? icon;
  final String? title;
  final String? message;
  final Widget? details;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: AppSpacing.max, color: AppColors.accent),
            const SizedBox(height: AppSpacing.lg),
          ],
          if (title != null) ...[
            Text(
              title!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            if (message != null) const SizedBox(height: AppSpacing.sm),
          ],
          if (message != null)
            Text(
              message!,
              textAlign: TextAlign.center,
              style: AppTypography.secondary,
            ),
          if (details != null) ...[
            const SizedBox(height: AppSpacing.sm),
            details!,
          ],
          if (action != null) ...[
            const SizedBox(height: AppSpacing.lg),
            action!,
          ],
        ],
      ),
    ),
  );
}
