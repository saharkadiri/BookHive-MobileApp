import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class CardBadge extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isWarm;
  const CardBadge({
    super.key,
    required this.label,
    this.icon,
    this.isWarm = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isWarm ? AppColors.espresso : context.textPrimary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isWarm ? AppColors.honeySoft : context.surfaceAltColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text.rich(
        TextSpan(
          children: [
            if (icon != null)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 4),
                  child: Icon(icon, size: 13, color: color),
                ),
              ),
            TextSpan(text: label),
          ],
        ),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
