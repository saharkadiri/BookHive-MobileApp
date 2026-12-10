import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Compact read-only star rating row.
class StarRatingDisplay extends StatelessWidget {
  final double rating;
  final double iconSize;
  final String? suffixText;

  const StarRatingDisplay({
    super.key,
    required this.rating,
    this.iconSize = 15,
    this.suffixText,
  });

  @override
  Widget build(BuildContext context) {
    final fullStars = rating.round().clamp(0, 5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ...List.generate(5, (i) {
          return Icon(
            i < fullStars ? Icons.star_rounded : Icons.star_outline_rounded,
            color: AppColors.star,
            size: iconSize,
          );
        }),
        if (suffixText != null) ...[
          const SizedBox(width: 6),
          Text(
            suffixText!,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: context.textPrimary,
                ),
          ),
        ],
      ],
    );
  }
}

/// Interactive tap-to-rate star bar used on Book Details (Screen 13).
/// Saves rating instantly on tap (no Save button required per spec).
class InteractiveStarRating extends StatelessWidget {
  final int currentRating;
  final ValueChanged<int> onRated;
  final double size;

  const InteractiveStarRating({
    super.key,
    required this.currentRating,
    required this.onRated,
    this.size = 38,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: List.generate(5, (i) {
        final starVal = i + 1;
        final filled = starVal <= currentRating;
        return IconButton(
          onPressed: () => onRated(starVal),
          icon: Icon(
            filled ? Icons.star_rounded : Icons.star_border_rounded,
            color: AppColors.star,
            size: size,
          ),
        );
      }),
    );
  }
}

/// Horizontal rating breakdown bars (5 down to 1) used on Book Details (13).
class RatingBreakdownBars extends StatelessWidget {
  final Map<int, int> breakdown;

  const RatingBreakdownBars({super.key, required this.breakdown});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [5, 4, 3, 2, 1].map((star) {
        final pct = (breakdown[star] ?? 0).clamp(0, 100);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2.5),
          child: Row(
            children: [
              SizedBox(
                width: 14,
                child: Text(
                  '$star',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: pct / 100.0,
                    minHeight: 6,
                    backgroundColor: context.borderColor,
                    color: AppColors.honey,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 32,
                child: Text(
                  '$pct%',
                  textAlign: TextAlign.end,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
