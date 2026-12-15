import 'package:flutter/material.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hive_card.dart';

///  library card
class LibraryBookCard extends StatelessWidget {
  final LibraryEntryModel entry;
  final VoidCallback onTap;

  const LibraryBookCard({
    super.key,
    required this.entry,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final book = entry.book;
    final l10n = AppLocalizations.of(context);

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
            width: 64,
            height: 94,
            borderRadius: 8,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(
                  'by ${book.author}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                if (entry.status == ReadingStatus.reading) ...[
                  Text(
                    'Page ${entry.currentPage} of ${entry.totalPages} · ${entry.progressPercent}%',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: entry.progress,
                      minHeight: 6,
                      backgroundColor: context.borderColor,
                      color: AppColors.honey,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${entry.chapterLabel ?? 'In progress'} · ${entry.notes.length} ${entry.notes.length == 1 ? 'note' : 'notes'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ] else if (entry.status == ReadingStatus.finished) ...[
                  Text(
                    entry.finishedDateLabel == null
                        ? l10n.finishedRecently
                        : l10n.bookFinishedDate(entry.finishedDateLabel!),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      if (entry.personalRating != null) ...[
                        const Icon(Icons.star_rounded,
                            size: 14, color: AppColors.star),
                        const SizedBox(width: 3),
                        Text(
                          '${entry.personalRating}/5 · ',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                      Text(
                        '${entry.notes.length} ${entry.notes.length == 1 ? 'note' : 'notes'}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ] else ...[
                  Text(
                    l10n.statusWantToRead,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${book.averageRating.toStringAsFixed(1)} ★ · ${book.pages} pages',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded,
              size: 20, color: context.textSecondary),
        ],
      ),
    );
  }
}
