import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cards.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../core/widgets/sort_menu.dart';
import '../../../../l10n/app_localizations.dart';
import '../../logic/book_catalog_bloc.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _searchCtrl = TextEditingController();
  int _activeTab = 0; // 0 = Books, 1 = Readers
  String _readerSort = 'All';

  void _clearSearch() {
    _searchCtrl.clear();
    context.read<BookCatalogBloc>()
      ..add(const DiscoverQueryChanged(''))
      ..add(const DiscoverFiltersReset());
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Widget _emptyList(Widget child) => SingleChildScrollView(child: child);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: const HiveAppBar(),
      body: BlocBuilder<BookCatalogBloc, BookCatalogState>(
        builder: (context, state) {
          final books = state.discoverResults;
          final q = state.searchQuery.trim().toLowerCase();
          final readers = state.readers.where((r) {
            if (q.isEmpty) return true;
            return r.fullName.toLowerCase().contains(q) ||
                r.username.toLowerCase().contains(q);
          }).toList();
          switch (_readerSort) {
            case 'Name':
              readers.sort((a, b) => a.fullName.compareTo(b.fullName));
            case 'Books read':
              readers.sort((a, b) => b.booksRead.compareTo(a.booksRead));
            case 'Rate':
              readers.sort((a, b) => b.sellerRating.compareTo(a.sellerRating));
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.discoverTitle,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.discoverSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 14),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        HiveSearchBar(
                          controller: _searchCtrl,
                          hint: _activeTab == 0
                              ? l10n.searchBooksHint
                              : l10n.searchReadersHint,
                          onChanged: (v) => context
                              .read<BookCatalogBloc>()
                              .add(DiscoverQueryChanged(v)),
                          // The filters are about books.
                          onFilterTap: _activeTab == 0
                              ? () => context.push(AppRoutes.discoverFilters)
                              : null,
                        ),
                        if (_activeTab == 0 && state.activeFilterCount > 0)
                          Positioned(
                            right: 2,
                            top: -4,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.honey,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: AppColors.espresso,
                                  width: 1.2,
                                ),
                              ),
                              child: Text(
                                '${state.activeFilterCount}',
                                style: const TextStyle(
                                  color: AppColors.espresso,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    HiveSegmentedToggle(
                      options: [
                        (l10n.booksTab, Icons.menu_book_outlined),
                        (l10n.readersTab, Icons.people_outline_rounded),
                      ],
                      selectedIndex: _activeTab,
                      onChanged: (i) => setState(() => _activeTab = i),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _activeTab == 0
                                ? l10n.trendingNearYou
                                : l10n.suggestedReaders,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        SortMenu(
                          value: _activeTab == 0 ? state.sortBy : _readerSort,
                          options: _activeTab == 0
                              ? {
                                  'All': l10n.sortAll,
                                  'Date': l10n.sortDate,
                                  'Name': l10n.sortName,
                                  'Rate': l10n.sortRate,
                                  'Price': l10n.sortPrice,
                                }
                              : {
                                  'All': l10n.sortAll,
                                  'Name': l10n.sortName,
                                  'Books read': l10n.booksRead,
                                  'Rate': l10n.sortRate,
                                },
                          onSelected: (value) => _activeTab == 0
                              ? context
                                  .read<BookCatalogBloc>()
                                  .add(DiscoverSortChanged(value))
                              : setState(() => _readerSort = value),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
              Expanded(
                child: _activeTab == 0
                    ? (books.isEmpty
                        ? _emptyList(
                            HiveEmptyState(
                              title: l10n.noBooksYetTitle,
                              subtitle: l10n.noBooksYetSubtitle,
                              primaryLabel: l10n.clearSearch,
                              onPrimaryTap: _clearSearch,
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: books.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final book = books[index];
                              return BookListCard(
                                book: book,
                                onTap: () => context.push(
                                  AppRoutes.bookDetailsPath(book.id),
                                ),
                              );
                            },
                          ))
                    : (readers.isEmpty
                        ? _emptyList(
                            HiveEmptyState(
                              title: l10n.noReadersTitle,
                              subtitle: l10n.noReadersSubtitle,
                              primaryLabel: l10n.clearSearch,
                              onPrimaryTap: _clearSearch,
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: readers.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final reader = readers[index];
                              return HiveCard(
                                key: ValueKey(reader.id),
                                onTap: () => context.push(
                                  AppRoutes.userInfoPath(reader.id),
                                ),
                                child: Row(
                                  children: [
                                    HexAvatar(
                                      initials: reader.initials,
                                      imageUrl: reader.avatarUrl,
                                      size: 44,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            reader.fullName,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            reader.bio.isNotEmpty
                                                ? reader.bio
                                                : leftToRight(
                                                    '@${reader.username}'),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: context.textSecondary,
                                    ),
                                  ],
                                ),
                              );
                            },
                          )),
              ),
            ],
          );
        },
      ),
    );
  }
}
