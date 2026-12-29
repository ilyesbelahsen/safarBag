import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../common/app_avatar.dart';
import 'public_traveler_repository.dart';

class PublicTravelerAvatar extends ConsumerWidget {
  const PublicTravelerAvatar({
    required this.travelerId,
    required this.firstName,
    required this.radius,
    required this.photoAvailable,
    this.identityVerified = false,
    super.key,
  });

  final String travelerId;
  final String? firstName;
  final double radius;
  final bool photoAvailable;
  final bool identityVerified;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = photoAvailable
        ? ref.watch(publicTravelerPhotoProvider(travelerId)).value
        : null;
    return AppAvatar(
      radius: radius,
      image: photo == null ? null : MemoryImage(photo),
      initial: firstName?.trim().isNotEmpty == true
          ? firstName!.trim()[0]
          : null,
      verified: identityVerified,
    );
  }
}
