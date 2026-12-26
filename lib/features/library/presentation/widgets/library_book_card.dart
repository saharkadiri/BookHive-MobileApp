import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/reading_status_localization.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/book_progress.dart';
import '../../../../core/widgets/paper.dart';
import '../../../../core/widgets/bookshelf.dart';
import '../../../../l10n/app_localizations.dart';

void openLibraryEntry(BuildContext context, LibraryEntryModel entry) =>
    context.push(
      entry.status == ReadingStatus.wantToRead
          ? AppRoutes.bookDetailsPath(entry.book.id)
          : AppRoutes.readingCompanionPath(entry.book.id),
    );

/// The book, its author and what matters on its shelf, for screen readers.
String libraryEntryLabel(BuildContext context, LibraryEntryModel entry) {
  final l10n = AppLocalizations.of(context);
  return [
    entry.book.title,
    l10n.byAuthor(entry.book.author),
    switch (entry.status) {
      ReadingStatus.reading => l10n.pageProgress(
          entry.currentPage,
          entry.totalPages,
          entry.progressPercent,
        ),
      ReadingStatus.finished => entry.completedAt == null
          ? l10n.bookCompleted
          : l10n.bookFinishedDate(shortDate(context, entry.completedAt!)),
      ReadingStatus.wantToRead => l10n.statusWantToRead,
    },
    if (entry.status == ReadingStatus.finished && entry.personalRating != null)
      l10n.starsCount(entry.personalRating!),
  ].join(', ');
}

/// A book being read, standing on a shelf beside its index card.
class LibraryBookCard extends StatelessWidget {
  final LibraryEntryModel entry;

  /// Shows a remove button instead of the arrow.
  final VoidCallback? onRemove;

  const LibraryBookCard({super.key, required this.entry, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final book = entry.book;
    final l10n = AppLocalizations.of(context);
    final text = paperText(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        ShelfCover(
          cover: BookCoverArt.book(book, width: 92, height: 138),
          percent: entry.progressPercent,
          label: libraryEntryLabel(context, entry),
          onTap: () => openLibraryEntry(context, entry),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: GestureDetector(
            onTap: () => openLibraryEntry(context, entry),
            child: IndexCard(
              title: book.title,
              trailing: onRemove == null
                  ? null
                  : IconButton(
                      tooltip: l10n.removeLabel,
                      onPressed: onRemove,
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppColors.danger),
                    ),
              children: [
                Text(l10n.byAuthor(book.author), style: text.bodySmall),
                const SizedBox(height: 6),
                Text(
                  l10n.pageProgress(
                    entry.currentPage,
                    entry.totalPages,
                    entry.progressPercent,
                  ),
                  style: text.titleSmall,
                ),
                const SizedBox(height: 6),
                BookProgress(
                  value: entry.progress,
                  trackColor: const Color(0x2E3A2A1A),
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    if (entry.pace != ReadingPace.active)
                      localizedPace(l10n, entry.pace)
                    else if (entry.updatedAt != null)
                      l10n.lastRead(relativeDate(context, entry.updatedAt)),
                    l10n.notesCount(entry.notes.length),
                  ].join(' · '),
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
