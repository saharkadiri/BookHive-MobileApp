import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/library_bloc.dart';
import '../widgets/note_card.dart';

/// Every note in one place, with search and a filter by book.
class MyNotesScreen extends StatefulWidget {
  const MyNotesScreen({super.key});

  @override
  State<MyNotesScreen> createState() => _MyNotesScreenState();
}

class _MyNotesScreenState extends State<MyNotesScreen> {
  final _searchCtrl = TextEditingController();
  String? _bookId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final withNotes = context
        .watch<LibraryBloc>()
        .state
        .entries
        .where((entry) => entry.notes.isNotEmpty)
        .toList();
    final query = _searchCtrl.text.trim().toLowerCase();
    final notes = [
      for (final entry in withNotes)
        if (_bookId == null || _bookId == entry.book.id)
          for (final note in entry.notes)
            if (query.isEmpty ||
                note.text.toLowerCase().contains(query) ||
                entry.book.title.toLowerCase().contains(query))
              (book: entry.book, note: note),
    ]..sort((a, b) => b.note.createdAt.compareTo(a.note.createdAt));

    return Scaffold(
      appBar: HiveAppBar(showBack: true, title: l10n.myNotes),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          HiveSearchBar(
            controller: _searchCtrl,
            hint: l10n.searchNotesHint,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          if (withNotes.length > 1)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 8,
                children: [
                  HiveChip(
                    label: l10n.allBooks,
                    isSelected: _bookId == null,
                    onTap: () => setState(() => _bookId = null),
                  ),
                  for (final entry in withNotes)
                    HiveChip(
                      label: entry.book.title,
                      isSelected: _bookId == entry.book.id,
                      onTap: () => setState(() => _bookId = entry.book.id),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 14),
          if (notes.isEmpty)
            HiveEmptyState(
              title: l10n.noNotesTitle,
              subtitle: withNotes.isEmpty ? l10n.noNotesYet : l10n.noNotesFound,
            ),
          for (final item in notes)
            NoteCard(
              key: ValueKey(item.note.id),
              book: item.book,
              note: item.note,
              showBook: true,
            ),
        ],
      ),
    );
  }
}
