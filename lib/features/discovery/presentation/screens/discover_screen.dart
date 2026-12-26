import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/featured_order.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/models/user_model.dart';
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
import '../../../ads/logic/ads_cubit.dart';
import '../../../ads/presentation/widgets/ad_slot.dart';
import '../../../store/logic/store_bloc.dart';
import '../../logic/book_catalog_bloc.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _searchCtrl = TextEditingController();
  static const _booksBeforeAd = 5;

  String _readerSort = 'All';

  void _clearSearch() {
    _searchCtrl.clear();
    context.read<BookCatalogBloc>()
      ..add(const DiscoverQueryChanged(''))
      ..add(const DiscoverSearchFieldChanged(BookSearchField.all))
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
    final listings = context.select((StoreBloc b) => b.state.listings);

    return Scaffold(
      appBar: const HiveAppBar(),
      body: BlocBuilder<BookCatalogBloc, BookCatalogState>(
        builder: (context, state) {
          final showBooks = !state.showReaders;
          final books = state.sortBy == 'All'
              ? featuredBooksFirst(state.discoverResults, listings)
              : state.discoverResults;
          final readers = state.readerResults(_readerSort);
          final searchFields = {
            BookSearchField.all: l10n.sortAll,
            BookSearchField.title: l10n.sortTitle,
            BookSearchField.author: l10n.authorLabel,
            BookSearchField.isbn: l10n.isbnLabel,
          };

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
                    Row(
                      children: [
                        Expanded(
                          child: HiveSearchBar(
                            controller: _searchCtrl,
                            hint: !showBooks
                                ? l10n.searchReadersHint
                                : state.searchField == BookSearchField.all
                                    ? l10n.searchBooksHint
                                    : searchFields[state.searchField]!,
                            onChanged: (v) => context
                                .read<BookCatalogBloc>()
                                .add(DiscoverQueryChanged(v)),
                            onFilterTap: showBooks
                                ? () => context.push(AppRoutes.discoverFilters)
                                : null,
                            activeFilterCount: state.activeFilterCount,
                          ),
                        ),
                        if (showBooks) ...[
                          const SizedBox(width: 8),
                          _SearchFieldMenu(
                            value: state.searchField,
                            labels: searchFields,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    HiveSegmentedToggle(
                      options: [
                        (l10n.booksTab, Icons.menu_book_outlined),
                        (l10n.readersTab, Icons.people_outline_rounded),
                      ],
                      selectedIndex: showBooks ? 0 : 1,
                      onChanged: (i) => context
                          .read<BookCatalogBloc>()
                          .add(DiscoverTabChanged(showReaders: i == 1)),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            showBooks
                                ? l10n.trendingNearYou
                                : l10n.suggestedReaders,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        SortMenu(
                          value: showBooks ? state.sortBy : _readerSort,
                          options: showBooks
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
                          onSelected: (value) => showBooks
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
                child: showBooks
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
                              final card = BookListCard(
                                book: book,
                                onTap: () => context.push(
                                  AppRoutes.bookDetailsPath(book.id),
                                ),
                              );
                              if (index !=
                                  min(_booksBeforeAd, books.length) - 1) {
                                return card;
                              }
                              return Column(
                                children: [
                                  card,
                                  const AdSlot(
                                    page: AdPage.search,
                                    padding: EdgeInsets.only(top: 12),
                                  ),
                                ],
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
                                          const SizedBox(height: 4),
                                          _ReaderRating(reader: reader),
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

class _SearchFieldMenu extends StatelessWidget {
  final BookSearchField value;
  final Map<BookSearchField, String> labels;
  const _SearchFieldMenu({required this.value, required this.labels});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<BookSearchField>(
      tooltip: AppLocalizations.of(context).searchIn,
      initialValue: value,
      onSelected: (field) => context
          .read<BookCatalogBloc>()
          .add(DiscoverSearchFieldChanged(field)),
      itemBuilder: (_) => [
        for (final MapEntry(key: field, value: label) in labels.entries)
          PopupMenuItem(value: field, child: Text(label)),
      ],
      child: Container(
        height: 50,
        padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.borderColor),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(labels[value]!, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(width: 2),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: context.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReaderRating extends StatelessWidget {
  final UserModel reader;
  const _ReaderRating({required this.reader});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    if (reader.sellerReviewCount == 0) {
      return Text(AppLocalizations.of(context).notRatedYet, style: style);
    }
    return Row(
      children: [
        const Icon(Icons.star_rounded, size: 15, color: AppColors.star),
        const SizedBox(width: 4),
        Text(
          reader.sellerRating.toStringAsFixed(1),
          style: style?.copyWith(
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
      ],
    );
  }
}
