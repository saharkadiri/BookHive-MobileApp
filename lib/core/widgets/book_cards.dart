import 'package:flutter/material.dart';
import '../models/book_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'book_cover_art.dart';
import 'hive_card.dart';
import 'star_rating_bar.dart';

/// Reusable BookCoverCard used on Home (3-column compact shelf)
/// and Library See-All grids (3-column shelf).
class BookCoverCard extends StatelessWidget {
  final BookModel book;
  final VoidCallback onTap;
  final bool compactGrid;
  final int? personalRating;
  final String? footerLabel;
  final double? progressValue;

  const BookCoverCard({
    super.key,
    required this.book,
    required this.onTap,
    this.compactGrid = false,
    this.personalRating,
    this.footerLabel,
    this.progressValue,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return BookCoverArt(
                  title: book.title,
                  author: book.author,
                  startColor: book.coverStartColor,
                  endColor: book.coverEndColor,
                  textColor: book.coverTextColor,
                  width: constraints.maxWidth,
                  height: constraints.maxHeight,
                  borderRadius: 10,
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          if (compactGrid) ...[
            if (progressValue != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: progressValue,
                  minHeight: 4.5,
                  backgroundColor: context.borderColor,
                  color: AppColors.honey,
                ),
              ),
              const SizedBox(height: 4),
            ] else if (personalRating != null) ...[
              StarRatingDisplay(
                rating: personalRating!.toDouble(),
                iconSize: 12,
              ),
              const SizedBox(height: 2),
            ],
            if (footerLabel != null)
              Text(
                footerLabel!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                    ),
              ),
          ] else ...[
            Text(
              book.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 1),
            Text(
              book.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                  ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                const Icon(Icons.star_rounded, size: 13, color: AppColors.star),
                const SizedBox(width: 2),
                Text(
                  book.averageRating.toStringAsFixed(1),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: context.textPrimary,
                      ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Reusable horizontal BookListCard used on Discover (Screen 07).
class BookListCard extends StatelessWidget {
  final BookModel book;
  final VoidCallback onTap;
  final bool showPrice;
  final String? statusSubtitle;
  final String? metaFooter;
  final Widget? trailing;

  const BookListCard({
    super.key,
    required this.book,
    required this.onTap,
    this.showPrice = true,
    this.statusSubtitle,
    this.metaFooter,
    this.trailing,
  });

  String _formatPrice(int priceDa) {
    final s = priceDa.toString();
    if (s.length > 3) {
      return '${s.substring(0, s.length - 3)},${s.substring(s.length - 3)} DA';
    }
    return '$s DA';
  }

  @override
  Widget build(BuildContext context) {
    return HiveCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookCoverArt(
            title: book.title,
            author: book.author,
            startColor: book.coverStartColor,
            endColor: book.coverEndColor,
            textColor: book.coverTextColor,
            width: 68,
            height: 98,
            borderRadius: 9,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (book.badgeText != null && showPrice) ...[
                  Text(
                    book.badgeText!,
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppColors.honeyDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  'by ${book.author}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                if (statusSubtitle != null)
                  Text(
                    statusSubtitle!,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  )
                else
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          size: 15, color: AppColors.star),
                      const SizedBox(width: 4),
                      Text(
                        '${book.averageRating.toStringAsFixed(1)} (${book.ratingCount})',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: context.textPrimary,
                            ),
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                if (metaFooter != null)
                  Text(metaFooter!, style: Theme.of(context).textTheme.bodySmall)
                else if (showPrice && book.lowestPriceDa != null)
                  Text(
                    _formatPrice(book.lowestPriceDa!),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
