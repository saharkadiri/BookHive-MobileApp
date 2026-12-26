import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class HexAvatar extends StatelessWidget {
  final String initials;
  final double size;
  final Color? backgroundColor;
  final Color? textColor;
  final String? imageUrl;

  const HexAvatar({
    super.key,
    required this.initials,
    this.size = 42,
    this.backgroundColor,
    this.textColor,
    this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl ?? '';
    final letters = _letters(context);
    return ClipPath(
      clipper: _HexClipper(),
      child: url.isEmpty
          ? letters
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : letters,
              errorBuilder: (_, __, ___) => letters,
            ),
    );
  }

  Widget _letters(BuildContext context) => Container(
        width: size,
        height: size,
        color: backgroundColor ??
            (context.isDark ? AppColors.woodDark : AppColors.espresso),
        alignment: Alignment.center,
        child: Text(
          initials,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            color: textColor ?? AppColors.honey,
            fontSize: size * 0.34,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
}

class _HexClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(cx, cy);
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final a = (math.pi / 3) * i - math.pi / 2;
      final pt = Offset(cx + r * math.cos(a), cy + r * math.sin(a));
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class ReaderCircleAvatar extends StatelessWidget {
  final String initials;
  final double radius;
  final bool showEditBadge;
  final String? imageUrl;
  final IconData badgeIcon;

  const ReaderCircleAvatar({
    super.key,
    required this.initials,
    this.radius = 24,
    this.showEditBadge = false,
    this.imageUrl,
    this.badgeIcon = Icons.edit_rounded,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          padding: const EdgeInsets.all(2.5),
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.honey,
          ),
          child: CircleAvatar(
            radius: radius,
            backgroundColor: const Color(0xFFFFF4D6),
            child: imageUrl == null || imageUrl!.isEmpty
                ? _initials(initials, radius)
                : ClipOval(
                    child: Image.network(
                      imageUrl!,
                      width: radius * 2,
                      height: radius * 2,
                      fit: BoxFit.cover,
                      loadingBuilder: (_, child, progress) => progress == null
                          ? child
                          : _initials(initials, radius),
                      errorBuilder: (_, __, ___) => _initials(initials, radius),
                    ),
                  ),
          ),
        ),
        if (showEditBadge)
          Positioned(
            right: -2,
            bottom: 0,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: AppColors.espresso,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: Icon(badgeIcon, size: 13, color: Colors.white),
            ),
          ),
      ],
    );
  }

  Widget _initials(String value, double avatarRadius) {
    return Text(
      value,
      style: TextStyle(
        color: AppColors.espresso,
        fontSize: avatarRadius * 0.65,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}
