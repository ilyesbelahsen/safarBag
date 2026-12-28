import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/user_profile.dart';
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
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFFFE2D8),
      backgroundImage: image == null ? null : MemoryImage(image),
      child: image == null
          ? Text(
              (user.name?.isNotEmpty == true ? user.name![0] : user.email[0])
                  .toUpperCase(),
              style: Theme.of(context).textTheme.headlineMedium,
            )
          : null,
    );
  }
}
