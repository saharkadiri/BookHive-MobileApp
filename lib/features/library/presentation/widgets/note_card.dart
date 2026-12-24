import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../community/logic/community_bloc.dart';
import '../../logic/library_bloc.dart';
import 'library_actions.dart';

enum _NoteAction { edit, share, makePrivate, post, delete }

class NoteCard extends StatelessWidget {
  final BookModel book;
  final ReadingNote note;

  /// Names the book on the page that lists notes of every book.
  final bool showBook;

  const NoteCard({
    super.key,
    required this.book,
    required this.note,
    this.showBook = false,
  });

  Future<void> _run(BuildContext context, _NoteAction action) async {
    final l10n = AppLocalizations.of(context);
    switch (action) {
      case _NoteAction.edit:
        await showNoteEditor(context, book: book, note: note);
      case _NoteAction.share:
      case _NoteAction.makePrivate:
        final isShared = action == _NoteAction.share;
        await runLibraryAction(
          context,
          LibraryNoteSharingChanged(
            bookId: book.id,
            noteId: note.id,
            isShared: isShared,
          ),
          success: isShared ? l10n.noteShared : l10n.notePrivateAgain,
        );
      case _NoteAction.post:
        final page = note.pageNumber;
        final result = await addAndWait(
          context.read<CommunityBloc>(),
          CommunityPostCreated(
            text: page == null
                ? note.text
                : '${note.text}\n(${l10n.pageLabel(page)})',
            taggedBookId: book.id,
          ),
          resultOf: (state) => state.lastResult,
        );
        if (!context.mounted) return;
        if (result.success) {
          MySnackBar.showSuccess(context, l10n.postPublished);
        } else {
          MySnackBar.showError(context, result.message);
        }
      case _NoteAction.delete:
        final confirmed = await MyConfirmationDialog.show(
          context,
          title: l10n.deleteNoteQuestion,
          message: l10n.deleteNoteWarning,
          highlightText:
              '${book.title} · ${note.isPrivate ? l10n.privateNote : l10n.sharedLabel}',
          confirmLabel: l10n.deleteNote,
        );
        if (!confirmed || !context.mounted) return;
        await runLibraryAction(
          context,
          LibraryNoteDeleted(bookId: book.id, noteId: note.id),
          success: l10n.noteDeleted,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    PopupMenuItem<_NoteAction> item(_NoteAction action, String label) =>
        PopupMenuItem(value: action, child: Text(label));

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: HiveCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.bookmark_outline_rounded,
                    size: 16, color: context.accentText),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    [
                      if (showBook) book.title,
                      note.pageNumber == null
                          ? l10n.generalNote
                          : l10n.pageLabel(note.pageNumber!),
                    ].join(' · '),
                    style: text.titleSmall?.copyWith(
                      color: context.accentText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                PopupMenuButton<_NoteAction>(
                  tooltip: l10n.noteOptions,
                  onSelected: (action) => _run(context, action),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: context.borderColor),
                  ),
                  itemBuilder: (_) => [
                    item(_NoteAction.edit, l10n.editLabel),
                    if (note.isPrivate)
                      item(_NoteAction.share, l10n.shareOnBookPage)
                    else
                      item(_NoteAction.makePrivate, l10n.makePrivate),
                    item(_NoteAction.post, l10n.shareToCommunity),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: _NoteAction.delete,
                      child: Text(
                        l10n.deleteLabel,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  icon: Icon(Icons.more_horiz_rounded,
                      color: context.textSecondary),
                ),
              ],
            ),
            Text(note.text, style: text.bodyMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  note.isPrivate
                      ? Icons.lock_outline_rounded
                      : Icons.public_rounded,
                  size: 13,
                  color: context.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  [
                    note.isPrivate ? l10n.privateLabel : l10n.sharedLabel,
                    relativeDate(context, note.createdAt),
                  ].join(' · '),
                  style: text.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showNoteEditor(
  BuildContext context, {
  required BookModel book,
  ReadingNote? note,
  int? suggestedPage,
}) =>
    showHiveSheet<void>(
      context,
      builder: (_) =>
          _NoteEditor(book: book, note: note, suggestedPage: suggestedPage),
    );

class _NoteEditor extends StatefulWidget {
  final BookModel book;
  final ReadingNote? note;
  final int? suggestedPage;
  const _NoteEditor({required this.book, this.note, this.suggestedPage});

  @override
  State<_NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<_NoteEditor> {
  late final _textCtrl = TextEditingController(text: widget.note?.text ?? '');
  late final _pageCtrl = TextEditingController(
    text:
        '${(widget.note == null ? widget.suggestedPage : widget.note!.pageNumber) ?? ''}',
  );

  @override
  void dispose() {
    _textCtrl.dispose();
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final text = _textCtrl.text.trim();
    if (text.isEmpty) {
      MySnackBar.showError(context, l10n.noteIsEmpty);
      return;
    }
    final page = int.tryParse(_pageCtrl.text.trim());
    final note = widget.note;
    final saved = await runLibraryAction(
      context,
      note == null
          ? LibraryNoteAdded(
              bookId: widget.book.id, pageNumber: page, text: text)
          : LibraryNoteEdited(
              bookId: widget.book.id,
              noteId: note.id,
              pageNumber: page,
              text: text,
            ),
      success: note == null ? l10n.noteSaved : l10n.noteUpdated,
    );
    if (saved && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final user = context.select((AuthBloc bloc) => bloc.state.user);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HiveSheetHeader(
          title: widget.note == null ? l10n.addNoteTitle : l10n.editNoteTitle,
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            HexAvatar(
              initials: user?.initials ?? 'BH',
              size: 38,
              imageUrl: user?.avatarUrl,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user?.fullName ?? '', style: text.titleSmall),
                  Text(
                    '${widget.note?.isPrivate ?? true ? l10n.privateNote : l10n.sharedLabel} · ${widget.book.title}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            SizedBox(
              width: 92,
              child: TextField(
                controller: _pageCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: l10n.pageShort,
                  isDense: true,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _textCtrl,
          autofocus: true,
          minLines: 5,
          maxLines: 8,
          decoration: InputDecoration(
            hintText: l10n.noteHint,
            fillColor: context.surfaceAltColor,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _textCtrl.clear,
            icon: const Icon(Icons.backspace_outlined, size: 17),
            label: Text(l10n.clearText),
          ),
        ),
        const SizedBox(height: 14),
        MyProgressButton(
          label: widget.note == null ? l10n.saveNote : l10n.postSaveChanges,
          borderRadius: 14,
          onPressedAsync: _save,
        ),
      ],
    );
  }
}
