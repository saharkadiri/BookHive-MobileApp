import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/localization/relative_time_localization.dart';
import '../../../../core/models/library_entry_model.dart';
import '../../../../core/localization/genre_localization.dart';
import '../../../../core/localization/reading_status_localization.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/book_cover_art.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_dialogs.dart';
import '../../../../core/utils/bloc_result.dart';
import '../../../../core/widgets/snack_bar.dart';
import '../../../../core/widgets/spoiler_text.dart';
import '../../../../core/widgets/star_rating_bar.dart';
import '../../../../core/widgets/store_listing_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../library/logic/library_bloc.dart';
import '../../../store/logic/store_bloc.dart';
import '../../data/book_repository.dart';
import '../../logic/book_catalog_bloc.dart';
import '../widgets/review_sheet.dart';
import '../widgets/shared_notes_section.dart';

class BookDetailsScreen extends StatefulWidget {
  final String bookId;
  const BookDetailsScreen({super.key, required this.bookId});

  @override
  State<BookDetailsScreen> createState() => _BookDetailsScreenState();
}

class _BookDetailsScreenState extends State<BookDetailsScreen> {
  bool _sellersExpanded = false;

  late Future<List<SharedNote>> _sharedNotes;

  @override
  void initState() {
    super.initState();
    _sharedNotes = ServiceLocator.books.fetchSharedNotes(widget.bookId);
  }

  Future<void> _share(BookModel book) async {
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(
      ClipboardData(text: '${book.title} – ${book.author} (BookHive)'),
    );
    if (mounted) MySnackBar.showSuccess(context, l10n.bookCopied);
  }

  Future<void> _rate(BookModel book, int rating) async {
    final user = context.read<AuthBloc>().state.user;
    if (user == null) return;
    final library = context.read<LibraryBloc>();
    final result = await addAndWait(
      context.read<BookCatalogBloc>(),
      BookRated(bookId: book.id, author: user, rating: rating),
      resultOf: (state) => state.lastResult,
    );
    // The shelf shows the same rating.
    library.add(const LibraryLoadRequested());
    if (mounted && !result.success) {
      MySnackBar.showError(context, result.message);
    }
  }

  Future<void> _setStatus(BookModel book, ReadingStatus status) async {
    final l10n = AppLocalizations.of(context);
    final library = context.read<LibraryBloc>();
    if (library.state.statusForBook(book.id) == status) return;
    if (status == ReadingStatus.finished) {
      await showFinishBookSheet(context, book);
      return;
    }
    final result = await addAndWait(
      library,
      LibraryStatusUpdated(book: book, status: status),
      resultOf: (state) => state.lastResult,
    );
    if (!mounted) return;
    if (result.success) {
      MySnackBar.showSuccess(
        context,
        l10n.addedToShelf(localizedReadingShelf(l10n, status)),
      );
    } else {
      MySnackBar.showError(context, result.message);
    }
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
        body: Center(
          child: context.watch<BookCatalogBloc>().state.status.isLoading
              ? const CircularProgressIndicator()
              : Text(l10n.bookNotFound),
        ),
      );
    }

    final comments = book.reviews
        .where((review) => review.comment.trim().isNotEmpty)
        .toList();
    final minPrice = sellers.isEmpty
        ? null
        : sellers
            .map((s) => s.priceDa ?? 0)
            .where((p) => p > 0)
            .fold<int?>(null, (a, b) => a == null || b < a ? b : a);

    return Scaffold(
      appBar: HiveAppBar(showBack: true, title: l10n.bookDetails),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          HiveCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _BookHero(book: book, onShare: () => _share(book)),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (book.description.isNotEmpty)
                        Text(
                          book.description,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      if (book.description.isNotEmpty)
                        const SizedBox(height: 16),
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: const [
                            ReadingStatus.finished,
                            ReadingStatus.wantToRead,
                            ReadingStatus.reading,
                          ].map((status) {
                            final selected = readingStatus == status;
                            return Expanded(
                              child: Padding(
                                padding: EdgeInsetsDirectional.only(
                                  end: status == ReadingStatus.reading ? 0 : 8,
                                ),
                                child: _StatusToggleButton(
                                  label: switch (status) {
                                    ReadingStatus.reading => l10n.statusReading,
                                    ReadingStatus.finished =>
                                      l10n.statusFinished,
                                    ReadingStatus.wantToRead =>
                                      l10n.statusWantToRead,
                                  },
                                  icon: switch (status) {
                                    ReadingStatus.reading =>
                                      Icons.auto_stories_rounded,
                                    ReadingStatus.finished =>
                                      Icons.check_rounded,
                                    ReadingStatus.wantToRead =>
                                      Icons.bookmark_border_rounded,
                                  },
                                  isSelected: selected,
                                  onTap: () => _setStatus(book, status),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: Text(l10n.bookRatings,
                    style: Theme.of(context).textTheme.titleLarge),
              ),
              const SizedBox(width: 8),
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
          HiveCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.rateBook,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                InteractiveStarRating(
                  currentRating: book.userRating ?? 0,
                  onRated: (star) => _rate(book, star),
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
                                  ? l10n.availableFromPrice(
                                      groupThousands(minPrice))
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
                    for (final listing in sellers)
                      SellerRowCard(
                        listing: listing,
                        isOwnListing: listing.sellerId == currentUserId,
                        onContactTap: () =>
                            showSellerContactSheet(context, listing: listing),
                        onTap: () => context.push(
                          AppRoutes.listingDetailsPath(listing.id),
                        ),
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
          const SizedBox(height: 24),
          Text(l10n.commentsAboutBook,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          if (comments.isEmpty)
            HiveCard(
              child: Text(
                AppLocalizations.of(context).noBookReviews,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            ...comments.map(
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
                            child: InkWell(
                              onTap: () => context.push(
                                AppRoutes.userInfoPath(rev.authorId),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(rev.authorName,
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall),
                                  Text(
                                      [
                                        if (rev.city.isNotEmpty) rev.city,
                                        localizedRelativeTime(
                                            l10n, rev.timeAgo),
                                      ].join(' · '),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall),
                                ],
                              ),
                            ),
                          ),
                          StarRatingDisplay(
                              rating: rev.rating.toDouble(), iconSize: 13),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SpoilerText(text: rev.comment),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton.icon(
                          onPressed: rev.authorId == currentUserId
                              ? null
                              : () => context
                                  .read<BookCatalogBloc>()
                                  .add(BookReviewLikeToggled(rev)),
                          icon: Icon(
                            rev.isLiked
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            size: 17,
                            color: rev.isLiked
                                ? AppColors.danger
                                : context.accentText,
                          ),
                          label: Text(
                            '${rev.likesCount}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          Center(
            child: TextButton.icon(
              onPressed: () => showReviewSheet(context, book),
              icon: Icon(Icons.edit_note_rounded, color: context.accentText),
              label: Text(
                l10n.rateAndComment,
                style: TextStyle(
                  color: context.accentText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SharedNotesSection(notes: _sharedNotes),
        ],
      ),
    );
  }
}

class _StatusToggleButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatusToggleButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = isSelected ? AppColors.espresso : context.textPrimary;
    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.honey : context.surfaceAltColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? AppColors.honey : context.borderColor,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, size: 20, color: ink),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The book on a cloth in its own colour, with its title and facts.
class _BookHero extends StatelessWidget {
  final BookModel book;
  final VoidCallback onShare;
  const _BookHero({required this.book, required this.onShare});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final cloth = BookCloth.of(
      book.title,
      book.coverStartColor,
      book.coverEndColor,
      book.coverTextColor,
    );
    final facts = [
      if (book.year > 0) '${book.year}',
      if (book.genre.isNotEmpty) localizedGenre(l10n, book.genre),
      if (book.pages > 0) l10n.pageCount(book.pages),
    ];
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 150,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppDimensions.radiusLg),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.alphaBlend(
                      cloth.start.withAlpha(150), context.cardColor),
                  context.cardColor,
                ],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
          child: Column(
            children: [
              BookCoverArt.book(book, width: 140, height: 210),
              const SizedBox(height: 18),
              Text(
                book.title,
                textAlign: TextAlign.center,
                style: text.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                l10n.byAuthor(book.author),
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: context.textSecondary),
              ),
              const SizedBox(height: 10),
              StarRatingDisplay(
                rating: book.averageRating,
                iconSize: 19,
                suffixText:
                    '${book.averageRating.toStringAsFixed(1)} (${book.ratingCount})',
              ),
              if (facts.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  facts.join(' · '),
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
              ],
              if (book.tags.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  book.tags.map((tag) => localizedGenre(l10n, tag)).join(' · '),
                  textAlign: TextAlign.center,
                  style: text.titleSmall?.copyWith(color: context.accentText),
                ),
              ],
            ],
          ),
        ),
        PositionedDirectional(
          top: 4,
          end: 4,
          child: IconButton(
            tooltip: l10n.shareLabel,
            icon: Icon(Icons.share_outlined,
                size: 20, color: context.textPrimary),
            onPressed: onShare,
          ),
        ),
      ],
    );
  }
}
