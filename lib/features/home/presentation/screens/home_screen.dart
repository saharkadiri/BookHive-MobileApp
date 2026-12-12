import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cards.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../../profile/logic/goals_cubit.dart';

/// Home with
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final userName =
        context.select((AuthBloc b) => b.state.user?.firstName ?? '');
    final activeRead = context.select((LibraryBloc b) =>
        b.state.reading.isNotEmpty ? b.state.reading.first : null);
    final finishedCount =
        context.select((LibraryBloc b) => b.state.finished.length);
    final localGoal = context.select((GoalsCubit g) => g.state.yearlyTarget);
    final userGoal =
        context.select((AuthBloc b) => b.state.user?.yearlyGoalTarget ?? 0);
    final yearlyGoal = localGoal > 0 ? localGoal : userGoal;

    return Scaffold(
      appBar: const HiveAppBar(),
      body: BlocBuilder<BookCatalogBloc, BookCatalogState>(
        builder: (context, state) {
          if (state.status.isLoading && state.books.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          final books = state.homeBooks;

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(22),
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
                                              l10n.goodMorning(userName),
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
                                              fontSize: 20,
                                              fontWeight: FontWeight.w900,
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
                                _HomeHeroHighlightCard(entry: activeRead),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Genres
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
                      final genreLabel = switch (genre) {
                        'For you' => l10n.categoryForYou,
                        'Fiction' => l10n.categoryFiction,
                        'Romance' => l10n.categoryRomance,
                        'Mystery' => l10n.categoryMystery,
                        'Fantasy' => l10n.categoryFantasy,
                        'Nonfiction' => l10n.categoryNonfiction,
                        _ => genre,
                      };
                      return HiveChip(
                        label: genreLabel,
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

              // Section heading
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: Text(
                    l10n.freshFromHive,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.50,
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
          );
        },
      ),
    );
  }
}

/// evite redundancy
class _HomeHeroHighlightCard extends StatelessWidget {
  final LibraryEntryModel? entry;
  const _HomeHeroHighlightCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = entry;
    if (active == null) {
      return InkWell(
        onTap: () => context.go(AppRoutes.discover),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: context.cardColor,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.honeySoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.menu_book_rounded,
                    color: AppColors.espresso, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.startNextChapter,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      l10n.startNextChapterSub,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded,
                  size: 18, color: context.textPrimary),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: () => context.push(AppRoutes.readingCompanionPath(active.book.id)),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: context.cardColor,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            BookCoverArt(
              title: active.book.title,
              author: active.book.author,
              startColor: active.book.coverStartColor,
              endColor: active.book.coverEndColor,
              textColor: active.book.coverTextColor,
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
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: AppColors.honeyDark,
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
