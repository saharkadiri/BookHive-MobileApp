import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/reading_status_localization.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/widgets/book_picker_sheet.dart';
import '../../../../core/widgets/confirmation_dialog.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../discovery/presentation/widgets/review_sheet.dart';
import '../../logic/library_bloc.dart';

/// Runs a library change. Returns whether it worked, and shows the reason
/// when it did not.
Future<bool> runLibraryAction(
  BuildContext context,
  LibraryEvent event, {
  String? success,
}) async {
  // The card that asked may be gone afterwards; the navigator stays.
  context = Navigator.of(context).context;
  final result = await addAndWait(
    context.read<LibraryBloc>(),
    event,
    resultOf: (state) => state.lastResult,
  );
  if (!context.mounted) return result.success;
  if (!result.success) {
    MySnackBar.showError(context, result.message);
  } else if (success != null) {
    MySnackBar.showSuccess(context, success);
  }
  return result.success;
}

/// Picks a book and puts it on [shelf].
Future<void> addBookToShelf(BuildContext context, ReadingStatus shelf) async {
  final l10n = AppLocalizations.of(context);
  final shelfName = localizedReadingShelf(l10n, shelf);
  final book = await showBookPicker(context, title: l10n.addBookTo(shelfName));
  if (book == null || !context.mounted) return;
  if (shelf == ReadingStatus.finished) {
    await showFinishBookSheet(context, book);
    return;
  }
  await runLibraryAction(
    context,
    LibraryStatusUpdated(book: book, status: shelf),
    success: l10n.addedToShelf(shelfName),
  );
}

/// Asks first. Returns true when the book was removed.
Future<bool> confirmRemoveBook(BuildContext context, BookModel book) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await MyConfirmationDialog.show(
    context,
    title: l10n.removeBookQuestion,
    message: l10n.removeBookWarning,
    highlightText: book.title,
    confirmLabel: l10n.removeLabel,
  );
  if (!confirmed || !context.mounted) return false;
  return runLibraryAction(
    context,
    LibraryBookRemoved(book.id),
    success: l10n.bookRemoved,
  );
}

/// Copies every note of a book as text, ordered by page.
Future<void> copyNotes(BuildContext context, LibraryEntryModel entry) async {
  final l10n = AppLocalizations.of(context);
  final notes = [...entry.notes]
    ..sort((a, b) => (a.pageNumber ?? 0).compareTo(b.pageNumber ?? 0));
  final text = [
    '${entry.book.title} – ${entry.book.author}',
    for (final note in notes)
      '${[
        if (note.pageNumber != null) l10n.pageLabel(note.pageNumber!),
        fullDate(context, note.createdAt),
      ].join(' · ')}\n${note.text}',
  ].join('\n\n');
  await Clipboard.setData(ClipboardData(text: text));
  if (context.mounted) MySnackBar.showSuccess(context, l10n.notesCopied);
}
