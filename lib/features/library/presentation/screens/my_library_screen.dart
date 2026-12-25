import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/library_bloc.dart';
import '../widgets/library_actions.dart';
import '../widgets/library_book_card.dart';

class MyLibraryScreen extends StatefulWidget {
  const MyLibraryScreen({super.key});

  @override
  State<MyLibraryScreen> createState() => _MyLibraryScreenState();
}

class _MyLibraryScreenState extends State<MyLibraryScreen> {
  /// Null is the overview.
  ReadingStatus? _tab;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final library = context.watch<LibraryBloc>().state;
    final notesCount =
        library.entries.fold<int>(0, (sum, entry) => sum + entry.notes.length);

    final tabs = <(ReadingStatus?, String)>[
      (null, l10n.overviewTab),
      (ReadingStatus.reading, l10n.readingTabCount(library.reading.length)),
      (ReadingStatus.finished, l10n.finishedTabCount(library.finished.length)),
      (ReadingStatus.wantToRead, l10n.wantTabCount(library.wantToRead.length)),
    ];

    return Scaffold(
      appBar: HiveAppBar(showBack: true, title: l10n.myLibraryTitle),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Text(l10n.myLibrarySubtitle, style: text.bodySmall),
              ),
              TextButton.icon(
                onPressed: () => context.push(AppRoutes.myNotes),
                icon: const Icon(Icons.sticky_note_2_outlined, size: 18),
                label: Text(l10n.notesCount(notesCount)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final (value, label) in tabs)
                  HiveChip(
                    label: label,
                    isSelected: _tab == value,
                    onTap: () => setState(() => _tab = value),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          for (final shelf in ReadingStatus.values)
            if (_tab == null || _tab == shelf)
              ..._shelf(context, shelf, library.byStatus(shelf)),
        ],
      ),
    );
  }

  List<Widget> _shelf(
    BuildContext context,
    ReadingStatus shelf,
    List<LibraryEntryModel> entries,
  ) {
    final l10n = AppLocalizations.of(context);
    final (eyebrow, title, empty) = switch (shelf) {
      ReadingStatus.reading => (
          l10n.readingEyebrow,
          l10n.currentlyReading,
          l10n.noBooksInProgress
        ),
      ReadingStatus.finished => (
          l10n.finishedEyebrow,
          l10n.finishedReading,
          l10n.noFinishedYet
        ),
      ReadingStatus.wantToRead => (
          l10n.wantEyebrow,
          l10n.wantToRead,
          l10n.noSavedYet
        ),
    };
    return [
      _header(
        eyebrow: eyebrow,
        title: title,
        onSeeAll: () => context.push(AppRoutes.libraryShelfPath(shelf)),
      ),
      if (entries.isEmpty) _emptyCard(empty),
      for (final entry in _tab == null ? entries.take(2) : entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: LibraryBookCard(entry: entry),
        ),
      _addButton(() => addBookToShelf(context, shelf)),
      const SizedBox(height: 22),
    ];
  }

  Widget _header({
    required String eyebrow,
    required String title,
    required VoidCallback onSeeAll,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: HiveSectionHeader(
          eyebrow: eyebrow,
          title: title,
          fontFamily: AppFonts.serif,
          actionLabel: AppLocalizations.of(context).seeAll,
          onActionTap: onSeeAll,
        ),
      );

  Widget _emptyCard(String message) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: HiveCard(
          child: Text(message, style: Theme.of(context).textTheme.bodySmall),
        ),
      );

  Widget _addButton(VoidCallback onPressed) => HiveButton(
        label: AppLocalizations.of(context).addBook,
        leadingIcon: Icons.add_rounded,
        variant: HiveButtonVariant.outlined,
        height: 44,
        borderRadius: 14,
        onPressed: onPressed,
      );
}
