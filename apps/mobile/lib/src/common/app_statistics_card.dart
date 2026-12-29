import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

class AppStatistic {
  const AppStatistic({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;
}

class AppStatisticsCard extends StatelessWidget {
  const AppStatisticsCard({required this.items, super.key})
    : assert(items.length == 2);

  final List<AppStatistic> items;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 72),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: AppColors.background,
      border: Border.all(color: AppColors.statisticsBorder),
      borderRadius: BorderRadius.circular(AppRadii.large),
    ),
    child: Row(
      children: [
        for (var index = 0; index < items.length; index++) ...[
          if (index > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: _StatisticItem(item: items[index])),
        ],
      ],
    ),
  );
}

class _StatisticItem extends StatelessWidget {
  const _StatisticItem({required this.item});

  final AppStatistic item;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      CircleAvatar(
        radius: AppSpacing.statisticIconDiameter / 2,
        backgroundColor: AppColors.elevated,
        child: Icon(item.icon, size: 24, color: AppColors.icon),
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                item.value,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Text(
              item.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.statisticLabel,
            ),
          ],
        ),
      ),
    ],
  );
}
