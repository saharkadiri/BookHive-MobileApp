import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/reading_status_localization.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/bookshelf.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/sort_menu.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/library_bloc.dart';
import '../widgets/library_actions.dart';
import '../widgets/library_shelves.dart';

/// One shelf of the library with all its books.
class LibraryShelfGridScreen extends StatefulWidget {
  final ReadingStatus shelf;
  const LibraryShelfGridScreen({super.key, required this.shelf});

  @override
  State<LibraryShelfGridScreen> createState() => _LibraryShelfGridScreenState();
}

class _LibraryShelfGridScreenState extends State<LibraryShelfGridScreen> {
  final _searchCtrl = TextEditingController();
  String _sortBy = 'Recent';
  bool _isEditing = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shelf = widget.shelf;
    final isFinishedShelf = shelf == ReadingStatus.finished;
    final state = context.watch<LibraryBloc>().state;
    final all = state.byStatus(shelf);
    final query = _searchCtrl.text.trim().toLowerCase();
    final entries = all
        .where((entry) =>
            query.isEmpty ||
            entry.book.title.toLowerCase().contains(query) ||
            entry.book.author.toLowerCase().contains(query))
        .toList();
    switch (_sortBy) {
      case 'Title':
        entries.sort((a, b) => a.book.title.compareTo(b.book.title));
      case 'Rating':
        entries.sort(
          (a, b) => (b.personalRating ?? 0).compareTo(a.personalRating ?? 0),
        );
      default:
        if (isFinishedShelf) {
          final never = DateTime.fromMillisecondsSinceEpoch(0);
          entries.sort((a, b) =>
              (b.completedAt ?? never).compareTo(a.completedAt ?? never));
        }
    }

    return Scaffold(
      appBar: HiveAppBar(
        showBack: true,
        title: localizedReadingShelf(l10n, shelf),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          HiveSearchBar(
            controller: _searchCtrl,
            hint: switch (shelf) {
              ReadingStatus.reading => l10n.searchReadingHint,
              ReadingStatus.finished => l10n.searchFinishedHint,
              ReadingStatus.wantToRead => l10n.searchSavedHint,
            },
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          if (isFinishedShelf) ...[
            HiveStatsCard(
              items: [
                (
                  '${state.finishedIn(DateTime.now().year)}',
                  l10n.goalsThisYear,
                  null
                ),
                (
                  groupThousands(
                    all.fold(0, (sum, entry) => sum + entry.totalPages),
                  ),
                  l10n.pagesLabel,
                  null
                ),
                (
                  state.averagePersonalRating?.toStringAsFixed(1) ?? '–',
                  l10n.avgRating,
                  Icons.star_rounded
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (isFinishedShelf)
                      Text(
                        l10n.allBooks,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (all.isNotEmpty)
                      TextButton(
                        onPressed: () =>
                            setState(() => _isEditing = !_isEditing),
                        child:
                            Text(_isEditing ? l10n.doneLabel : l10n.editList),
                      ),
                  ],
                ),
              ),
              SortMenu(
                value: _sortBy,
                options: {
                  'Recent': l10n.sortRecent,
                  'Title': l10n.sortTitle,
                  if (isFinishedShelf) 'Rating': l10n.sortRating,
                },
                onSelected: (value) => setState(() => _sortBy = value),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (all.isEmpty && state.status.isLoading)
            const Center(child: CircularProgressIndicator())
          else if (entries.isEmpty)
            query.isEmpty
                ? HiveEmptyState(
                    title: l10n.emptyShelfTitle,
                    subtitle: switch (shelf) {
                      ReadingStatus.reading => l10n.noBooksInProgress,
                      ReadingStatus.finished => l10n.noFinishedYet,
                      ReadingStatus.wantToRead => l10n.noSavedYet,
                    },
                  )
                : HiveEmptyState(
                    title: isFinishedShelf
                        ? l10n.noFinishedFound
                        : l10n.noBooksYetTitle,
                    subtitle: l10n.noShelfResults,
                    primaryLabel: l10n.clearSearch,
                    onPrimaryTap: () => setState(_searchCtrl.clear),
                  )
          else
            Bookcase(
              children: [
                const SizedBox(height: 6),
                ...fullShelves(context, entries, isEditing: _isEditing),
              ],
            ),
          const SizedBox(height: 14),
          HiveButton(
            label: l10n.addBook,
            leadingIcon: Icons.add_rounded,
            variant: HiveButtonVariant.outlined,
            borderRadius: 14,
            onPressed: () => addBookToShelf(context, shelf),
          ),
        ],
      ),
    );
  }
}
