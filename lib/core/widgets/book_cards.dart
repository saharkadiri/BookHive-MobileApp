import 'package:flutter/material.dart';
import '../models/book_model.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../../l10n/app_localizations.dart';
import 'book_cover_art.dart';
import 'hive_card.dart';
import 'star_rating_bar.dart';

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
                return BookCoverArt.book(
                  book,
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
            _BookRating(book: book, iconSize: 13, fontSize: 11.5),
          ],
        ],
      ),
    );
  }
}

/// The average, or "Not rated yet" for a book without ratings.
class _BookRating extends StatelessWidget {
  final BookModel book;
  final double iconSize;
  final double? fontSize;
  const _BookRating({required this.book, this.iconSize = 15, this.fontSize});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.star_rounded, size: iconSize, color: AppColors.star),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            book.ratingCount == 0
                ? AppLocalizations.of(context).notRatedYet
                : book.averageRating.toStringAsFixed(1),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
          ),
        ),
      ],
    );
  }
}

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final badge = switch (book.badge) {
      BookBadge.mostLoved => l10n.badgeMostLoved,
      BookBadge.forSale => l10n.badgeForSale,
      null => null,
    };
    return HiveCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookCoverArt.book(
            book,
            width: 68,
            height: 98,
            borderRadius: 9,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (badge != null && showPrice) ...[
                  Text(
                    badge,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: context.accentText,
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
                  l10n.byAuthor(book.author),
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
                  _BookRating(book: book),
                const SizedBox(height: 6),
                if (metaFooter != null)
                  Text(metaFooter!,
                      style: Theme.of(context).textTheme.bodySmall)
                else if (showPrice && book.lowestPriceDa != null)
                  Text(
                    formatDa(book.lowestPriceDa!),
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
