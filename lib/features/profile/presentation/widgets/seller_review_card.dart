import 'package:flutter/material.dart';
import '../../../../core/localization/relative_time_localization.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/star_rating_bar.dart';
import '../../../../l10n/app_localizations.dart';

class SellerReviewCard extends StatelessWidget {
  final UserFeedback review;
  const SellerReviewCard({super.key, required this.review});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HiveCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                HexAvatar(initials: review.reviewerInitials, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(review.reviewerName, style: text.titleSmall),
                      Text(
                        [
                          if (review.city.isNotEmpty) review.city,
                          localizedRelativeTime(l10n, review.timeAgo),
                        ].join(' · '),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
                StarRatingDisplay(
                  rating: review.rating.toDouble(),
                  iconSize: 13,
                ),
              ],
            ),
            if (review.comment.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(review.comment, style: text.bodyMedium),
            ],
          ],
        ),
      ),
    );
  }
}
