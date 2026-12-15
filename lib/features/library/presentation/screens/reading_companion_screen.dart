import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/localization/reading_status_localization.dart';
import '../../../../core/localization/relative_time_localization.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/my_confirmation_dialog.dart';
import '../../../../core/widgets/my_progress_button.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../community/logic/community_bloc.dart';
import '../../logic/library_bloc.dart';

/// Currently Reading and Finished books.
class ReadingCompanionScreen extends StatefulWidget {
  final String bookId;
  const ReadingCompanionScreen({super.key, required this.bookId});

  @override
  State<ReadingCompanionScreen> createState() => _ReadingCompanionScreenState();
}

class _ReadingCompanionScreenState extends State<ReadingCompanionScreen> {
  final _noteSearchCtrl = TextEditingController();
  late final TextEditingController _pageCtrl;
  late final TextEditingController _totalPagesCtrl;
  int _draftPage = 0;
  int _draftTotal = 300;
  String _noteQuery = '';
  bool _syncedInitial = false;

  @override
  void initState() {
    super.initState();
    _pageCtrl = TextEditingController();
    _totalPagesCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _noteSearchCtrl.dispose();
    _pageCtrl.dispose();
    _totalPagesCtrl.dispose();
    super.dispose();
  }

  void _syncWithEntry(LibraryEntryModel entry) {
    if (_syncedInitial) return;
    _draftPage = entry.currentPage;
    _draftTotal = entry.totalPages;
    _pageCtrl.text = '$_draftPage';
    _totalPagesCtrl.text = '$_draftTotal';
    _syncedInitial = true;
  }

  void _setDraftPage(int page) {
    final clamped = page.clamp(0, _draftTotal);
    setState(() {
      _draftPage = clamped;
      _pageCtrl.text = '$clamped';
    });
  }

  void _saveProgress(LibraryEntryModel entry) {
    final parsedPage = int.tryParse(_pageCtrl.text.trim()) ?? _draftPage;
    final parsedTotal =
        int.tryParse(_totalPagesCtrl.text.trim()) ?? _draftTotal;
    final safeTotal = parsedTotal > 0 ? parsedTotal : entry.book.pages;
    final safePage = parsedPage.clamp(0, safeTotal);

    setState(() {
      _draftTotal = safeTotal;
      _draftPage = safePage;
      _pageCtrl.text = '$safePage';
      _totalPagesCtrl.text = '$safeTotal';
    });

    context.read<LibraryBloc>().add(
          LibraryProgressUpdated(
            bookId: entry.book.id,
            currentPage: safePage,
            customTotalPages: safeTotal,
          ),
        );
    MySnackBar.showSuccess(
      context,
      'Progress updated to page $safePage of $safeTotal!',
    );
  }

  /// Add note Edit note
  Future<void> _showNoteEditorSheet(
    BuildContext context,
    LibraryEntryModel entry, {
    ReadingNote? existingNote,
  }) async {
    final isEdit = existingNote != null;
    final noteTextCtrl = TextEditingController(text: existingNote?.text ?? '');
    final notePageCtrl = TextEditingController(
      text: existingNote?.pageNumber != null
          ? '${existingNote!.pageNumber}'
          : '$_draftPage',
    );
    final user = context.read<AuthBloc>().state.user;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEdit ? 'Edit Note' : 'Add a note',
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(
                        color: AppColors.honeyDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  HexAvatar(initials: user?.initials ?? 'BH', size: 38),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEdit
                              ? '${user?.fullName ?? ''} · You'
                              : (user?.fullName ?? ''),
                          style: Theme.of(ctx).textTheme.titleSmall,
                        ),
                        Text(
                          'Private note · ${entry.book.title}',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 96,
                    child: TextField(
                      controller: notePageCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Page #',
                        isDense: true,
                        contentPadding:
                            EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                decoration: BoxDecoration(
                  color: ctx.surfaceAltColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: TextField(
                  controller: noteTextCtrl,
                  maxLines: 5,
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText:
                        'Write a reflection, favorite quote, or thought...',
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: () => noteTextCtrl.clear(),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.honeyDark.withAlpha(140),
                    ),
                  ),
                  child: const Text(
                    '·  Clear text',
                    style: TextStyle(
                      color: AppColors.honeyDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              MyProgressButton(
                label: isEdit ? 'Save Changes' : 'Save Note',
                borderRadius: 14,
                onPressedAsync: () async {
                  final txt = noteTextCtrl.text.trim();
                  if (txt.isEmpty) {
                    MySnackBar.showError(ctx, 'Please enter note text.');
                    return;
                  }
                  final pg = int.tryParse(notePageCtrl.text.trim());
                  if (isEdit) {
                    context.read<LibraryBloc>().add(
                          LibraryNoteEdited(
                            bookId: entry.book.id,
                            noteId: existingNote.id,
                            pageNumber: pg,
                            text: txt,
                          ),
                        );
                  } else {
                    context.read<LibraryBloc>().add(
                          LibraryNoteAdded(
                            bookId: entry.book.id,
                            pageNumber: pg,
                            text: txt,
                          ),
                        );
                  }
                  Navigator.of(ctx).pop();
                  MySnackBar.showSuccess(
                    context,
                    isEdit ? 'Reading note updated.' : 'Reading note saved.',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Delete note confirmation guarded by [MyConfirmationDialog].
  Future<void> _confirmDeleteNote(
    BuildContext context,
    LibraryEntryModel entry,
    ReadingNote note,
  ) async {
    final confirmed = await MyConfirmationDialog.show(
      context,
      title: 'Delete note?',
      message:
          'This removes this private note from your reading journal. Your book and any shared posts stay unchanged.',
      highlightText: '${entry.book.title} · Private note',
      confirmLabel: 'Delete Note',
    );

    if (confirmed && context.mounted) {
      context.read<LibraryBloc>().add(
            LibraryNoteDeleted(bookId: entry.book.id, noteId: note.id),
          );
      MySnackBar.showSuccess(context, 'Note deleted.');
    }
  }

  void _shareNoteToCommunity(
    BuildContext context,
    LibraryEntryModel entry,
    ReadingNote note,
  ) {
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;
    final prefix = note.pageNumber != null ? '(Page ${note.pageNumber}) ' : '';
    context.read<CommunityBloc>().add(
          CommunityPostCreated(
            author: user,
            text: '$prefix${note.text}',
            taggedBookId: entry.book.id,
            taggedBookTitle: entry.book.title,
          ),
        );
    MySnackBar.showSuccess(context, 'Note shared to the Community feed!');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entry = context.select(
      (LibraryBloc b) => b.state.entryForBook(widget.bookId),
    );

    if (entry == null) {
      return Scaffold(
        appBar: const HiveAppBar(showBack: true, title: 'Reading Journal'),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('This book is not in your library yet.'),
                const SizedBox(height: 12),
                HiveButton(
                  label: 'Open book details',
                  isExpanded: false,
                  onPressed: () =>
                      context.push(AppRoutes.bookDetailsPath(widget.bookId)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    _syncWithEntry(entry);

    final pct = _draftTotal > 0
        ? ((_draftPage / _draftTotal).clamp(0.0, 1.0) * 100).round()
        : 0;
    final filteredNotes = entry.notes.where((n) {
      final q = _noteQuery.trim().toLowerCase();
      if (q.isEmpty) return true;
      return n.text.toLowerCase().contains(q) ||
          (n.pageNumber?.toString().contains(q) ?? false);
    }).toList();

    return Scaffold(
      appBar: HiveAppBar(
        showBack: true,
        title: localizedReadingShelf(l10n, entry.status),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
        children: [
          // Book summary card
          HiveCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BookCoverArt(
                      title: entry.book.title,
                      author: entry.book.author,
                      startColor: entry.book.coverStartColor,
                      endColor: entry.book.coverEndColor,
                      textColor: entry.book.coverTextColor,
                      width: 68,
                      height: 98,
                      borderRadius: 9,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            entry.book.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'by ${entry.book.author}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            entry.status == ReadingStatus.finished
                                ? l10n.bookFinishedDate(
                                    entry.finishedDateLabel ??
                                        l10n.bookCompleted,
                                  )
                                : (entry.chapterLabel ?? l10n.bookInProgress),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          if (entry.lastReadLabel != null)
                            Text(
                              localizedRelativeTime(l10n, entry.lastReadLabel!),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                HiveButton(
                  label: l10n.viewBookDetails,
                  leadingIcon: Icons.menu_book_outlined,
                  trailingIcon: Icons.arrow_forward_rounded,
                  variant: HiveButtonVariant.outlined,
                  height: 42,
                  borderRadius: 12,
                  onPressed: () => context.push(
                    AppRoutes.bookDetailsPath(entry.book.id),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          HiveCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.readingStatus,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                Row(
                  children: ReadingStatus.values.map((st) {
                    final active = entry.status == st;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: st == ReadingStatus.wantToRead ? 0 : 8,
                        ),
                        child: GestureDetector(
                          onTap: () {
                            context.read<LibraryBloc>().add(
                                  LibraryStatusUpdated(
                                    book: entry.book,
                                    status: st,
                                  ),
                                );
                            if (st == ReadingStatus.finished) {
                              _setDraftPage(_draftTotal);
                            } else if (st == ReadingStatus.reading &&
                                entry.status == ReadingStatus.finished) {
                              _setDraftPage(0);
                            }
                            MySnackBar.showSuccess(
                              context,
                              l10n.statusChanged(
                                localizedReadingStatus(l10n, st),
                              ),
                            );
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(
                              vertical: 10,
                              horizontal: 6,
                            ),
                            decoration: BoxDecoration(
                              color: active
                                  ? AppColors.honey
                                  : context.surfaceAltColor,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: active
                                    ? AppColors.honey
                                    : context.borderColor,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              localizedReadingStatus(l10n, st),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: active
                                    ? AppColors.espresso
                                    : context.textPrimary,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Editable Reading progress
          HiveCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l10n.readingCurrentPage,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      '$pct%',
                      style: const TextStyle(
                        color: AppColors.honeyDark,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    // Page stepper input
                    Container(
                      decoration: BoxDecoration(
                        color: context.surfaceAltColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.honey, width: 1.4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.remove_rounded, size: 18),
                            onPressed: () => _setDraftPage(_draftPage - 1),
                          ),
                          SizedBox(
                            width: 56,
                            child: TextField(
                              controller: _pageCtrl,
                              textAlign: TextAlign.center,
                              keyboardType: TextInputType.number,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w800),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: (v) {
                                final p = int.tryParse(v);
                                if (p != null) {
                                  setState(() =>
                                      _draftPage = p.clamp(0, _draftTotal));
                                }
                              },
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.add_rounded, size: 18),
                            onPressed: () => _setDraftPage(_draftPage + 1),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              Text(l10n.readingOutOf,
                                  style:
                                      Theme.of(context).textTheme.bodyMedium),
                              SizedBox(
                                width: 58,
                                child: TextField(
                                  controller: _totalPagesCtrl,
                                  keyboardType: TextInputType.number,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.titleSmall,
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 6,
                                    ),
                                  ),
                                  onChanged: (v) {
                                    final t = int.tryParse(v);
                                    if (t != null && t > 0) {
                                      setState(() {
                                        _draftTotal = t;
                                        if (_draftPage > t) {
                                          _draftPage = t;
                                          _pageCtrl.text = '$t';
                                        }
                                      });
                                    }
                                  },
                                ),
                              ),
                              Text(l10n.readingPages,
                                  style:
                                      Theme.of(context).textTheme.bodyMedium),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.readingPageHint,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                MyProgressButton(
                  label: l10n.updateProgress,
                  leadingIcon: Icons.check_rounded,
                  variant: HiveButtonVariant.secondary,
                  borderRadius: 12,
                  height: 46,
                  onPressedAsync: () async => _saveProgress(entry),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // My notes
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.myNotes,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontFamily: 'Georgia',
                          ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Icon(Icons.lock_outline_rounded,
                            size: 13, color: context.textSecondary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${entry.notes.length} personal ${entry.notes.length == 1 ? 'note' : 'notes'} · Only you can see these',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              InkWell(
                onTap: () => _showNoteEditorSheet(context, entry),
                borderRadius: BorderRadius.circular(99),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.honeySoft,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: AppColors.honey),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add_rounded,
                          size: 16, color: AppColors.espresso),
                      SizedBox(width: 4),
                      Text(
                        'Add note',
                        style: TextStyle(
                          color: AppColors.espresso,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (entry.notes.length > 1) ...[
            HiveSearchBar(
              controller: _noteSearchCtrl,
              hint: 'Search inside your notes...',
              onChanged: (v) => setState(() => _noteQuery = v),
            ),
            const SizedBox(height: 12),
          ],

          if (filteredNotes.isEmpty)
            HiveCard(
              child: Text(
                entry.notes.isEmpty
                    ? 'No notes yet. Tap "+ Add note" to save a quote or reading reflection.'
                    : 'No notes match "$_noteQuery".',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            ...filteredNotes.map(
              (note) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: HiveCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.bookmark_outline_rounded,
                              size: 16, color: AppColors.honeyDark),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              note.pageNumber != null
                                  ? 'Page ${note.pageNumber}'
                                  : 'General note',
                              style: const TextStyle(
                                color: AppColors.honeyDark,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: context.borderColor),
                            ),
                            onSelected: (val) {
                              if (val == 'edit') {
                                _showNoteEditorSheet(
                                  context,
                                  entry,
                                  existingNote: note,
                                );
                              } else if (val == 'share') {
                                _shareNoteToCommunity(context, entry, note);
                              } else if (val == 'delete') {
                                _confirmDeleteNote(context, entry, note);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'share',
                                child: Text('Share to Community'),
                              ),
                              PopupMenuDivider(),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text(
                                  'Delete',
                                  style: TextStyle(
                                    color: AppColors.danger,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                            child: Icon(
                              Icons.more_horiz_rounded,
                              color: context.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        note.text,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        localizedRelativeTime(l10n, note.dateLabel),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
