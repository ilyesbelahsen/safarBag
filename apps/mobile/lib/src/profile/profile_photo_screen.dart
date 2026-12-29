import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../auth/auth_controller.dart';
import '../common/app_icons.dart';
import '../core/api_failure.dart';
import 'profile_avatar.dart';
import 'profile_repository.dart';

const _maxPhotoBytes = 5 * 1024 * 1024;

class ProfilePhotoScreen extends ConsumerStatefulWidget {
  const ProfilePhotoScreen({super.key});

  @override
  ConsumerState<ProfilePhotoScreen> createState() => _ProfilePhotoScreenState();
}

class _ProfilePhotoScreenState extends ConsumerState<ProfilePhotoScreen> {
  final _picker = ImagePicker();
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final user = ref.watch(authControllerProvider).value;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.editProfilePhoto)),
        body: Center(child: Text(strings.genericError)),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(strings.editProfilePhoto)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Center(child: ProfileAvatar(user: user, radius: 72)),
          const SizedBox(height: 20),
          Text(strings.photoRequirements, textAlign: TextAlign.center),
          const SizedBox(height: 24),
          FilledButton.icon(
            key: const Key('choose-profile-photo'),
            onPressed: _busy ? null : _choosePhoto,
            icon: const Icon(AppIcons.image),
            label: Text(strings.choosePhoto),
          ),
          if (user.profilePhotoAvailable) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('remove-profile-photo'),
              onPressed: _busy ? null : _removePhoto,
              icon: const Icon(AppIcons.delete),
              label: Text(strings.removePhoto),
            ),
          ],
          if (_busy) ...[
            const SizedBox(height: 20),
            const Center(child: CircularProgressIndicator()),
          ],
        ],
      ),
    );
  }

  Future<void> _choosePhoto() async {
    final strings = AppLocalizations.of(context);
    try {
      final image = await _picker.pickImage(source: ImageSource.gallery);
      if (image == null || !mounted) return;
      final length = await image.length();
      if (length > _maxPhotoBytes) {
        _showMessage(strings.photoTooLarge);
        return;
      }
      final extension = image.name.split('.').last.toLowerCase();
      if (!{'jpg', 'jpeg', 'png'}.contains(extension)) {
        _showMessage(strings.photoInvalid);
        return;
      }
      final bytes = await image.readAsBytes();
      setState(() => _busy = true);
      final updated = await ref
          .read(profileRepositoryProvider)
          .uploadPhoto(bytes);
      ref.read(authControllerProvider.notifier).updateProfile(updated);
      ref.invalidate(profilePhotoProvider(updated.id));
      if (mounted) {
        _showMessage(strings.photoUpdated);
        context.pop();
      }
    } on ApiFailure {
      if (mounted) _showMessage(strings.photoInvalid);
    } on FormatException {
      if (mounted) _showMessage(strings.photoInvalid);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _removePhoto() async {
    setState(() => _busy = true);
    try {
      final updated = await ref.read(profileRepositoryProvider).deletePhoto();
      ref.read(authControllerProvider.notifier).updateProfile(updated);
      ref.invalidate(profilePhotoProvider(updated.id));
      if (mounted) {
        _showMessage(AppLocalizations.of(context).photoRemoved);
        context.pop();
      }
    } on ApiFailure {
      if (mounted) _showMessage(AppLocalizations.of(context).genericError);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}
