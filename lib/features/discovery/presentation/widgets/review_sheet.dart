import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/progress_button.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../core/widgets/star_rating_bar.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../logic/book_catalog_bloc.dart';

/// Rate a book and write or edit the comment about it.
Future<void> showReviewSheet(BuildContext context, BookModel book) =>
    showHiveSheet<void>(
      context,
      builder: (_) => _ReviewSheet(book: book, isFinishing: false),
    );

/// Moves the book to the Read shelf and asks for stars and a comment, which
/// are both optional.
Future<void> showFinishBookSheet(BuildContext context, BookModel book) =>
    showHiveSheet<void>(
      context,
      builder: (_) => _ReviewSheet(book: book, isFinishing: true),
    );

class _ReviewSheet extends StatefulWidget {
  final BookModel book;
  final bool isFinishing;
  const _ReviewSheet({required this.book, required this.isFinishing});

  @override
  State<_ReviewSheet> createState() => _ReviewSheetState();
}

class _ReviewSheetState extends State<_ReviewSheet> {
  final _commentCtrl = TextEditingController();
  int _rating = 0;

  @override
  void initState() {
    super.initState();
    // Books on the shelf do not carry their reviews; the catalogue does.
    final book =
        context.read<BookCatalogBloc>().state.findById(widget.book.id) ??
            widget.book;
    final userId = context.read<AuthBloc>().state.user?.id;
    _rating = book.userRating ?? 0;
    for (final review in book.reviews) {
      if (review.authorId == userId) _commentCtrl.text = review.comment;
    }
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;
    if (_rating == 0 &&
        (!widget.isFinishing || _commentCtrl.text.trim().isNotEmpty)) {
      MySnackBar.showError(context, l10n.chooseStarsFirst);
      return;
    }
    final library = context.read<LibraryBloc>();
    final catalog = context.read<BookCatalogBloc>();

    if (widget.isFinishing &&
        library.state.statusForBook(widget.book.id) != ReadingStatus.finished) {
      final moved = await addAndWait(
        library,
        LibraryStatusUpdated(
          book: widget.book,
          status: ReadingStatus.finished,
        ),
        resultOf: (state) => state.lastResult,
      );
      if (!moved.success) {
        if (mounted) MySnackBar.showError(context, moved.message);
        return;
      }
    }
    if (_rating > 0) {
      final reviewed = await addAndWait(
        catalog,
        BookCommentAdded(
          bookId: widget.book.id,
          author: user,
          rating: _rating,
          comment: _commentCtrl.text,
        ),
        resultOf: (state) => state.lastResult,
      );
      library.add(const LibraryLoadRequested());
      if (!reviewed.success) {
        if (mounted) MySnackBar.showError(context, reviewed.message);
        return;
      }
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    MySnackBar.showSuccess(
      context,
      widget.isFinishing ? l10n.bookFinishedMessage : l10n.reviewPosted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HiveSheetHeader(
          title:
              widget.isFinishing ? l10n.finishBookTitle : l10n.rateAndComment,
        ),
        Text(widget.book.title, style: text.titleSmall),
        if (widget.isFinishing) ...[
          const SizedBox(height: 6),
          Text(l10n.finishBookHelp, style: text.bodySmall),
        ],
        const SizedBox(height: 12),
        InteractiveStarRating(
          currentRating: _rating,
          onRated: (value) => setState(() => _rating = value),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _commentCtrl,
          maxLines: 4,
          decoration: InputDecoration(hintText: l10n.reviewHint),
        ),
        const SizedBox(height: 16),
        MyProgressButton(
          label: widget.isFinishing ? l10n.markAsFinished : l10n.postReview,
          borderRadius: 14,
          onPressedAsync: _save,
        ),
      ],
    );
  }
}
