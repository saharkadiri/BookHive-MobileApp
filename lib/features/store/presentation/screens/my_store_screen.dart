import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/localization/date_localization.dart';
import '../../../../core/localization/listing_localization.dart';
import '../../../../core/models/exchange_proposal_model.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/service_locator.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/sort_menu.dart';
import '../../../../core/widgets/store_listing_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../../profile/presentation/widgets/seller_review_card.dart';
import '../../logic/exchange_cubit.dart';
import '../../logic/store_bloc.dart';

class MyStoreScreen extends StatefulWidget {
  const MyStoreScreen({super.key});

  @override
  State<MyStoreScreen> createState() => _MyStoreScreenState();
}

class _MyStoreScreenState extends State<MyStoreScreen> {
  ListingType? _tab;
  String _sortBy = 'Recent';
  UserModel? _shop;

  String? _loadedFor;

  @override
  void initState() {
    super.initState();
    context.read<ExchangeCubit>().load();
  }

  Future<void> _loadShop(String userId) async {
    _loadedFor = userId;
    try {
      final details = await ServiceLocator.profiles.fetchReader(userId);
      if (mounted) setState(() => _shop = details?.reader);
    } catch (_) {
      // Offline: the listings still show, only the reviews are missing.
    }
  }

  List<StoreListingModel> _sorted(Iterable<StoreListingModel> listings) {
    final result = listings.toList();
    if (_sortBy == 'Title') {
      result.sort((a, b) => a.title.compareTo(b.title));
    } else if (_sortBy == 'Price') {
      result.sort((a, b) => (a.priceDa ?? 0).compareTo(b.priceDa ?? 0));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final user = context.watch<AuthBloc>().state.user;
    if (user != null && _loadedFor != user.id) _loadShop(user.id);
    final store = context.watch<StoreBloc>().state;
    final exchanges = context.watch<ExchangeCubit>().state;
    final listings =
        user == null ? <StoreListingModel>[] : store.listingsForUser(user.id);
    final sales = _sorted(listings.where((l) => l.isForSale));
    final swaps = _sorted(listings.where((l) => l.isForExchange));
    final shop = _shop ?? user;
    final reviews = shop?.sellerReviewCount ?? 0;

    void addSale() => context.push(AppRoutes.addListing);
    void addSwap() => context.push(AppRoutes.addExchangeListing);

    Widget listingCard(StoreListingModel listing) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: StoreListingCard(
            listing: listing,
            isOwnListing: true,
            actionLabel: l10n.manageListing,
            onActionTap: () =>
                context.push(AppRoutes.manageListingPath(listing.id)),
          ),
        );

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          HivePageTitle(
            title: l10n.myStoreTitle,
            subtitle: listings.isEmpty
                ? l10n.myStoreEmptyTagline
                : l10n.myStoreTagline,
          ),
          const SizedBox(height: 14),
          if (listings.isEmpty && store.status.isLoading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (listings.isEmpty) ...[
            if (user != null) ...[
              Text('${user.fullName} · ${leftToRight('@${user.username}')}',
                  style: text.titleMedium),
              const SizedBox(height: 4),
              Text(
                l10n.emptyStoreCounts(exchanges.active.length),
                style: text.bodySmall,
              ),
            ],
            HiveEmptyState(
              title: l10n.myStoreEmptyTitle,
              subtitle: l10n.myStoreEmptySubtitle,
              primaryLabel: l10n.addSaleListing,
              onPrimaryTap: addSale,
              secondaryLabel: l10n.addExchangeProposal,
              onSecondaryTap: addSwap,
              tertiaryLabel: l10n.browseStore,
              onTertiaryTap: () => context.go(AppRoutes.store),
            ),
            if (exchanges.active.isNotEmpty && user != null)
              _ProposalsCard(proposals: exchanges.active, userId: user.id),
          ] else ...[
            StoreAwningCard(
              shopName: l10n.shopName(user?.firstName ?? ''),
              rating: shop?.sellerRating ?? 0,
              reviewCount: reviews,
              listingsLabel: l10n.storeListingsCount(listings.length),
              reviewsLabel: l10n.storeReviewsCount(reviews),
              eyebrowLabel: l10n.storeAwningEyebrow,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                ReaderCircleAvatar(
                  initials: user?.initials ?? 'BH',
                  radius: 22,
                  imageUrl: user?.avatarUrl,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${user?.fullName ?? ''} · ${leftToRight('@${user?.username ?? ''}')}',
                        style: text.titleSmall,
                      ),
                      Text(
                        [
                          l10n.storeListingsCount(listings.length),
                          if (reviews > 0)
                            l10n.sellerRatingLabel(
                              shop!.sellerRating.toStringAsFixed(1),
                            ),
                        ].join(' · '),
                        style: text.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: HiveButton(
                    label: l10n.addBook,
                    height: 46,
                    borderRadius: 12,
                    onPressed: addSale,
                  ),
                ),
                Expanded(
                  child: HiveButton(
                    label: l10n.exchangeBook,
                    variant: HiveButtonVariant.outlined,
                    height: 46,
                    borderRadius: 12,
                    onPressed: addSwap,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      spacing: 8,
                      children: [
                        for (final (type, label) in [
                          (null, l10n.storeAllTab),
                          (ListingType.sale, l10n.salesBooksTab),
                          (ListingType.exchange, l10n.exchangeBooksTab),
                        ])
                          HiveChip(
                            label: label,
                            isSelected: _tab == type,
                            onTap: () => setState(() => _tab = type),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                SortMenu(
                  value: _sortBy,
                  options: {
                    'Recent': l10n.sortRecent,
                    'Title': l10n.sortTitle,
                    'Price': l10n.sortPrice,
                  },
                  onSelected: (value) => setState(() => _sortBy = value),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (_tab != ListingType.exchange) ...[
              Text(l10n.booksForSale, style: text.titleMedium),
              const SizedBox(height: 10),
              if (sales.isEmpty)
                HiveEmptyState(
                  title: l10n.noSaleBooksTitle,
                  subtitle: l10n.noSaleBooksSubtitle,
                  primaryLabel: l10n.addSaleListing,
                  onPrimaryTap: addSale,
                ),
              ...sales.map(listingCard),
              const SizedBox(height: 8),
            ],
            if (_tab == null) ...[
              Text(l10n.reviewsAboutMe, style: text.titleMedium),
              const SizedBox(height: 8),
              if (reviews == 0)
                HiveCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.noWrittenReviews, style: text.titleSmall),
                      const SizedBox(height: 2),
                      Text(l10n.inviteReaderReview, style: text.bodySmall),
                    ],
                  ),
                ),
              for (final review
                  in _shop?.recentFeedback.take(3) ?? const <UserFeedback>[])
                SellerReviewCard(review: review),
              const SizedBox(height: 18),
            ],
            if (_tab != ListingType.sale) ...[
              Text(l10n.booksForExchange, style: text.titleMedium),
              const SizedBox(height: 10),
              if (swaps.isEmpty)
                HiveEmptyState(
                  title: l10n.noExchangeBooksTitle,
                  subtitle: l10n.noExchangeBooksSubtitle,
                  primaryLabel: l10n.addExchangeProposal,
                  onPrimaryTap: addSwap,
                ),
              ...swaps.map(listingCard),
              if (user != null)
                _ProposalsCard(proposals: exchanges.active, userId: user.id),
            ],
          ],
        ],
      ),
    );
  }
}

class _ProposalsCard extends StatelessWidget {
  final List<ExchangeProposalModel> proposals;
  final String userId;
  const _ProposalsCard({required this.proposals, required this.userId});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final latest = proposals.firstOrNull;
    return HiveCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.activeProposals(proposals.length),
            style: text.titleMedium,
          ),
          if (latest != null) ...[
            const SizedBox(height: 6),
            Text(
              latest.proposerId == userId
                  ? l10n.youOfferedFor(
                      localizedOfferedTitle(l10n, latest),
                      latest.wantedBook.title,
                    )
                  : l10n.readerOfferedFor(
                      latest.proposerName,
                      localizedOfferedTitle(l10n, latest),
                      latest.wantedBook.title,
                    ),
              style: text.bodyMedium,
            ),
            const SizedBox(height: 2),
            Text(
              relativeDate(context, latest.createdAt),
              style: text.bodySmall,
            ),
          ],
          const SizedBox(height: 10),
          HiveButton(
            label: proposals.length == 1
                ? l10n.reviewProposal
                : l10n.viewExchangeProposals,
            variant: HiveButtonVariant.outlined,
            height: 44,
            borderRadius: 12,
            onPressed: () => context.push(
              proposals.length == 1
                  ? AppRoutes.exchangeProposalPath(latest!.id)
                  : AppRoutes.exchangeProposals,
            ),
          ),
        ],
      ),
    );
  }
}
