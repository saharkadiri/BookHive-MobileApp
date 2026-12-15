import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/localization/reading_status_localization.dart';
import '../../../../core/widgets/book_cards.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/library_bloc.dart';

class LibraryShelfGridScreen extends StatefulWidget {
  final ReadingStatus shelf;
  const LibraryShelfGridScreen({super.key, required this.shelf});

  @override
  State<LibraryShelfGridScreen> createState() => _LibraryShelfGridScreenState();
}

class _LibraryShelfGridScreenState extends State<LibraryShelfGridScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  String _sortBy = 'Recent';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _openBook(BuildContext context, LibraryEntryModel entry) {
    if (entry.status == ReadingStatus.reading ||
        entry.status == ReadingStatus.finished) {
      context.push(AppRoutes.readingCompanionPath(entry.book.id));
    } else {
      context.push(AppRoutes.bookDetailsPath(entry.book.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = widget.shelf;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: HiveAppBar(
        showBack: true,
        title: localizedReadingShelf(l10n, shelf),
      ),
      body: BlocBuilder<LibraryBloc, LibraryState>(
        builder: (context, state) {
          final allInShelf = state.byStatus(shelf);
          final filtered = allInShelf.where((e) {
            final q = _query.trim().toLowerCase();
            if (q.isEmpty) return true;
            return e.book.title.toLowerCase().contains(q) ||
                e.book.author.toLowerCase().contains(q);
          }).toList();

          if (_sortBy == 'Title') {
            filtered.sort((a, b) => a.book.title.compareTo(b.book.title));
          } else if (_sortBy == 'Rating') {
            filtered.sort((a, b) => (b.personalRating ??
                    b.book.averageRating.round())
                .compareTo(a.personalRating ?? a.book.averageRating.round()));
          }

          final totalPages = allInShelf.fold<int>(
            0,
            (sum, e) =>
                sum +
                (shelf == ReadingStatus.reading ? e.currentPage : e.totalPages),
          );
          final totalNotes =
              allInShelf.fold<int>(0, (sum, e) => sum + e.notes.length);

          final statsItems = switch (shelf) {
            ReadingStatus.reading => [
                ('${allInShelf.length}', 'Reading', null),
                ('$totalPages', 'Pages read', null),
                ('$totalNotes', 'Notes', null),
              ],
            ReadingStatus.finished => [
                ('${allInShelf.length}', 'This year', null),
                ('$totalPages', 'Pages', null),
                (
                  state.averagePersonalRating.toStringAsFixed(1),
                  'Avg rating',
                  Icons.star_rounded
                ),
              ],
            ReadingStatus.wantToRead => [
                ('${allInShelf.length}', 'Saved', null),
                ('$totalPages', 'Total pages', null),
                (
                  allInShelf.isEmpty
                      ? '0.0'
                      : (allInShelf.fold<double>(
                                  0, (s, e) => s + e.book.averageRating) /
                              allInShelf.length)
                          .toStringAsFixed(1),
                  'Avg rating',
                  Icons.star_rounded
                ),
              ],
          };

          final searchHint = switch (shelf) {
            ReadingStatus.reading => 'Search currently reading...',
            ReadingStatus.finished => 'Search finished books...',
            ReadingStatus.wantToRead => 'Search saved books...',
          };

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const SizedBox(height: 6),
                HiveSearchBar(
                  controller: _searchCtrl,
                  hint: searchHint,
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 12),
                HiveStatsCard(items: statsItems),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('All books (${filtered.length})',
                        style: Theme.of(context).textTheme.bodySmall),
                    PopupMenuButton<String>(
                      initialValue: _sortBy,
                      onSelected: (v) => setState(() => _sortBy = v),
                      itemBuilder: (_) => [
                        PopupMenuItem(
                            value: 'Recent', child: Text(l10n.sortRecent)),
                        PopupMenuItem(
                            value: 'Title', child: Text(l10n.sortTitle)),
                        PopupMenuItem(
                            value: 'Rating', child: Text(l10n.sortRating)),
                      ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: context.cardColor,
                          borderRadius: BorderRadius.circular(99),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _sortBy == 'Recent'
                                  ? l10n.sortBy
                                  : l10n.sortPrefix(switch (_sortBy) {
                                      'Title' => l10n.sortTitle,
                                      'Rating' => l10n.sortRating,
                                      _ => l10n.sortRecent,
                                    }),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.keyboard_arrow_down_rounded,
                                size: 16, color: context.textPrimary),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: filtered.isEmpty
                      ? HiveEmptyState.variant(
                          HiveEmptyVariant.noFinishedBooks,
                          onPrimaryTap: _query.isNotEmpty
                              ? () {
                                  _searchCtrl.clear();
                                  setState(() => _query = '');
                                }
                              : null,
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.only(bottom: 24),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 14,
                            childAspectRatio: 0.56,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (context, index) {
                            final entry = filtered[index];
                            return BookCoverCard(
                              book: entry.book,
                              compactGrid: true,
                              progressValue: shelf == ReadingStatus.reading
                                  ? entry.progress
                                  : null,
                              personalRating: shelf == ReadingStatus.reading
                                  ? null
                                  : (entry.personalRating ??
                                      entry.book.averageRating.round()),
                              footerLabel: switch (shelf) {
                                ReadingStatus.reading =>
                                  '${entry.progressPercent}% · p.${entry.currentPage}',
                                ReadingStatus.finished =>
                                  entry.finishedDateLabel ?? 'Finished',
                                ReadingStatus.wantToRead =>
                                  '${entry.book.pages} pages',
                              },
                              onTap: () => _openBook(context, entry),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
