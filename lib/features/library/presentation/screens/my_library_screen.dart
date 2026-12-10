import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/library_bloc.dart';
import '../widgets/library_book_card.dart';

///  My Library.
class MyLibraryScreen extends StatefulWidget {
  const MyLibraryScreen({super.key});

  @override
  State<MyLibraryScreen> createState() => _MyLibraryScreenState();
}

class _MyLibraryScreenState extends State<MyLibraryScreen> {
  String _selectedTab = 'Overview'; // Overview, Reading, Finished, Want

  void _openEntry(BuildContext context, LibraryEntryModel entry) {
    if (entry.status == ReadingStatus.reading ||
        entry.status == ReadingStatus.finished) {
      context.push(AppRoutes.readingCompanionPath(entry.book.id));
    } else {
      context.push(AppRoutes.bookDetailsPath(entry.book.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: HiveAppBar(showBack: true, title: l10n.myLibraryTitle),
      body: BlocBuilder<LibraryBloc, LibraryState>(
        builder: (context, state) {
          final reading = state.reading;
          final finished = state.finished;
          final want = state.wantToRead;

          final showReading =
              _selectedTab == 'Overview' || _selectedTab == 'Reading';
          final showFinished =
              _selectedTab == 'Overview' || _selectedTab == 'Finished';
          final showWant =
              _selectedTab == 'Overview' || _selectedTab == 'Want';
          final isOverview = _selectedTab == 'Overview';

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              Text(
                l10n.myLibrarySubtitle,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ('Overview', 'Overview'),
                    ('Reading', 'Reading · ${reading.length}'),
                    ('Finished', 'Finished · ${finished.length}'),
                    ('Want', 'Want · ${want.length}'),
                  ].map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: HiveChip(
                        label: item.$2,
                        isSelected: _selectedTab == item.$1,
                        onTap: () => setState(() => _selectedTab = item.$1),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),

              //  Currently Reading
              if (showReading) ...[
                HiveSectionHeader(
                  eyebrow: 'Between the pages',
                  title: l10n.currentlyReading,
                  actionLabel: l10n.seeAll,
                  onActionTap: () => context.push(
                    AppRoutes.libraryShelfPath(ReadingStatus.reading),
                  ),
                ),
                const SizedBox(height: 10),
                if (reading.isEmpty)
                  HiveCard(
                    child: Text(
                      'No books in progress yet. Tap "I am reading" on any book.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                else
                  ...(isOverview ? reading.take(2) : reading).map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: LibraryBookCard(
                        entry: entry,
                        onTap: () => _openEntry(context, entry),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
              ],

              //  Finished Reading
              if (showFinished) ...[
                HiveSectionHeader(
                  eyebrow: 'Stories lived',
                  title: l10n.finishedReading,
                  actionLabel: l10n.seeAll,
                  onActionTap: () => context.push(
                    AppRoutes.libraryShelfPath(ReadingStatus.finished),
                  ),
                ),
                const SizedBox(height: 10),
                if (finished.isEmpty)
                  HiveCard(
                    child: Text(
                      'Finished books will show up here.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                else
                  ...(isOverview ? finished.take(2) : finished).map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: LibraryBookCard(
                        entry: entry,
                        onTap: () => _openEntry(context, entry),
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
              ],

              // Want to Read
              if (showWant) ...[
                HiveSectionHeader(
                  eyebrow: 'To be discovered',
                  title: l10n.wantToRead,
                  actionLabel: l10n.seeAll,
                  onActionTap: () => context.push(
                    AppRoutes.libraryShelfPath(ReadingStatus.wantToRead),
                  ),
                ),
                const SizedBox(height: 10),
                if (want.isEmpty)
                  HiveCard(
                    child: Text(
                      'Save books for later from Discover or Book Details.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  )
                else
                  ...(isOverview ? want.take(2) : want).map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: LibraryBookCard(
                        entry: entry,
                        onTap: () => _openEntry(context, entry),
                      ),
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
