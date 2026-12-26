import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/discovery/data/book_repository.dart';
import '../../features/discovery/data/open_library_service.dart';
import '../../features/discovery/logic/book_catalog_bloc.dart';
import '../../l10n/app_localizations.dart';
import '../constants/app_constants.dart';
import '../localization/genre_localization.dart';
import '../models/book_model.dart';
import '../theme/app_theme.dart';
import '../utils/bloc_result.dart';
import '../utils/validators.dart';
import 'book_cover_art.dart';
import 'hive_button.dart';
import 'hive_sheet.dart';
import 'hive_text_field.dart';
import 'page_count_field.dart';
import 'progress_button.dart';
import 'snack_bar.dart';

Future<BookModel?> showBookPicker(
  BuildContext context, {
  required String title,
}) =>
    showHiveSheet<BookModel>(
      context,
      builder: (_) => _BookPicker(title: title),
    );

class _BookPicker extends StatefulWidget {
  final String title;
  const _BookPicker({required this.title});

  @override
  State<_BookPicker> createState() => _BookPickerState();
}

class _BookPickerState extends State<_BookPicker> {
  final _openLibrary = OpenLibraryService();
  final _queryCtrl = TextEditingController();
  List<NewBook>? _found;
  bool _isBusy = false;
  NewBook? _typed;

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchOnline() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _isBusy = true);
    try {
      final found = await _openLibrary.search(_queryCtrl.text);
      if (mounted) setState(() => _found = found);
    } catch (_) {
      if (mounted) MySnackBar.showError(context, l10n.openLibraryFailed);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  Future<void> _add(NewBook book) async {
    if (_isBusy) return;
    if (!isValidPageCount(book.pages)) {
      setState(() => _typed = book);
      return;
    }
    setState(() => _isBusy = true);
    final result = await addAndWait(
      context.read<BookCatalogBloc>(),
      BookAddRequested(book),
      resultOf: (state) => state.lastResult,
    );
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (result.success && result.data != null) {
      Navigator.of(context).pop(result.data);
    } else {
      MySnackBar.showError(context, result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_typed case final book?) {
      return _NewBookForm(initial: book, onSubmit: _add);
    }

    final query = _queryCtrl.text.trim().toLowerCase();
    final books = context
        .watch<BookCatalogBloc>()
        .state
        .books
        .where((book) =>
            query.isEmpty ||
            book.title.toLowerCase().contains(query) ||
            book.author.toLowerCase().contains(query) ||
            (query.length >= 4 && book.isbn.contains(query)))
        .take(30)
        .toList();
    final found = _found;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HiveSheetHeader(title: widget.title),
        const SizedBox(height: 8),
        HiveSearchBar(
          controller: _queryCtrl,
          hint: l10n.searchBooksHint,
          onChanged: (_) => setState(() => _found = null),
        ),
        const SizedBox(height: 8),
        if (_isBusy) const LinearProgressIndicator(minHeight: 2),
        if (found == null) ...[
          for (final book in books)
            _tile(
              cover: BookCoverArt.book(
                book,
                width: 38,
                height: 56,
              ),
              title: book.title,
              subtitle: book.author,
              onTap: () => Navigator.of(context).pop(book),
            ),
          if (books.isEmpty) _message(l10n.pickerNothingInCatalogue),
          const SizedBox(height: 12),
          if (query.length >= 3) ...[
            HiveButton(
              label: l10n.searchOpenLibrary,
              leadingIcon: Icons.travel_explore_rounded,
              variant: HiveButtonVariant.outlined,
              borderRadius: 14,
              isLoading: _isBusy,
              onPressed: _searchOnline,
            ),
            const SizedBox(height: 10),
          ],
        ] else ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              l10n.openLibraryResults,
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          for (final book in found)
            _tile(
              cover: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: book.coverUrl == null
                    ? const SizedBox(
                        width: 38,
                        height: 56,
                        child: Icon(Icons.menu_book_outlined),
                      )
                    : Image.network(
                        book.coverUrl!,
                        width: 38,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const SizedBox(
                          width: 38,
                          height: 56,
                          child: Icon(Icons.menu_book_outlined),
                        ),
                      ),
              ),
              title: book.title,
              subtitle: [
                book.author,
                if (book.year != null) '${book.year}',
              ].join(' · '),
              onTap: () => _add(book),
            ),
          if (found.isEmpty) _message(l10n.openLibraryNothing),
          const SizedBox(height: 12),
        ],
        HiveButton(
          label: l10n.typeBookDetails,
          leadingIcon: Icons.edit_outlined,
          variant: HiveButtonVariant.outlined,
          borderRadius: 14,
          onPressed: _isBusy
              ? null
              : () => setState(
                    () => _typed = NewBook(
                      title: _queryCtrl.text.trim(),
                      author: '',
                    ),
                  ),
        ),
      ],
    );
  }

  Widget _message(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Text(text, style: Theme.of(context).textTheme.bodySmall),
      );

  Widget _tile({
    required Widget cover,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: cover,
        title: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing:
            Icon(Icons.add_circle_outline_rounded, color: context.accentText),
        onTap: onTap,
      );
}

class _NewBookForm extends StatefulWidget {
  final NewBook initial;
  final Future<void> Function(NewBook book) onSubmit;
  const _NewBookForm({required this.initial, required this.onSubmit});

  @override
  State<_NewBookForm> createState() => _NewBookFormState();
}

class _NewBookFormState extends State<_NewBookForm> {
  final _formKey = GlobalKey<FormState>();
  late final _titleCtrl = TextEditingController(text: widget.initial.title);
  late final _authorCtrl = TextEditingController(text: widget.initial.author);
  final _pagesCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  late String _genre = widget.initial.genre.isEmpty
      ? AppGenres.bookCategories.first
      : widget.initial.genre;
  late String _language = widget.initial.language.isEmpty
      ? AppGenres.bookLanguages.first
      : widget.initial.language;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _authorCtrl.dispose();
    _pagesCtrl.dispose();
    _descriptionCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await widget.onSubmit(
      NewBook(
        title: _titleCtrl.text,
        author: _authorCtrl.text,
        description: _descriptionCtrl.text,
        genre: _genre,
        language: _language,
        pages: int.parse(_pagesCtrl.text.trim()),
        year: widget.initial.year,
        isbn: widget.initial.isbn,
        coverUrl: widget.initial.coverUrl,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? required(String? value) =>
        (value?.trim().isEmpty ?? true) ? l10n.requiredField : null;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HiveSheetHeader(title: l10n.newBookTitle),
          if (widget.initial.author.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              l10n.addMissingPages,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 8),
          HiveTextField(
            label: l10n.bookTitleLabel,
            hint: 'Honey & Spice',
            controller: _titleCtrl,
            isRequired: true,
            validator: required,
          ),
          const SizedBox(height: 12),
          HiveTextField(
            label: l10n.authorLabel,
            hint: 'Bolu Babalola',
            controller: _authorCtrl,
            isRequired: true,
            validator: required,
          ),
          const SizedBox(height: 12),
          PageCountField(controller: _pagesCtrl),
          const SizedBox(height: 12),
          HiveTextField(
            label: l10n.descriptionLabel,
            hint: l10n.newBookDescriptionHint,
            controller: _descriptionCtrl,
            maxLines: 3,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            style: Theme.of(context).textTheme.bodyLarge,
            initialValue: _genre,
            decoration: InputDecoration(labelText: l10n.filterCategoryGenre),
            items: [
              for (final genre in AppGenres.bookCategories)
                DropdownMenuItem(
                  value: genre,
                  child: Text(localizedGenre(l10n, genre)),
                ),
            ],
            onChanged: (value) => setState(() => _genre = value ?? _genre),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            style: Theme.of(context).textTheme.bodyLarge,
            initialValue: _language,
            decoration: InputDecoration(labelText: l10n.bookLanguageLabel),
            items: [
              for (final language in AppGenres.bookLanguages)
                DropdownMenuItem(
                  value: language,
                  child: Text(localizedLanguage(l10n, language)),
                ),
            ],
            onChanged: (value) =>
                setState(() => _language = value ?? _language),
          ),
          const SizedBox(height: 18),
          MyProgressButton(
            label: l10n.addToCatalogue,
            borderRadius: 14,
            onPressedAsync: _submit,
          ),
        ],
      ),
    );
  }
}
