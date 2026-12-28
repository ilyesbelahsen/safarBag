import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'public_traveler_repository.dart';

class PublicTravelerAvatar extends ConsumerWidget {
  const PublicTravelerAvatar({
    required this.travelerId,
    required this.firstName,
    required this.radius,
    required this.photoAvailable,
    super.key,
  });

  final String travelerId;
  final String? firstName;
  final double radius;
  final bool photoAvailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = photoAvailable
        ? ref.watch(publicTravelerPhotoProvider(travelerId)).value
        : null;
    return CircleAvatar(
      radius: radius,
      backgroundColor: const Color(0xFFFFE2D8),
      backgroundImage: photo == null ? null : MemoryImage(photo),
      child: photo == null
          ? Text(
              firstName?.trim().isNotEmpty == true
                  ? firstName!.trim()[0].toUpperCase()
                  : '?',
              style: Theme.of(context).textTheme.titleLarge,
            )
          : null,
    );
  }
}
