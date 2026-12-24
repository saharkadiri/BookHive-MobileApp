import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

enum HiveButtonVariant { primary, secondary, outlined, danger }

class HiveButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final HiveButtonVariant variant;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final bool isLoading;
  final bool isExpanded;
  final double? height;
  final double borderRadius;
  final Color? foregroundColor;

  const HiveButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = HiveButtonVariant.primary,
    this.leadingIcon,
    this.trailingIcon,
    this.isLoading = false,
    this.isExpanded = true,
    this.height,
    this.borderRadius = AppDimensions.radiusPill,
    this.foregroundColor,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    BorderSide? border;

    switch (variant) {
      case HiveButtonVariant.primary:
        bg = AppColors.honey;
        fg = AppColors.espresso;
        break;
      case HiveButtonVariant.secondary:
        bg = context.isDark ? const Color(0xFFFCEFDC) : AppColors.espresso;
        fg = context.isDark ? AppColors.espresso : Colors.white;
        break;
      case HiveButtonVariant.outlined:
        bg = context.cardColor;
        fg = context.textPrimary;
        border = BorderSide(color: context.borderColor, width: 1.2);
        break;
      case HiveButtonVariant.danger:
        bg = AppColors.danger;
        fg = Colors.white;
        break;
    }
    if (foregroundColor != null) {
      fg = foregroundColor!;
    }

    final child = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leadingIcon != null) ...[
                Icon(leadingIcon, size: 18, color: fg),
                const SizedBox(width: 8),
              ],
              Flexible(
                // Long translations shrink a little instead of being cut.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: fg,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 8),
                Icon(trailingIcon, size: 18, color: fg),
              ],
            ],
          );

    final button = SizedBox(
      height: height ?? AppDimensions.buttonHeight,
      width: isExpanded ? double.infinity : null,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
            side: border ?? BorderSide.none,
          ),
        ),
        child: child,
      ),
    );

    return button;
  }
}
