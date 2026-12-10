import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Signature BookHive hexagonal avatar used in Community Feed (36),
/// Book Reviews (13), Sellers (14), and Add Post (35).
class HexAvatar extends StatelessWidget {
  final String initials;
  final double size;
  final Color? backgroundColor;
  final Color? textColor;

  const HexAvatar({
    super.key,
    required this.initials,
    this.size = 42,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return ClipPath(
      clipper: _HexClipper(),
      child: Container(
        width: size,
        height: size,
        color: backgroundColor ?? AppColors.espresso,
        alignment: Alignment.center,
        child: Text(
          initials,
          style: TextStyle(
            color: textColor ?? AppColors.honey,
            fontSize: size * 0.34,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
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

/// Circular warm-bordered reader avatar used on Profile (40) & Store (19-21).
class ReaderCircleAvatar extends StatelessWidget {
  final String initials;
  final double radius;
  final bool showEditBadge;

  const ReaderCircleAvatar({
    super.key,
    required this.initials,
    this.radius = 24,
    this.showEditBadge = false,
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
            child: Text(
              initials,
              style: TextStyle(
                color: AppColors.espresso,
                fontSize: radius * 0.65,
                fontWeight: FontWeight.w800,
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
              child: const Icon(Icons.edit_rounded, size: 13, color: Colors.white),
            ),
          ),
      ],
    );
  }
}
