import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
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
import '../../../../l10n/app_localizations.dart';
import '../../logic/book_catalog_bloc.dart';

///  Discover Books and Readers
class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _searchCtrl = TextEditingController();
  int _activeTab = 0; // 0 = Books, 1 = Readers

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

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
                          onFilterTap: () =>
                              context.push(AppRoutes.discoverFilters),
                        ),
                        if (state.activeFilterCount > 0)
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
                        if (_activeTab == 0)
                          PopupMenuButton<String>(
                            initialValue: state.sortBy,
                            onSelected: (val) => context
                                .read<BookCatalogBloc>()
                                .add(DiscoverSortChanged(val)),
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                  value: 'All', child: Text(l10n.sortAll)),
                              PopupMenuItem(
                                  value: 'Date', child: Text(l10n.sortDate)),
                              PopupMenuItem(
                                  value: 'Name', child: Text(l10n.sortName)),
                              PopupMenuItem(
                                  value: 'Rate', child: Text(l10n.sortRate)),
                              PopupMenuItem(
                                  value: 'Price', child: Text(l10n.sortPrice)),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: context.cardColor,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: context.borderColor),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    state.sortBy == 'All'
                                        ? l10n.sortBy
                                        : l10n
                                            .sortPrefix(switch (state.sortBy) {
                                            'Date' => l10n.sortDate,
                                            'Name' => l10n.sortName,
                                            'Rate' => l10n.sortRate,
                                            'Price' => l10n.sortPrice,
                                            _ => l10n.sortAll,
                                          }),
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: context.textPrimary),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 16,
                                    color: context.textPrimary,
                                  ),
                                ],
                              ),
                            ),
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
                        ? HiveEmptyState.variant(
                            HiveEmptyVariant.noBooksSearch,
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
                        ? const HiveEmptyState(
                            title: 'No readers just yet',
                            subtitle:
                                'Try another name or username. Your next reading friend could be one search away.',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: readers.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final reader = readers[index];
                              return HiveCard(
                                onTap: () => context.push(
                                  AppRoutes.userInfoPath(reader.id),
                                ),
                                child: Row(
                                  children: [
                                    HexAvatar(
                                      initials: reader.initials,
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
                                            reader.bio,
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
