import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:pinjem_aja_mobile/main.dart' show AppColors;

const myAvatarHeroTag = 'my-profile-avatar';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.username,
    this.imageUrl,
    this.radius = 30,
    this.heroTag,
  });

  final String username;
  final String? imageUrl;
  final double radius;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final initial = username.isEmpty ? '?' : username[0].toUpperCase();
    final fallback = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary,
      child: Text(initial,
          style: TextStyle(
              fontSize: radius * 0.8,
              fontWeight: FontWeight.w700,
              color: AppColors.white)),
    );
    final Widget avatar = imageUrl == null
        ? fallback
        : ClipOval(
            child: SizedBox(
              width: radius * 2,
              height: radius * 2,
              child: CachedNetworkImage(
                imageUrl: imageUrl!,
                fit: BoxFit.cover,
                placeholder: (context, url) => fallback,
                errorWidget: (context, url, error) => fallback,
              ),
            ),
          );
    return heroTag == null ? avatar : Hero(tag: heroTag!, child: avatar);
  }
}
