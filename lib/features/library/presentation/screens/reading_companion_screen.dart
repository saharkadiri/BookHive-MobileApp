import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/reading_status_localization.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../core/widgets/sort_menu.dart';
import '../../../../core/widgets/star_rating_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../discovery/presentation/widgets/review_sheet.dart';
import '../../logic/library_bloc.dart';
import '../widgets/library_actions.dart';
import '../widgets/note_card.dart';

/// Progress and notes of one book.
class ReadingCompanionScreen extends StatefulWidget {
  final String bookId;
  const ReadingCompanionScreen({super.key, required this.bookId});

  @override
  State<ReadingCompanionScreen> createState() => _ReadingCompanionScreenState();
}

class _ReadingCompanionScreenState extends State<ReadingCompanionScreen> {
  final _searchCtrl = TextEditingController();
  String _noteSort = 'Date';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final library = context.watch<LibraryBloc>().state;
    final entry = library.entryForBook(widget.bookId);

    if (entry == null) {
      return Scaffold(
        appBar: HiveAppBar(showBack: true, title: l10n.myLibraryTitle),
        body: library.status.isLoading
            ? const Center(child: CircularProgressIndicator())
            : HiveEmptyState(
                title: l10n.notInLibraryTitle,
                subtitle: l10n.notInLibraryHelp,
                primaryLabel: l10n.viewBookDetails,
                onPrimaryTap: () => context
                    .pushReplacement(AppRoutes.bookDetailsPath(widget.bookId)),
              ),
      );
    }

    final query = _searchCtrl.text.trim().toLowerCase();
    final notes = entry.notes
        .where((note) =>
            query.isEmpty ||
            note.text.toLowerCase().contains(query) ||
            '${note.pageNumber ?? ''}' == query)
        .toList();
    if (_noteSort == 'Page') {
      notes.sort((a, b) => (a.pageNumber ?? 0).compareTo(b.pageNumber ?? 0));
    } else {
      notes.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }

    return Scaffold(
      appBar: HiveAppBar(
        showBack: true,
        title: localizedReadingShelf(l10n, entry.status),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        children: [
          _BookSummary(entry: entry),
          const SizedBox(height: 14),
          if (entry.status == ReadingStatus.reading) ...[
            _ProgressCard(
              // A fresh card when the page changes somewhere else.
              key: ValueKey((entry.currentPage, entry.totalPages)),
              entry: entry,
            ),
            const SizedBox(height: 12),
            HiveButton(
              label: l10n.markAsFinished,
              leadingIcon: Icons.done_all_rounded,
              borderRadius: 14,
              onPressed: () => showFinishBookSheet(context, entry.book),
            ),
            const SizedBox(height: 10),
            _PaceButtons(entry: entry),
          ] else
            HiveButton(
              label: entry.status == ReadingStatus.finished
                  ? l10n.readAgain
                  : l10n.startReading,
              leadingIcon: Icons.menu_book_rounded,
              variant: HiveButtonVariant.outlined,
              borderRadius: 14,
              onPressed: () => runLibraryAction(
                context,
                LibraryStatusUpdated(
                  book: entry.book,
                  status: ReadingStatus.reading,
                ),
                success: l10n.addedToShelf(l10n.shelfCurrentlyReading),
              ),
            ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.myNotes,
                  style:
                      text.headlineSmall?.copyWith(fontFamily: AppFonts.serif),
                ),
              ),
              if (entry.notes.isNotEmpty)
                IconButton(
                  tooltip: l10n.exportNotes,
                  onPressed: () => copyNotes(context, entry),
                  icon: const Icon(Icons.copy_all_rounded),
                ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: context.surfaceAltColor,
                  foregroundColor: context.accentText,
                ),
                onPressed: () => showNoteEditor(
                  context,
                  book: entry.book,
                  suggestedPage: entry.status == ReadingStatus.reading &&
                          entry.currentPage > 0
                      ? entry.currentPage
                      : null,
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(l10n.addNote),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.lock_outline_rounded,
                  size: 13, color: context.textSecondary),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  l10n.personalNotesCount(entry.notes.length),
                  style: text.bodySmall,
                ),
              ),
              if (entry.notes.length > 1)
                SortMenu(
                  value: _noteSort,
                  options: {'Date': l10n.sortDate, 'Page': l10n.sortPage},
                  onSelected: (value) => setState(() => _noteSort = value),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (entry.notes.length > 1) ...[
            HiveSearchBar(
              controller: _searchCtrl,
              hint: l10n.searchNotesHint,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
          ],
          if (notes.isEmpty)
            HiveCard(
              child: Text(
                entry.notes.isEmpty ? l10n.noNotesForBook : l10n.noNotesFound,
                style: text.bodySmall,
              ),
            ),
          for (final note in notes)
            NoteCard(key: ValueKey(note.id), book: entry.book, note: note),
          const SizedBox(height: 10),
          Center(
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.danger),
              onPressed: () async {
                final removed = await confirmRemoveBook(context, entry.book);
                if (removed && context.mounted && context.canPop()) {
                  context.pop();
                }
              },
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(l10n.removeFromLibrary),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookSummary extends StatelessWidget {
  final LibraryEntryModel entry;
  const _BookSummary({required this.entry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final started = entry.startedAt;
    final finished = entry.completedAt;
    return HiveCard(
      onTap: () => context.push(AppRoutes.bookDetailsPath(entry.book.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BookCoverArt.book(entry.book, width: 74, height: 106),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.book.title, style: text.titleLarge),
                const SizedBox(height: 2),
                Text(l10n.byAuthor(entry.book.author), style: text.bodySmall),
                const SizedBox(height: 8),
                if (entry.pace != ReadingPace.active)
                  Text(
                    localizedPace(l10n, entry.pace),
                    style: text.titleSmall?.copyWith(color: context.accentText),
                  ),
                if (finished != null)
                  Text(
                    l10n.bookFinishedDate(shortDate(context, finished)),
                    style: text.titleSmall,
                  ),
                if (entry.personalRating != null)
                  StarRatingDisplay(
                    rating: entry.personalRating!.toDouble(),
                    iconSize: 14,
                  ),
                if (started != null)
                  Text(
                    l10n.startedOn(shortDate(context, started)),
                    style: text.bodySmall,
                  ),
                if (finished == null && entry.updatedAt != null)
                  Text(
                    l10n.lastUpdate(relativeDate(context, entry.updatedAt)),
                    style: text.bodySmall,
                  ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: context.textSecondary),
        ],
      ),
    );
  }
}

class _PaceButtons extends StatelessWidget {
  final LibraryEntryModel entry;
  const _PaceButtons({required this.entry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget button(String label, IconData icon, ReadingPace pace) => Expanded(
          child: HiveButton(
            label: label,
            leadingIcon: icon,
            variant: HiveButtonVariant.outlined,
            height: 44,
            borderRadius: 12,
            onPressed: () => runLibraryAction(
              context,
              LibraryStatusUpdated(
                book: entry.book,
                status: ReadingStatus.reading,
                pace: pace,
              ),
            ),
          ),
        );
    return Row(
      spacing: 10,
      children: [
        if (entry.pace == ReadingPace.active)
          button(l10n.pauseBook, Icons.pause_rounded, ReadingPace.paused)
        else
          button(l10n.resumeBook, Icons.play_arrow_rounded, ReadingPace.active),
        if (entry.pace != ReadingPace.abandoned)
          button(l10n.abandonBook, Icons.close_rounded, ReadingPace.abandoned),
      ],
    );
  }
}

class _ProgressCard extends StatefulWidget {
  final LibraryEntryModel entry;
  const _ProgressCard({super.key, required this.entry});

  @override
  State<_ProgressCard> createState() => _ProgressCardState();
}

class _ProgressCardState extends State<_ProgressCard> {
  late int _page = widget.entry.currentPage;
  late int _total = widget.entry.totalPages;
  late final _pageCtrl = TextEditingController(text: '$_page');
  late final _totalCtrl =
      TextEditingController(text: _total > 0 ? '$_total' : '');

  @override
  void dispose() {
    _pageCtrl.dispose();
    _totalCtrl.dispose();
    super.dispose();
  }

  void _setPage(int page) {
    setState(() => _page = page.clamp(0, _total));
    _pageCtrl.text = '$_page';
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final page = int.tryParse(_pageCtrl.text.trim());
    final total = int.tryParse(_totalCtrl.text.trim());
    if (page == null || total == null || total <= 0 || page > total) {
      MySnackBar.showError(context, l10n.checkPageNumbers);
      return;
    }
    final book = widget.entry.book;
    // The card is replaced when the page changes, so keep the outer context.
    final navigatorContext = Navigator.of(context).context;
    final saved = await runLibraryAction(
      context,
      LibraryProgressUpdated(
        bookId: book.id,
        currentPage: page,
        customTotalPages: total,
      ),
    );
    if (!saved || !navigatorContext.mounted) return;
    if (page == total) {
      await showFinishBookSheet(navigatorContext, book);
    } else {
      MySnackBar.showSuccess(
        navigatorContext,
        l10n.progressSaved(page, total),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final progress = _total > 0 ? (_page / _total).clamp(0.0, 1.0) : 0.0;

    return HiveCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.readingCurrentPage, style: text.titleMedium),
              ),
              Text(
                '${(progress * 100).floor()}%',
                style: text.titleMedium?.copyWith(color: context.accentText),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: context.surfaceAltColor,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.honey, width: 1.4),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 72,
                      child: _numberField(
                        _pageCtrl,
                        style: text.headlineSmall,
                        label: l10n.readingCurrentPage,
                        onChanged: (value) => setState(
                          () => _page = (int.tryParse(value) ?? 0)
                              .clamp(0, _total > 0 ? _total : 1 << 20),
                        ),
                      ),
                    ),
                    Column(
                      children: [
                        _stepButton(Icons.keyboard_arrow_up_rounded,
                            l10n.nextPage, () => _setPage(_page + 1)),
                        _stepButton(Icons.keyboard_arrow_down_rounded,
                            l10n.previousPage, () => _setPage(_page - 1)),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 5,
                      children: [
                        Text(l10n.readingOutOf, style: text.bodyMedium),
                        SizedBox(
                          width: 56,
                          child: _numberField(
                            _totalCtrl,
                            style: text.titleSmall,
                            label: l10n.pageCountLabel,
                            isUnderlined: true,
                            onChanged: (value) => setState(
                              () => _total = int.tryParse(value) ?? 0,
                            ),
                          ),
                        ),
                        Text(l10n.readingPages, style: text.bodyMedium),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(l10n.readingPageHint, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Slider(
            value: _total > 0 ? _page.clamp(0, _total).toDouble() : 0,
            max: _total > 0 ? _total.toDouble() : 1,
            activeColor: AppColors.honey,
            inactiveColor: context.borderColor,
            label: '$_page',
            onChanged: _total > 0 ? (value) => _setPage(value.round()) : null,
          ),
          MyProgressButton(
            label: l10n.updateProgress,
            leadingIcon: Icons.check_rounded,
            variant: HiveButtonVariant.secondary,
            borderRadius: 12,
            height: 46,
            onPressedAsync: _save,
          ),
        ],
      ),
    );
  }

  Widget _stepButton(IconData icon, String label, VoidCallback onTap) =>
      IconButton(
        tooltip: label,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 28),
        icon: Icon(icon, size: 20),
        onPressed: _total > 0 ? onTap : null,
      );

  Widget _numberField(
    TextEditingController controller, {
    required TextStyle? style,
    required String label,
    required ValueChanged<String> onChanged,
    bool isUnderlined = false,
  }) {
    final border =
        isUnderlined ? const UnderlineInputBorder() : InputBorder.none;
    return Semantics(
      label: label,
      child: TextField(
        controller: controller,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(5),
        ],
        style: style,
        decoration: InputDecoration(
          isDense: true,
          filled: false,
          border: border,
          enabledBorder: border,
          focusedBorder: border,
          contentPadding: const EdgeInsets.symmetric(vertical: 4),
        ),
        onChanged: onChanged,
      ),
    );
  }
}
