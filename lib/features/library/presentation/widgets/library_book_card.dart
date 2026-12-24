import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/reading_status_localization.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/star_rating_bar.dart';
import '../../../../l10n/app_localizations.dart';

void openLibraryEntry(BuildContext context, LibraryEntryModel entry) =>
    context.push(
      entry.status == ReadingStatus.wantToRead
          ? AppRoutes.bookDetailsPath(entry.book.id)
          : AppRoutes.readingCompanionPath(entry.book.id),
    );

class LibraryBookCard extends StatelessWidget {
  final LibraryEntryModel entry;

  /// Shows a remove button instead of the arrow.
  final VoidCallback? onRemove;

  const LibraryBookCard({super.key, required this.entry, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final book = entry.book;
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;

    return HiveCard(
      onTap: () => openLibraryEntry(context, entry),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookCoverArt.book(book, width: 64, height: 94, borderRadius: 8),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
                ),
                const SizedBox(height: 2),
                Text(l10n.byAuthor(book.author), style: text.bodySmall),
                const SizedBox(height: 8),
                ...switch (entry.status) {
                  ReadingStatus.reading => [
                      Text(
                        l10n.pageProgress(
                          entry.currentPage,
                          entry.totalPages,
                          entry.progressPercent,
                        ),
                        style: text.titleSmall,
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
                        [
                          if (entry.pace != ReadingPace.active)
                            localizedPace(l10n, entry.pace)
                          else if (entry.updatedAt != null)
                            l10n.lastRead(
                                relativeDate(context, entry.updatedAt)),
                          l10n.notesCount(entry.notes.length),
                        ].join(' · '),
                        style: text.bodySmall,
                      ),
                    ],
                  ReadingStatus.finished => [
                      Text(
                        entry.completedAt == null
                            ? l10n.bookCompleted
                            : l10n.bookFinishedDate(
                                shortDate(context, entry.completedAt!),
                              ),
                        style: text.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      if (entry.personalRating != null)
                        StarRatingDisplay(
                          rating: entry.personalRating!.toDouble(),
                          iconSize: 14,
                        ),
                      if (entry.notes.isNotEmpty)
                        Text(
                          l10n.notesCount(entry.notes.length),
                          style: text.bodySmall,
                        ),
                    ],
                  ReadingStatus.wantToRead => [
                      Text(l10n.statusWantToRead, style: text.titleSmall),
                      const SizedBox(height: 4),
                      if (book.pages > 0)
                        Text(l10n.pageCount(book.pages), style: text.bodySmall),
                    ],
                },
              ],
            ),
          ),
          if (onRemove != null)
            IconButton(
              tooltip: l10n.removeLabel,
              onPressed: onRemove,
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.danger),
            )
          else
            Icon(Icons.chevron_right_rounded,
                size: 20, color: context.textSecondary),
        ],
      ),
    );
  }
}
