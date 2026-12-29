import 'package:material_ui/material_ui.dart';

import 'app_icons.dart';
import '../theme/spacing.dart';

class GuestActionNotice extends StatelessWidget {
  const GuestActionNotice({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Icon(AppIcons.info, color: Theme.of(context).colorScheme.secondary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}
