import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/user_profile.dart';
import '../common/app_avatar.dart';
import 'profile_repository.dart';

class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({required this.user, required this.radius, super.key});

  final UserProfile user;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = user.profilePhotoAvailable
        ? ref.watch(profilePhotoProvider(user.id))
        : null;
    final image = photo?.value;
    return AppAvatar(
      radius: radius,
      image: image == null ? null : MemoryImage(image),
      initial: user.name?.isNotEmpty == true ? user.name![0] : user.email[0],
      verified: user.identityStatus == 'VERIFIED',
    );
  }
}
