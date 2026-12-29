import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

class AppRouteSummary extends StatelessWidget {
  const AppRouteSummary({
    required this.departureTime,
    required this.origin,
    required this.arrivalTime,
    required this.destination,
    this.trailing,
    super.key,
  });

  final String departureTime;
  final String origin;
  final String? arrivalTime;
  final String destination;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: AppSpacing.routeTimeColumnWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              departureTime,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.body,
            ),
            if (arrivalTime != null) ...[
              const SizedBox(height: AppSpacing.section),
              Text(
                arrivalTime!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.body,
              ),
            ],
          ],
        ),
      ),
      const SizedBox(width: AppSpacing.xs),
      Padding(
        padding: const EdgeInsets.only(top: AppSpacing.xs),
        child: Column(
          children: [
            Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                color: AppColors.timeline,
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: AppSpacing.xxs,
              height: AppSpacing.routeLineHeight,
              color: AppColors.timeline,
            ),
            Container(
              width: 9,
              height: 9,
              decoration: const BoxDecoration(
                color: AppColors.timeline,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    origin,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.cardTitle,
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(child: trailing!),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              destination,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.cardTitle,
            ),
          ],
        ),
      ),
    ],
  );
}
