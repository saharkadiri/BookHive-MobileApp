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
import '../../../../core/utils/featured_order.dart';
import '../../../../core/widgets/book_cards.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/book_progress.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_text_field.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../ads/logic/ads_cubit.dart';
import '../../../ads/presentation/widgets/ad_slot.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../../premium/logic/packages_cubit.dart';
import '../../../profile/logic/goals_cubit.dart';
import '../../../store/logic/store_bloc.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _booksBeforeAd = 4;
  static const _maxFeatured = 4;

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

    final listings = context.select((StoreBloc b) => b.state.listings);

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
          final books = featuredBooksFirst(
            _forReader(state, user?.favoriteGenres ?? const []),
            listings,
            max: _maxFeatured,
          );

          return RefreshIndicator(
            onRefresh: () async {
              context.read<PackagesCubit>().load();
              context.read<StoreBloc>().add(const StoreLoadRequested());
              final bloc = context.read<BookCatalogBloc>()
                ..add(const BooksLoadRequested());
              await bloc.stream.firstWhere((s) => !s.status.isLoading);
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: _WelcomeBanner(
                    greeting:
                        userName.isEmpty ? null : _greeting(l10n, userName),
                    finished: finishedCount,
                    goal: yearlyGoal,
                    onFilterTap: () => _openFilters(context),
                  ),
                ),
                if (activeRead != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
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
                _BookGrid(books: books.take(_booksBeforeAd).toList()),
                if (books.isNotEmpty)
                  const SliverToBoxAdapter(
                    child: AdSlot(
                      page: AdPage.home,
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 20),
                    ),
                  ),
                _BookGrid(books: books.skip(_booksBeforeAd).toList()),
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

class _BookGrid extends StatelessWidget {
  final List<BookModel> books;
  const _BookGrid({required this.books});

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: books.isEmpty
            ? EdgeInsets.zero
            : const EdgeInsets.fromLTRB(16, 0, 16, 20),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 20,
            crossAxisSpacing: 20,
            childAspectRatio: 0.58,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final book = books[index];
              return BookCoverCard(
                book: book,
                onTap: () => context.push(AppRoutes.bookDetailsPath(book.id)),
              );
            },
            childCount: books.length,
          ),
        ),
      );
}

class _WelcomeBanner extends StatelessWidget {
  final String? greeting;
  final int finished;
  final int goal;
  final VoidCallback onFilterTap;

  const _WelcomeBanner({
    required this.greeting,
    required this.finished,
    required this.goal,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final ink = context.isDark ? AppColors.onWood : AppColors.espresso;
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(26)),
        gradient: context.isDark
            ? const RadialGradient(
                center: Alignment(0.7, -1.1),
                radius: 1.5,
                colors: [Color(0xFF8A5F12), Color(0xFF3B2915)],
              )
            : const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFFCB3D), AppColors.honeyBanner],
              ),
      ),
      child: CustomPaint(
        painter: HoneycombPatternPainter(
          lineColor: ink.withAlpha(20),
          hexRadius: 20,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (greeting != null) ...[
                          Text(
                            greeting!,
                            style: text.titleSmall?.copyWith(color: ink),
                          ),
                          const SizedBox(height: 2),
                        ],
                        Text(
                          l10n.homeGreeting,
                          style: text.headlineMedium?.copyWith(color: ink),
                        ),
                      ],
                    ),
                  ),
                  if (goal > 0) ...[
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.espresso,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.auto_stories_rounded,
                            size: 18,
                            color: AppColors.honey,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$finished/$goal',
                            style: text.titleSmall
                                ?.copyWith(color: AppColors.onWood),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              Theme(
                data: AppTheme.lightTheme,
                child: HiveSearchBar(
                  hint: l10n.homeSearchHint,
                  readOnly: true,
                  filledWarm: false,
                  onTap: () => context.go(AppRoutes.discover),
                  onFilterTap: onFilterTap,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ContinueReadingCard extends StatelessWidget {
  final LibraryEntryModel entry;
  const _ContinueReadingCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final book = entry.book;
    return HiveCard(
      onTap: () => context.push(AppRoutes.readingCompanionPath(book.id)),
      child: Row(
        children: [
          BookCoverArt.book(book, width: 78, height: 117),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.continueReading,
                  style: text.labelSmall?.copyWith(color: context.accentText),
                ),
                const SizedBox(height: 4),
                Text(
                  book.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleLarge,
                ),
                Text(
                  l10n.byAuthor(book.author),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
                const SizedBox(height: 8),
                BookProgress(value: entry.progress),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.pageProgress(
                          entry.currentPage,
                          entry.totalPages,
                          entry.progressPercent,
                        ),
                        style: text.bodySmall,
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_rounded,
                      size: 20,
                      color: context.accentText,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
