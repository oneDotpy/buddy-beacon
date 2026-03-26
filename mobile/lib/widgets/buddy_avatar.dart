import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../core/theme.dart';

class BuddyAvatar extends StatelessWidget {
  final String? imageUrl;
  final double size;

  const BuddyAvatar({super.key, this.imageUrl, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: kYellow,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: imageUrl != null && imageUrl!.isNotEmpty
          ? CachedNetworkImage(
              imageUrl: imageUrl!,
              fit: BoxFit.cover,
              placeholder: (_, __) => const _DefaultAvatar(),
              errorWidget: (_, __, ___) => const _DefaultAvatar(),
            )
          : const _DefaultAvatar(),
    );
  }
}

class _DefaultAvatar extends StatelessWidget {
  const _DefaultAvatar();
  @override
  Widget build(BuildContext context) {
    return const Icon(Icons.person, color: kNavy, size: 28);
  }
}
