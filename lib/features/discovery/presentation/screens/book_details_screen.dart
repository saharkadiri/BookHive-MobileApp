import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/localization/relative_time_localization.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_dialogs.dart';
import '../../../../core/widgets/my_progress_button.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../core/widgets/star_rating_bar.dart';
import '../../../../core/widgets/store_listing_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../../store/logic/store_bloc.dart';
import '../../logic/book_catalog_bloc.dart';

/// Book Details
class BookDetailsScreen extends StatefulWidget {
  final String bookId;
  const BookDetailsScreen({super.key, required this.bookId});

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  bool _sellersExpanded = false;

  void _openCommentSheet(BuildContext context, BookModel book) {
    final commentCtrl = TextEditingController();
    int selectedRating = book.userRating ?? 5;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppLocalizations.of(context).rateAndComment,
                      style: Theme.of(ctx).textTheme.titleLarge),
                  const SizedBox(height: 6),
                  Text(book.title, style: Theme.of(ctx).textTheme.bodySmall),
                  const SizedBox(height: 12),
                  InteractiveStarRating(
                    currentRating: selectedRating,
                    onRated: (val) => setSheetState(() => selectedRating = val),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: commentCtrl,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: AppLocalizations.of(context).reviewHint,
                    ),
                  ),
                  const SizedBox(height: 16),
                  MyProgressButton(
                    label: AppLocalizations.of(context).postReview,
                    borderRadius: 12,
                    onPressedAsync: () async {
                      final text = commentCtrl.text.trim();
                      if (text.isEmpty) {
                        MySnackBar.showError(
                          ctx,
                          'Please write a comment before posting.',
                        );
                        return;
                      }
                      final user = context.read<AuthBloc>().state.user;
                      if (user == null) {
                        MySnackBar.showError(
                          ctx,
                          'Sign in to post a review.',
                        );
                        return;
                      }
                      final catalogBloc = context.read<BookCatalogBloc>();
                      final previousResult = catalogBloc.state.lastResult;
                      catalogBloc.add(
                        BookCommentAdded(
                          bookId: book.id,
                          author: user,
                          rating: selectedRating,
                          comment: text,
                        ),
                      );
                      final savedState = await catalogBloc.stream.firstWhere(
                        (state) =>
                            state.lastResult != null &&
                            !identical(state.lastResult, previousResult),
                      );
                      if (!ctx.mounted || !context.mounted) return;
                      if (savedState.lastResult?.success == true) {
                        Navigator.of(ctx).pop();
                        MySnackBar.showSuccess(
                          context,
                          savedState.lastResult?.message ?? 'Review posted!',
                        );
                      } else {
                        MySnackBar.showError(
                          ctx,
                          savedState.lastResult?.message ??
                              'Could not post review.',
                        );
                      }
                    },
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final book = context.select(
      (BookCatalogBloc b) => b.state.findById(widget.bookId),
    );
    final currentUserId =
        context.select((AuthBloc b) => b.state.user?.id ?? '');
    final readingStatus = context.select(
      (LibraryBloc b) => b.state.statusForBook(widget.bookId),
    );
    final sellers = context.select(
      (StoreBloc b) => b.state.sellersForBook(widget.bookId),
    );

    if (book == null) {
      return Scaffold(
        appBar: HiveAppBar(showBack: true, title: l10n.bookDetails),
        body: Center(child: Text(l10n.bookNotFound)),
      );
    }

    final minPrice = sellers.isEmpty
        ? null
        : sellers
            .map((s) => s.priceDa ?? 0)
            .where((p) => p > 0)
            .fold<int?>(null, (a, b) => a == null || b < a ? b : a);

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Row(
            children: [
              const Spacer(),
              Text(
                l10n.bookDetails,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Spacer(),
              IconButton(
                icon: Icon(Icons.share_outlined,
                    size: 20, color: context.textSecondary),
                onPressed: () {
                  MySnackBar.showSuccess(
                    context,
                    'Shared "${book.title}" link!',
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Main book info card
          HiveCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BookCoverArt(
                      title: book.title,
                      author: book.author,
                      startColor: book.coverStartColor,
                      endColor: book.coverEndColor,
                      textColor: book.coverTextColor,
                      width: 82,
                      height: 118,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            l10n.byAuthor(book.author),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            l10n.bookMetadata(
                                book.year, book.genre, book.pages),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 8),
                          StarRatingDisplay(
                            rating: book.averageRating,
                            suffixText:
                                '${book.averageRating.toStringAsFixed(1)} (${book.ratingCount})',
                          ),
                          if (book.tags.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              book.tags.join(' · '),
                              style: const TextStyle(
                                color: AppColors.honeyDark,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  book.description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textPrimary,
                      ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: ReadingStatus.values.map((status) {
                    final selected = readingStatus == status;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: status == ReadingStatus.wantToRead ? 0 : 8,
                        ),
                        child: _StatusToggleButton(
                          label: switch (status) {
                            ReadingStatus.reading => l10n.statusReading,
                            ReadingStatus.finished => l10n.statusFinished,
                            ReadingStatus.wantToRead => l10n.statusWantToRead,
                          },
                          isSelected: selected,
                          onTap: () async {
                            final libraryBloc = context.read<LibraryBloc>();
                            final previousResult = libraryBloc.state.lastResult;
                            libraryBloc.add(
                              LibraryStatusUpdated(
                                book: book,
                                status: status,
                              ),
                            );
                            final savedState =
                                await libraryBloc.stream.firstWhere(
                              (state) =>
                                  state.lastResult != null &&
                                  !identical(state.lastResult, previousResult),
                            );
                            if (!context.mounted) return;
                            MySnackBar.showFromResult(
                              context,
                              savedState.lastResult!,
                            );
                          },
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Book ratings card
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l10n.bookRatings,
                  style: Theme.of(context).textTheme.titleMedium),
              Text(l10n.ratingCount(book.ratingCount),
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 8),
          HiveCard(
            child: Row(
              children: [
                Column(
                  children: [
                    Text(
                      book.averageRating.toStringAsFixed(1),
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    StarRatingDisplay(rating: book.averageRating, iconSize: 13),
                    const SizedBox(height: 3),
                    Text(l10n.outOfFive,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: RatingBreakdownBars(breakdown: book.ratingBreakdown),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // star rating card
          HiveCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.rateBook,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                InteractiveStarRating(
                  currentRating: book.userRating ?? 0,
                  onRated: (star) async {
                    final catalogBloc = context.read<BookCatalogBloc>();
                    final previousResult = catalogBloc.state.lastResult;
                    catalogBloc.add(BookRated(bookId: book.id, rating: star));
                    final savedState = await catalogBloc.stream.firstWhere(
                      (state) =>
                          state.lastResult != null &&
                          !identical(state.lastResult, previousResult),
                    );
                    if (!context.mounted) return;
                    MySnackBar.showFromResult(context, savedState.lastResult!);
                  },
                ),
                Text(
                  book.userRating != null
                      ? l10n.yourRatingSaved(book.userRating!)
                      : l10n.tapStarToRate,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Sellers
          HiveCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () =>
                      setState(() => _sellersExpanded = !_sellersExpanded),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.honeySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.storefront_outlined,
                          size: 20,
                          color: AppColors.espresso,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.sellersCount(sellers.length),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            Text(
                              minPrice != null
                                  ? l10n.availableFromPrice(minPrice)
                                  : l10n.noActiveListings,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        _sellersExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: context.textSecondary,
                      ),
                    ],
                  ),
                ),
                if (_sellersExpanded) ...[
                  const SizedBox(height: 10),
                  if (sellers.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        l10n.noOneSellingCopy,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  else ...[
                    ...sellers.map(
                      (listing) {
                        final isOwn = listing.sellerId == currentUserId;
                        return SellerRowCard(
                          listing: listing,
                          isOwnListing: isOwn,
                          onContactTap: () => showSellerContactSheet(
                            context,
                            listing: listing,
                          ),
                          onBuyTap: () => context.push(
                            isOwn
                                ? AppRoutes.manageListingPath(listing.id)
                                : AppRoutes.listingDetailsPath(listing.id),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.sellerDeliveryNote,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Comments section
          Text(l10n.commentsAboutBook,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          if (book.reviews.isEmpty)
            HiveCard(
              child: Text(
                AppLocalizations.of(context).noBookReviews,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            ...book.reviews.map(
              (rev) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: HiveCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          HexAvatar(initials: rev.authorInitials, size: 34),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(rev.authorName,
                                    style:
                                        Theme.of(context).textTheme.titleSmall),
                                Text(
                                    '${rev.city} · ${localizedRelativeTime(l10n, rev.timeAgo)}',
                                    style:
                                        Theme.of(context).textTheme.bodySmall),
                              ],
                            ),
                          ),
                          StarRatingDisplay(
                              rating: rev.rating.toDouble(), iconSize: 13),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(rev.comment,
                          style: Theme.of(context).textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
            ),

          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: () => _openCommentSheet(context, book),
              icon: const Icon(Icons.edit_note_rounded,
                  color: AppColors.honeyDark),
              label: const Text(
                'Rate & comment',
                style: TextStyle(
                  color: AppColors.honeyDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusToggleButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusToggleButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.honey : context.surfaceAltColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.honey : context.borderColor,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: isSelected ? AppColors.espresso : context.textPrimary,
          ),
        ),
      ),
    );
  }
}
