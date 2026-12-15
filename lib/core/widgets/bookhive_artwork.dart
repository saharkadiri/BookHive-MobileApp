import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/logic/auth_bloc.dart';
import '../router/app_routes.dart';
import '../services/service_locator.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// BookHive hexagon emblem + wordmark shown in top app bars & Welcome screen.
class BookHiveBrandMark extends StatelessWidget {
  final double iconSize;
  final double fontSize;
  const BookHiveBrandMark({
    super.key,
    this.iconSize = 28,
    this.fontSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        AuthBloc? authBloc;
        try {
          authBloc = context.read<AuthBloc>();
        } catch (_) {}
        final isSignedIn =
            authBloc?.state.isAuthenticated ?? ServiceLocator.isAuthenticated;
        context.go(isSignedIn ? AppRoutes.home : AppRoutes.welcome);
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(iconSize, iconSize),
            painter: _HexLogoPainter(
              strokeColor:
                  context.isDark ? const Color(0xFFD14B33) : AppColors.espresso,
              fillColor: context.isDark ? AppColors.darkSurface : Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'BookHive',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              color: context.textPrimary,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _HexLogoPainter extends CustomPainter {
  final Color strokeColor;
  final Color fillColor;
  const _HexLogoPainter({required this.strokeColor, required this.fillColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.46;
    final hex = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 2;
      final pt = Offset(
          center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
      if (i == 0) {
        hex.moveTo(pt.dx, pt.dy);
      } else {
        hex.lineTo(pt.dx, pt.dy);
      }
    }
    hex.close();
    canvas.drawPath(hex, Paint()..color = fillColor);
    canvas.drawPath(
      hex,
      Paint()
        ..color = strokeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Open book icon inside hex
    final leftPage = Path()
      ..moveTo(center.dx, center.dy - r * 0.15)
      ..lineTo(center.dx - r * 0.48, center.dy - r * 0.35)
      ..lineTo(center.dx - r * 0.48, center.dy + r * 0.25)
      ..lineTo(center.dx, center.dy + r * 0.42)
      ..close();
    final rightPage = Path()
      ..moveTo(center.dx, center.dy - r * 0.15)
      ..lineTo(center.dx + r * 0.48, center.dy - r * 0.35)
      ..lineTo(center.dx + r * 0.48, center.dy + r * 0.25)
      ..lineTo(center.dx, center.dy + r * 0.42)
      ..close();

    canvas.drawPath(leftPage, Paint()..color = strokeColor);
    canvas.drawPath(rightPage, Paint()..color = AppColors.honey);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Cute BookHive Bee illustration reused in ALL empty states (Screens 11, 29-33).
class BookHiveBeeIllustration extends StatelessWidget {
  final double size;
  final bool isSad;
  const BookHiveBeeIllustration({
    super.key,
    this.size = 92,
    this.isSad = true,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 0.86),
      painter: _BeePainter(isSad: isSad, isDark: context.isDark),
    );
  }
}

class _BeePainter extends CustomPainter {
  final bool isSad;
  final bool isDark;
  const _BeePainter({required this.isSad, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.54;

    // Wings
    final wingFill = Paint()
      ..color = isDark ? const Color(0xFFFFF8E1) : const Color(0xFFFFFBF0);
    final wingStroke = Paint()
      ..color = const Color(0xFFD9B266)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final leftWing = Rect.fromCenter(
      center: Offset(cx - size.width * 0.23, cy - size.height * 0.08),
      width: size.width * 0.34,
      height: size.height * 0.24,
    );
    final rightWing = Rect.fromCenter(
      center: Offset(cx + size.width * 0.23, cy - size.height * 0.08),
      width: size.width * 0.34,
      height: size.height * 0.24,
    );
    canvas.drawOval(leftWing, wingFill);
    canvas.drawOval(leftWing, wingStroke);
    canvas.drawOval(rightWing, wingFill);
    canvas.drawOval(rightWing, wingStroke);

    // Body
    final bodyRect = Rect.fromCenter(
      center: Offset(cx, cy + size.height * 0.08),
      width: size.width * 0.32,
      height: size.height * 0.44,
    );
    canvas.drawOval(bodyRect, Paint()..color = AppColors.honey);

    // Stripes clipped to body
    canvas.save();
    canvas.clipPath(Path()..addOval(bodyRect));
    final stripePaint = Paint()..color = AppColors.espresso;
    canvas.drawRect(
      Rect.fromLTWH(bodyRect.left, cy + size.height * 0.02, bodyRect.width, 6),
      stripePaint,
    );
    canvas.drawRect(
      Rect.fromLTWH(bodyRect.left, cy + size.height * 0.14, bodyRect.width, 6),
      stripePaint,
    );
    canvas.restore();

    // Head
    final headCenter = Offset(cx, cy - size.height * 0.14);
    final headR = size.width * 0.145;
    canvas.drawCircle(
        headCenter, headR, Paint()..color = const Color(0xFFF6A817));

    // Antennae
    final antPaint = Paint()
      ..color = AppColors.espresso
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(cx - headR * 0.45, headCenter.dy - headR * 0.8),
      Offset(cx - headR * 0.85, headCenter.dy - headR * 1.4),
      antPaint,
    );
    canvas.drawLine(
      Offset(cx + headR * 0.45, headCenter.dy - headR * 0.8),
      Offset(cx + headR * 0.85, headCenter.dy - headR * 1.4),
      antPaint,
    );
    canvas.drawCircle(
      Offset(cx - headR * 0.85, headCenter.dy - headR * 1.4),
      2.2,
      Paint()..color = AppColors.espresso,
    );
    canvas.drawCircle(
      Offset(cx + headR * 0.85, headCenter.dy - headR * 1.4),
      2.2,
      Paint()..color = AppColors.espresso,
    );

    // Eyes
    final eyePaint = Paint()..color = AppColors.espresso;
    canvas.drawCircle(
        Offset(cx - headR * 0.36, headCenter.dy - 1), 2.1, eyePaint);
    canvas.drawCircle(
        Offset(cx + headR * 0.36, headCenter.dy - 1), 2.1, eyePaint);

    // Mouth
    final mouthPaint = Paint()
      ..color = AppColors.espresso
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    final mouthPath = Path();
    if (isSad) {
      mouthPath.moveTo(cx - 5, headCenter.dy + 6);
      mouthPath.quadraticBezierTo(
          cx, headCenter.dy + 2, cx + 5, headCenter.dy + 6);
    } else {
      mouthPath.moveTo(cx - 5, headCenter.dy + 4);
      mouthPath.quadraticBezierTo(
          cx, headCenter.dy + 8, cx + 5, headCenter.dy + 4);
    }
    canvas.drawPath(mouthPath, mouthPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Curved wave clipper used on Auth & Welcome headers (Screens 01, 02, 03).
class BottomWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path()
      ..lineTo(0, size.height - 28)
      ..quadraticBezierTo(
        size.width * 0.26,
        size.height - 54,
        size.width * 0.52,
        size.height - 22,
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height + 8,
        size.width,
        size.height - 26,
      )
      ..lineTo(size.width, 0)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

/// Hero illustration banner for Welcome (01), Login (02), and Sign Up (03).
class AuthHeroIllustration extends StatelessWidget {
  final double height;
  final bool showBrandLogo;
  final VoidCallback? onBack;

  const AuthHeroIllustration({
    super.key,
    required this.height,
    this.showBrandLogo = false,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    return ClipPath(
      clipper: BottomWaveClipper(),
      child: Container(
        height: height,
        width: double.infinity,
        color: isDark ? const Color(0xFF2B2014) : const Color(0xFFFBE9BC),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _AuthIllustrationPainter(isDark: isDark),
              ),
            ),
            if (showBrandLogo)
              const SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: EdgeInsets.only(top: 14),
                    child: BookHiveBrandMark(iconSize: 28, fontSize: 20),
                  ),
                ),
              ),
            if (onBack != null)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(left: 12, top: 8),
                  child: Material(
                    color: isDark
                        ? Colors.white.withAlpha(24)
                        : Colors.white.withAlpha(180),
                    shape: const CircleBorder(),
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: context.textPrimary,
                      ),
                      onPressed: onBack,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AuthIllustrationPainter extends CustomPainter {
  final bool isDark;
  const _AuthIllustrationPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Soft sun halo
    canvas.drawCircle(
      Offset(w * 0.72, h * 0.42),
      h * 0.22,
      Paint()
        ..color = isDark ? const Color(0xFF5A3F1A) : const Color(0xFFF6D57A),
    );

    // Subtle hexagon outlines on left
    final hexStroke = Paint()
      ..color = isDark ? const Color(0xFF5A4528) : const Color(0xFFD8B974)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    _drawHex(canvas, Offset(w * 0.14, h * 0.46), 16, hexStroke);
    _drawHex(canvas, Offset(w * 0.22, h * 0.54), 16, hexStroke);
    _drawHex(canvas, Offset(w * 0.14, h * 0.62), 16, hexStroke);

    // Soft hill base
    final hillPath = Path()
      ..moveTo(0, h * 0.78)
      ..quadraticBezierTo(w * 0.3, h * 0.66, w * 0.6, h * 0.74)
      ..quadraticBezierTo(w * 0.85, h * 0.80, w, h * 0.70)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      hillPath,
      Paint()
        ..color = isDark ? const Color(0xFF42331E) : const Color(0xFFE5D29F),
    );

    // Beehive stacked tiers on the right
    final hiveX = w * 0.70;
    final hiveBaseY = h * 0.72;
    final tierColors = [
      const Color(0xFFE7AA32),
      const Color(0xFFF4C553),
      const Color(0xFFE4A22B),
      const Color(0xFFF6CF6B),
    ];
    final widths = [74.0, 62.0, 48.0, 32.0];
    for (int i = 0; i < 4; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(hiveX, hiveBaseY - i * 13.0),
            width: widths[i],
            height: 15,
          ),
          const Radius.circular(10),
        ),
        Paint()..color = tierColors[i],
      );
    }
    // Hive doorway
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(hiveX, hiveBaseY - 4),
        width: 16,
        height: 22,
      ),
      Paint()..color = AppColors.espresso,
    );

    // Open book foreground left-center
    final bookCenterX = w * 0.44;
    final bookY = h * 0.78;
    // Cover shadow
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(bookCenterX, bookY + 4), width: 156, height: 48),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF6B4226),
    );
    // Left page
    final leftPage = Path()
      ..moveTo(bookCenterX, bookY - 22)
      ..quadraticBezierTo(
          bookCenterX - 38, bookY - 30, bookCenterX - 72, bookY - 24)
      ..lineTo(bookCenterX - 74, bookY + 14)
      ..quadraticBezierTo(bookCenterX - 38, bookY + 6, bookCenterX, bookY + 18)
      ..close();
    // Right page
    final rightPage = Path()
      ..moveTo(bookCenterX, bookY - 22)
      ..quadraticBezierTo(
          bookCenterX + 38, bookY - 30, bookCenterX + 72, bookY - 24)
      ..lineTo(bookCenterX + 74, bookY + 14)
      ..quadraticBezierTo(bookCenterX + 38, bookY + 6, bookCenterX, bookY + 18)
      ..close();
    final pageColor = Paint()..color = const Color(0xFFFFFAF0);
    canvas.drawPath(leftPage, pageColor);
    canvas.drawPath(rightPage, pageColor);

    // Bookmark ribbon
    canvas.drawRect(
      Rect.fromLTWH(bookCenterX - 4, bookY + 8, 8, 22),
      Paint()..color = AppColors.honeyDark,
    );

    // Small flying bee accents
    _drawMiniBee(canvas, Offset(w * 0.36, h * 0.48));
    _drawMiniBee(canvas, Offset(w * 0.56, h * 0.34));
    _drawMiniBee(canvas, Offset(w * 0.86, h * 0.54));
  }

  void _drawHex(Canvas canvas, Offset c, double r, Paint paint) {
    final p = Path();
    for (int i = 0; i < 6; i++) {
      final a = (math.pi / 3) * i - math.pi / 6;
      final pt = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    p.close();
    canvas.drawPath(p, paint);
  }

  void _drawMiniBee(Canvas canvas, Offset c) {
    canvas.drawCircle(Offset(c.dx - 2, c.dy - 5), 4,
        Paint()..color = Colors.white.withAlpha(200));
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 14, height: 9),
      Paint()..color = AppColors.honey,
    );
    canvas.drawLine(
      Offset(c.dx - 2, c.dy - 4),
      Offset(c.dx - 2, c.dy + 4),
      Paint()
        ..color = AppColors.espresso
        ..strokeWidth = 2,
    );
    canvas.drawLine(
      Offset(c.dx + 2, c.dy - 4),
      Offset(c.dx + 2, c.dy + 4),
      Paint()
        ..color = AppColors.espresso
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Subtle honeycomb pattern background used on Home Banner (06) and Profile Header (40).
class HoneycombPatternPainter extends CustomPainter {
  final Color lineColor;
  final double hexRadius;

  const HoneycombPatternPainter({
    required this.lineColor,
    this.hexRadius = 22,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final dx = hexRadius * 1.732;
    final dy = hexRadius * 1.5;

    for (double y = -hexRadius; y < size.height + hexRadius; y += dy) {
      final row = (y / dy).round();
      final xOffset = row.isOdd ? dx / 2 : 0.0;
      for (double x = -hexRadius; x < size.width + hexRadius; x += dx) {
        final cx = x + xOffset;
        final path = Path();
        for (int i = 0; i < 6; i++) {
          final a = (math.pi / 3) * i - math.pi / 6;
          final px = cx + hexRadius * math.cos(a);
          final py = y + hexRadius * math.sin(a);
          if (i == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Striped bookshop awning header reused on My Store (21) & Storefront cards.
class StoreAwningCard extends StatelessWidget {
  final String shopName;
  final double rating;
  final int reviewCount;
  final String listingsLabel;
  final String reviewsLabel;
  final String eyebrowLabel;

  const StoreAwningCard({
    super.key,
    required this.shopName,
    required this.rating,
    required this.reviewCount,
    required this.listingsLabel,
    required this.reviewsLabel,
    required this.eyebrowLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color:
            context.isDark ? const Color(0xFF2B2115) : const Color(0xFFFFFBF1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: context.borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Awning stripes
          SizedBox(
            height: 22,
            child: Row(
              children: List.generate(12, (i) {
                return Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: i.isEven
                          ? AppColors.honey
                          : (context.isDark
                              ? const Color(0xFF3E3020)
                              : const Color(0xFFFFF4D2)),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(8),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.espresso,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.storefront_rounded,
                        color: AppColors.honey,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            eyebrowLabel,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: AppColors.honeyDark,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            shopName,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(
                                  fontFamily: 'Georgia',
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    listingsLabel,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: context.textPrimary,
                        ),
                  ),
                ),
                if (reviewCount > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: AppColors.star, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        '${rating.toStringAsFixed(1)} · $reviewsLabel',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
