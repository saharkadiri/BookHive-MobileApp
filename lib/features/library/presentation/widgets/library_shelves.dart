import 'dart:math';
import 'package:flutter/material.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/bookshelf.dart';
import '../../../../core/widgets/star_rating_bar.dart';
import '../../../../l10n/app_localizations.dart';
import 'library_actions.dart';
import 'library_book_card.dart';

/// Every book of one shelf, on as many boards as it takes.
List<Widget> fullShelves(
  BuildContext context,
  List<LibraryEntryModel> entries, {
  bool isEditing = false,
}) =>
    [
      if (entries.isNotEmpty && entries.first.status == ReadingStatus.reading)
        for (final entry in entries)
          ShelfNiche(
            key: ValueKey(entry.book.id),
            child: LibraryBookCard(
              entry: entry,
              onRemove: isEditing
                  ? () => confirmRemoveBook(context, entry.book)
                  : null,
            ),
          )
      else if (entries.isNotEmpty)
        LayoutBuilder(
          builder: (context, constraints) {
            final perBoard = max(3, constraints.maxWidth ~/ 130);
            return Column(
              children: [
                for (var i = 0; i < entries.length; i += perBoard)
                  _CoverBoard(
                    entries: entries.skip(i).take(perBoard).toList(),
                    places: perBoard,
                    isEditing: isEditing,
                  ),
              ],
            );
          },
        ),
    ];

/// One board of covers with a paper label under each.
class _CoverBoard extends StatelessWidget {
  final List<LibraryEntryModel> entries;
  final int places;
  final bool isEditing;
  const _CoverBoard({
    required this.entries,
    required this.places,
    required this.isEditing,
  });

  Widget _row(CrossAxisAlignment align, Widget Function(LibraryEntryModel) of) {
    return Row(
      crossAxisAlignment: align,
      spacing: 12,
      children: [
        for (var i = 0; i < places; i++)
          Expanded(
            child: i < entries.length ? of(entries[i]) : const SizedBox(),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ShelfNiche(
        labels: _row(
          CrossAxisAlignment.start,
          (entry) => ExcludeSemantics(child: _label(context, entry)),
        ),
        child: _row(CrossAxisAlignment.end, (entry) => _book(context, entry)),
      );

  Widget _book(BuildContext context, LibraryEntryModel entry) => Stack(
        children: [
          LayoutBuilder(
            builder: (context, constraints) => ShelfCover(
              cover: BookCoverArt.book(
                entry.book,
                width: constraints.maxWidth,
                height: constraints.maxWidth * 1.5,
              ),
              label: libraryEntryLabel(context, entry),
              onTap: () => openLibraryEntry(context, entry),
            ),
          ),
          if (isEditing)
            PositionedDirectional(
              top: 0,
              end: 0,
              child: IconButton.filled(
                tooltip: AppLocalizations.of(context).removeLabel,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                ),
                iconSize: 18,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => confirmRemoveBook(context, entry.book),
              ),
            ),
        ],
      );

  Widget _label(BuildContext context, LibraryEntryModel entry) {
    final text = Theme.of(context).textTheme;
    Widget line(String value, TextStyle? style, Color color) => Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style?.copyWith(fontSize: 11, color: color),
        );
    final detail = entry.status == ReadingStatus.finished
        ? (entry.completedAt == null
            ? AppLocalizations.of(context).bookCompleted
            : shortDate(context, entry.completedAt!))
        : entry.book.pages > 0
            ? AppLocalizations.of(context).pageCount(entry.book.pages)
            : entry.book.author;
    return ShelfLabel(
      children: [
        line(entry.book.title, text.titleSmall, AppColors.espresso),
        if (entry.status == ReadingStatus.finished)
          StarRatingDisplay(
            rating: (entry.personalRating ?? 0).toDouble(),
            iconSize: 12,
            color: AppColors.honeyDark,
          ),
        line(detail, text.bodySmall, AppColors.inkSoft),
      ],
    );
  }
}

/// One shelf at a glance: finished books show their backs, the others their
/// fronts. The place for a new book is always in sight.
class ShelfPreview extends StatelessWidget {
  final ReadingStatus shelf;
  final List<LibraryEntryModel> entries;

  /// Shown while the shelf has no books.
  final String emptyText;

  const ShelfPreview({
    super.key,
    required this.shelf,
    required this.entries,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) => ShelfNiche(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: entries.isEmpty
                  ? _empty(context)
                  : SizedBox(
                      height: 154,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: entries.length,
                        separatorBuilder: (_, __) => SizedBox(
                          width: shelf == ReadingStatus.finished ? 0 : 12,
                        ),
                        itemBuilder: (context, index) => Align(
                          alignment: Alignment.bottomCenter,
                          child: _book(context, entries[index]),
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 10),
            ShelfAddSlot(
              label: AppLocalizations.of(context).addBook,
              onTap: () => addBookToShelf(context, shelf),
            ),
          ],
        ),
      );

  Widget _book(BuildContext context, LibraryEntryModel entry) {
    final label = libraryEntryLabel(context, entry);
    void open() => openLibraryEntry(context, entry);
    return shelf == ReadingStatus.finished
        ? ShelfSpine(book: entry.book, label: label, onTap: open)
        : ShelfCover(
            cover: BookCoverArt.book(entry.book, width: 96, height: 144),
            label: label,
            onTap: open,
            percent:
                shelf == ReadingStatus.reading ? entry.progressPercent : null,
          );
  }

  Widget _empty(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const BookHiveBeeIllustration(size: 62, isSad: false),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                emptyText,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppColors.onWood),
              ),
            ),
          ),
        ],
      );
}
