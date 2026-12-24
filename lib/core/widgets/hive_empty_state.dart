import 'package:flutter/material.dart';
import 'bookhive_artwork.dart';
import 'hive_button.dart';

class HiveEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? primaryLabel;
  final VoidCallback? onPrimaryTap;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryTap;
  final String? tertiaryLabel;
  final VoidCallback? onTertiaryTap;

  /// Shown between the text and the buttons.
  final Widget? details;
  final bool isHappy;

  const HiveEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.primaryLabel,
    this.onPrimaryTap,
    this.secondaryLabel,
    this.onSecondaryTap,
    this.tertiaryLabel,
    this.onTertiaryTap,
    this.details,
    this.isHappy = false,
  });

  @override
  Widget build(BuildContext context) {
    final compactForKeyboard = MediaQuery.viewInsetsOf(context).bottom > 0;
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 24,
          vertical: compactForKeyboard ? 8 : 28,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!compactForKeyboard) ...[
              BookHiveBeeIllustration(size: 96, isSad: !isHappy),
              const SizedBox(height: 18),
            ],
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (details != null) ...[
              const SizedBox(height: 22),
              details!,
            ],
            if (primaryLabel != null && onPrimaryTap != null) ...[
              const SizedBox(height: 22),
              HiveButton(
                label: primaryLabel!,
                borderRadius: 14,
                onPressed: onPrimaryTap,
              ),
            ],
            if (secondaryLabel != null && onSecondaryTap != null) ...[
              const SizedBox(height: 10),
              HiveButton(
                label: secondaryLabel!,
                variant: HiveButtonVariant.outlined,
                borderRadius: 14,
                onPressed: onSecondaryTap,
              ),
            ],
            if (tertiaryLabel != null && onTertiaryTap != null) ...[
              const SizedBox(height: 10),
              HiveButton(
                label: tertiaryLabel!,
                variant: HiveButtonVariant.outlined,
                borderRadius: 14,
                onPressed: onTertiaryTap,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
