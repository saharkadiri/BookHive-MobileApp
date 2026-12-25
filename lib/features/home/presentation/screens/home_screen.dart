import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/localization/genre_localization.dart';
import '../../../../core/localization/error_localization.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cards.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../../profile/logic/goals_cubit.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _openFilters(BuildContext context) async {
    final applied = await context.push<bool>(AppRoutes.discoverFilters);
    if ((applied ?? false) && context.mounted) context.go(AppRoutes.discover);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = context.select((AuthBloc b) => b.state.user);
    final userName = user?.firstName ?? '';
    final activeRead = context.select((LibraryBloc b) =>
        b.state.activeReading.isEmpty ? null : b.state.activeReading.first);
    final finishedCount = context.select(
      (LibraryBloc b) => b.state.finishedIn(DateTime.now().year),
    );
    final yearlyGoal =
        context.select((GoalsCubit cubit) => cubit.state.yearlyTarget);

    return Scaffold(
      appBar: const HiveAppBar(),
      body: BlocBuilder<BookCatalogBloc, BookCatalogState>(
        builder: (context, state) {
          if (state.books.isEmpty &&
              (state.status.isInitial || state.status.isLoading)) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.books.isEmpty && state.status.isFailure) {
            return HiveEmptyState(
              title: l10n.couldNotLoad,
              subtitle: localizedError(l10n, state.errorMessage ?? ''),
              primaryLabel: l10n.retry,
              onPrimaryTap: () => context
                  .read<BookCatalogBloc>()
                  .add(const BooksLoadRequested()),
            );
          }
          final books = _forReader(state, user?.favoriteGenres ?? const []);

          return RefreshIndicator(
            onRefresh: () async {
              final bloc = context.read<BookCatalogBloc>()
                ..add(const BooksLoadRequested());
              await bloc.stream.firstWhere((s) => !s.status.isLoading);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(26),
                      ),
                      child: Container(
                        color: AppColors.honeyBanner,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: CustomPaint(
                                painter: HoneycombPatternPainter(
                                  lineColor: AppColors.espresso.withAlpha(24),
                                  hexRadius: 20,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            if (userName.isNotEmpty) ...[
                                              Text(
                                                _greeting(l10n, userName),
                                                style: const TextStyle(
                                                  color: AppColors.espresso,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                            ],
                                            Text(
                                              l10n.homeGreeting,
                                              style: const TextStyle(
                                                color: AppColors.espresso,
                                                fontSize: 21,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.3,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (yearlyGoal > 0)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.espresso,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.auto_stories_rounded,
                                                size: 13,
                                                color: AppColors.honey,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                '$finishedCount/$yearlyGoal',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 14),
                                  // White on the yellow banner in both themes.
                                  Theme(
                                    data: AppTheme.lightTheme,
                                    child: HiveSearchBar(
                                      hint: l10n.homeSearchHint,
                                      readOnly: true,
                                      filledWarm: false,
                                      onTap: () =>
                                          context.go(AppRoutes.discover),
                                      onFilterTap: () => _openFilters(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (activeRead != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: _ContinueReadingCard(entry: activeRead),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 46,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: AppGenres.homeFilters.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final genre = AppGenres.homeFilters[index];
                        return HiveChip(
                          label: localizedGenre(l10n, genre),
                          isSelected: state.selectedHomeGenre == genre,
                          useDarkSelection: true,
                          onTap: () => context
                              .read<BookCatalogBloc>()
                              .add(HomeGenreChanged(genre)),
                        );
                      },
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                    child: Text(
                      l10n.freshFromHive,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
                if (books.isEmpty)
                  SliverToBoxAdapter(
                    child: HiveEmptyState(
                      title: l10n.noBooksYetTitle,
                      subtitle: l10n.homeNoBooks,
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 18,
                      crossAxisSpacing: 14,
                      childAspectRatio: 0.58,
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final book = books[index];
                        return BookCoverCard(
                          book: book,
                          onTap: () => context.push(
                            AppRoutes.bookDetailsPath(book.id),
                          ),
                        );
                      },
                      childCount: books.length,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _greeting(AppLocalizations l10n, String name) {
    final hour = DateTime.now().hour;
    if (hour < 5 || hour >= 18) return l10n.goodEvening(name);
    return hour < 12 ? l10n.goodMorning(name) : l10n.goodAfternoon(name);
  }

  /// "For you" starts with the reader's favourite genres.
  static List<BookModel> _forReader(
    BookCatalogState state,
    List<String> favorites,
  ) {
    if (state.selectedHomeGenre != 'For you' || favorites.isEmpty) {
      return state.homeBooks;
    }
    bool isFavorite(BookModel book) =>
        favorites.contains(book.genre) || book.tags.any(favorites.contains);
    return [
      ...state.homeBooks.where(isFavorite),
      ...state.homeBooks.where((book) => !isFavorite(book)),
    ];
  }
}

class _ContinueReadingCard extends StatelessWidget {
  final LibraryEntryModel entry;
  const _ContinueReadingCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = entry;
    return InkWell(
      onTap: () => context.push(AppRoutes.readingCompanionPath(active.book.id)),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: context.borderColor),
        ),
        child: Row(
          children: [
            BookCoverArt.book(
              active.book,
              width: 42,
              height: 60,
              borderRadius: 7,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.continueReading,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: context.accentText,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    active.book.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: active.progress,
                            minHeight: 5,
                            backgroundColor: context.borderColor,
                            color: AppColors.honey,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${active.progressPercent}%',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: context.textPrimary,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.espresso,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_forward_rounded,
                size: 16,
                color: AppColors.honey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
