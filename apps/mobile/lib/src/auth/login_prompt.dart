import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'auth_controller.dart';
import 'login_screen.dart';

Future<bool> requireSignIn(BuildContext context, WidgetRef ref) async {
  if (ref.read(authControllerProvider).isLoading) {
    try {
      await ref.read(authControllerProvider.future);
    } catch (_) {
      // A failed session restore should fall back to the sign-in prompt.
    }
  }

  if (ref.read(authControllerProvider).value != null) return true;
  if (!context.mounted) return false;

  return await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (dialogContext) => Dialog.fullscreen(
          child: LoginScreen(
            onClose: () => Navigator.of(dialogContext).pop(false),
            onAuthenticated: () => Navigator.of(dialogContext).pop(true),
          ),
        ),
      ) ??
      false;
}
