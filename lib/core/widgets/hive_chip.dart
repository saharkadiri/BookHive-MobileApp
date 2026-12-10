import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Reusable selectable pill chip (Home genres, Store filters, My Library tabs).
class HiveChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback? onTap;
  final bool useDarkSelection;

  const HiveChip({
    super.key,
    required this.label,
    this.isSelected = false,
    this.onTap,
    this.useDarkSelection = false,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    Color border;

    if (isSelected) {
      if (useDarkSelection && !context.isDark) {
        bg = AppColors.espresso;
        fg = Colors.white;
        border = AppColors.espresso;
      } else {
        bg = AppColors.honey;
        fg = AppColors.espresso;
        border = AppColors.honey;
      }
    } else {
      bg = context.surfaceAltColor;
      fg = context.textPrimary;
      border = context.borderColor;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable 2-tab pill toggle (e.g., Discover Books / Readers on Screen 07).
class HiveSegmentedToggle extends StatelessWidget {
  final List<(String label, IconData icon)> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const HiveSegmentedToggle({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.surfaceAltColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.borderColor),
      ),
      child: Row(
        children: List.generate(options.length, (i) {
          final active = i == selectedIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 9),
                decoration: BoxDecoration(
                  color: active ? AppColors.honey : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      options[i].$2,
                      size: 16,
                      color: active ? AppColors.espresso : context.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      options[i].$1,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: active ? AppColors.espresso : context.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
