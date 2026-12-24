import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/localization/genre_localization.dart';
import '../../../../core/localization/relative_time_localization.dart';
import '../../../../core/localization/error_localization.dart';
import '../../../../core/models/book_model.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/service_locator.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/network_errors.dart';
import '../../../../core/widgets/book_cards.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_dialogs.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/spoiler_text.dart';
import '../../../../core/widgets/star_rating_bar.dart';
import '../../../../core/widgets/store_listing_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../community/logic/community_bloc.dart';
import '../../../community/presentation/widgets/post_list_item.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../../store/logic/store_bloc.dart';
import '../../data/profile_repository.dart';
import '../widgets/seller_review_card.dart';
import '../widgets/seller_review_sheet.dart';

/// The public profile of a reader.
class UserInfoScreen extends StatefulWidget {
  final String userId;
  const UserInfoScreen({super.key, required this.userId});

  @override
  State<UserInfoScreen> createState() => _UserInfoScreenState();
}

class _UserInfoScreenState extends State<UserInfoScreen> {
  ReaderDetails? _details;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final details = await ServiceLocator.profiles.fetchReader(widget.userId);
      if (!mounted) return;
      setState(() {
        _details = details;
        _isLoading = false;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = errorMessage(error);
      });
    }
  }

  Future<void> _review(UserModel reader) async {
    final userId = context.read<AuthBloc>().state.user?.id;
    final own = reader.recentFeedback
        .where((review) => review.reviewerId == userId)
        .firstOrNull;
    final saved = await showSellerReviewSheet(
      context,
      sellerId: reader.id,
      name: reader.firstName,
      rating: own?.rating ?? 0,
      comment: own?.comment ?? '',
    );
    if (saved && mounted) await _load();
  }

  String _replyTime(AppLocalizations l10n, int? minutes) => switch (minutes) {
        null => '–',
        < 60 => l10n.underOneHour,
        < 1440 => l10n.hoursShort((minutes / 60).round()),
        _ => l10n.daysShort((minutes / 1440).round()),
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final catalog = context.watch<BookCatalogBloc>().state;
    final reader = _details?.reader ?? catalog.findReaderById(widget.userId);
    final isMe =
        context.select((AuthBloc bloc) => bloc.state.user?.id) == widget.userId;

    if (reader == null) {
      return Scaffold(
        appBar: const HiveAppBar(showBack: true),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : HiveEmptyState(
                title: l10n.readerNotFound,
                subtitle: localizedError(l10n, _error ?? ''),
                primaryLabel: l10n.retry,
                onPrimaryTap: _load,
              ),
      );
    }

    final listings = context
        .watch<StoreBloc>()
        .state
        .listingsForUser(widget.userId)
        .where((listing) => listing.status == ListingStatus.available)
        .toList();
    final contact = listings
        .where((l) => l.isForSale && l.sellerPhone.trim().isNotEmpty)
        .firstOrNull;
    final posts =
        context.watch<CommunityBloc>().state.postsByUser(widget.userId);
    final finished = [
      for (final id in _details?.finishedBookIds ?? const <String>[])
        if (catalog.findById(id) case final book?) book,
    ];
    final reviews = <(BookModel, BookReview)>[
      for (final book in catalog.books)
        for (final review in book.reviews)
          if (review.authorId == widget.userId &&
              review.comment.trim().isNotEmpty)
            (book, review),
    ];

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
        children: [
          HiveCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    HexAvatar(
                      initials: reader.initials,
                      imageUrl: reader.avatarUrl,
                      size: 64,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(reader.fullName, style: text.titleLarge),
                          Text(leftToRight('@${reader.username}'),
                              style: text.bodySmall),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (reader.city.isNotEmpty) reader.city,
                              if (reader.memberSinceYear > 0)
                                l10n.memberSince('${reader.memberSinceYear}'),
                            ].join(' · '),
                            style: text.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          reader.sellerReviewCount == 0
                              ? Text(l10n.noSellerReviews,
                                  style: text.bodySmall)
                              : StarRatingDisplay(
                                  rating: reader.sellerRating,
                                  suffixText:
                                      '${reader.sellerRating.toStringAsFixed(1)} (${reader.sellerReviewCount})',
                                ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (reader.bio.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    '“${reader.bio}”',
                    style: text.bodyMedium?.copyWith(
                      fontFamily: AppFonts.serif,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                if (reader.favoriteGenres.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    reader.favoriteGenres
                        .map((genre) => localizedGenre(l10n, genre))
                        .join(' · '),
                    style: text.titleSmall?.copyWith(color: context.accentText),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _metric('${reader.booksRead}', l10n.booksRead),
                    _metric('${reader.booksSold}', l10n.booksSold),
                    _metric(
                      reader.responseRate == null
                          ? '–'
                          : '${reader.responseRate}%',
                      l10n.responseRate,
                    ),
                    _metric(
                      _replyTime(l10n, reader.replyMinutes),
                      l10n.averageReply,
                    ),
                  ],
                ),
                if (!isMe) ...[
                  const SizedBox(height: 16),
                  if (contact != null) ...[
                    HiveButton(
                      label: l10n.contactSeller,
                      borderRadius: 12,
                      height: 46,
                      onPressed: () =>
                          showSellerContactSheet(context, listing: contact),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    spacing: 10,
                    children: [
                      Expanded(
                        child: HiveButton(
                          label: l10n.viewStoreShort,
                          variant: HiveButtonVariant.outlined,
                          borderRadius: 12,
                          height: 44,
                          onPressed: () => context.push(
                            AppRoutes.storefrontPath(widget.userId),
                          ),
                        ),
                      ),
                      Expanded(
                        child: HiveButton(
                          label: l10n.leaveReview,
                          variant: HiveButtonVariant.outlined,
                          borderRadius: 12,
                          height: 44,
                          onPressed: () => _review(reader),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (reader.sellerReviewCount > 0) ...[
            _section(
              l10n.readerRatings,
              trailing: l10n.sellerReviewCount(reader.sellerReviewCount),
            ),
            HiveCard(
              child: Row(
                children: [
                  Column(
                    children: [
                      Text(
                        reader.sellerRating.toStringAsFixed(1),
                        style: text.headlineLarge,
                      ),
                      StarRatingDisplay(
                          rating: reader.sellerRating, iconSize: 13),
                    ],
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child:
                        RatingBreakdownBars(breakdown: reader.ratingBreakdown),
                  ),
                ],
              ),
            ),
          ],
          _section(l10n.recentFeedback),
          if (reader.recentFeedback.isEmpty)
            HiveCard(
              child: Text(l10n.noFeedbackComments, style: text.bodySmall),
            ),
          for (final review in reader.recentFeedback.take(5))
            SellerReviewCard(review: review),
          if (finished.isNotEmpty) ...[
            _section(l10n.booksRead),
            SizedBox(
              height: 196,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: finished.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) => SizedBox(
                  width: 104,
                  child: BookCoverCard(
                    book: finished[index],
                    onTap: () => context.push(
                      AppRoutes.bookDetailsPath(finished[index].id),
                    ),
                  ),
                ),
              ),
            ),
          ],
          if (reviews.isNotEmpty) ...[
            _section(l10n.bookReviewsTitle),
            for (final (book, review) in reviews.take(5))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: HiveCard(
                  onTap: () => context.push(AppRoutes.bookDetailsPath(book.id)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(book.title, style: text.titleSmall),
                          ),
                          StarRatingDisplay(
                            rating: review.rating.toDouble(),
                            iconSize: 13,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SpoilerText(text: review.comment),
                      const SizedBox(height: 6),
                      Text(
                        localizedRelativeTime(l10n, review.timeAgo),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
          ],
          if (listings.isNotEmpty) ...[
            _section(l10n.booksFrom(reader.firstName)),
            for (final listing in listings)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: StoreListingCard(
                  listing: listing,
                  isOwnListing: isMe,
                  actionLabel: l10n.viewBookDetails,
                  onActionTap: () =>
                      context.push(AppRoutes.listingDetailsPath(listing.id)),
                ),
              ),
          ],
          if (posts.isNotEmpty) ...[
            _section(l10n.postsLabel),
            for (final post in posts.take(3))
              PostListItem(key: ValueKey(post.id), post: post),
          ],
        ],
      ),
    );
  }

  Widget _section(String title, {String? trailing}) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 18, 0, 10),
      child: Row(
        children: [
          Expanded(child: Text(title, style: text.titleMedium)),
          if (trailing != null) Text(trailing, style: text.bodySmall),
        ],
      ),
    );
  }

  Widget _metric(String value, String label) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          Text(value, style: text.titleMedium),
          const SizedBox(height: 2),
          Text(label, textAlign: TextAlign.center, style: text.bodySmall),
        ],
      ),
    );
  }
}
