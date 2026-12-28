import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/bloc/async_status.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/models/user_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/services/service_locator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/shop_front.dart';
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
import '../../logic/store_bloc.dart';
import '../widgets/listing_actions.dart';

class MyStoreScreen extends StatefulWidget {
  const MyStoreScreen({super.key});

  @override
  State<MyStoreScreen> createState() => _MyStoreScreenState();
}

class _MyStoreScreenState extends State<MyStoreScreen> {
  ListingType? _tab;
  String _saleSort = 'Recent';
  String _swapSort = 'Recent';
  UserModel? _shop;

  String? _loadedFor;
  int _shopRequest = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final userId = context.read<AuthBloc>().state.user?.id;
    if (_loadedFor == userId) return;

    _loadedFor = userId;
    _shop = null;
    final request = ++_shopRequest;
    if (userId != null) unawaited(_loadShop(userId, request));
  }

  Future<void> _loadShop(String userId, int request) async {
    try {
      final details = await ServiceLocator.profiles.fetchReader(userId);
      if (mounted &&
          request == _shopRequest &&
          context.read<AuthBloc>().state.user?.id == userId) {
        setState(() => _shop = details?.reader);
      }
    } catch (_) {}
  }

  List<StoreListingModel> _sorted(
    Iterable<StoreListingModel> listings,
    String sortBy,
  ) {
    final result = listings.toList();
    if (sortBy == 'Title') {
      result.sort((a, b) => a.title.compareTo(b.title));
    } else if (sortBy == 'Price') {
      result.sort((a, b) => (a.priceDa ?? 0).compareTo(b.priceDa ?? 0));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final user = context.watch<AuthBloc>().state.user;
    final store = context.watch<StoreBloc>().state;
    final listings =
        user == null ? <StoreListingModel>[] : store.listingsForUser(user.id);
    final sales = _sorted(listings.where((l) => l.isForSale), _saleSort);
    final swaps = _sorted(listings.where((l) => l.isForExchange), _swapSort);
    final shop = _shop ?? user;
    final reviews = shop?.sellerReviewCount ?? 0;

    void addSale() => context.push(AppRoutes.addListing);
    void addSwap() => context.push(AppRoutes.addExchangeListing);

    Widget listingCard(StoreListingModel listing) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: StoreListingCard(
            listing: listing,
            isOwnListing: true,
            trailing: PopupMenuButton<VoidCallback>(
              tooltip: l10n.manageListing,
              padding: EdgeInsets.zero,
              style: IconButton.styleFrom(
                alignment: AlignmentDirectional.topEnd,
              ),
              icon: Icon(
                Icons.more_vert_rounded,
                color: context.textSecondary,
              ),
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () =>
                      context.push(AppRoutes.manageListingPath(listing.id)),
                  child: Text(l10n.editLabel),
                ),
                PopupMenuItem(
                  value: () => confirmRemoveListing(context, listing),
                  child: Text(
                    l10n.deleteLabel,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
              ],
            ),
          ),
        );

    final proposalsButton = HiveButton(
      label: l10n.exchangeProposalsTitle,
      leadingIcon: Icons.swap_horiz_rounded,
      variant: HiveButtonVariant.outlined,
      height: 46,
      borderRadius: 12,
      onPressed: () => context.push(AppRoutes.exchangeProposals),
    );

    final adsButton = HiveButton(
      label: l10n.myAdsTitle,
      leadingIcon: Icons.campaign_outlined,
      variant: HiveButtonVariant.outlined,
      height: 46,
      borderRadius: 12,
      onPressed: () => context.push(AppRoutes.myAds),
    );

    Widget listHeader(String title, {Widget? sort}) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              Expanded(child: Text(title, style: text.titleLarge)),
              if (sort != null) sort,
            ],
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
          else if (listings.isEmpty)
            HiveEmptyState(
              title: l10n.myStoreEmptyTitle,
              subtitle: l10n.myStoreEmptySubtitle,
              primaryLabel: l10n.addSaleListing,
              onPrimaryTap: addSale,
              secondaryLabel: l10n.addExchangeProposal,
              onSecondaryTap: addSwap,
              tertiaryLabel: l10n.browseStore,
              onTertiaryTap: () => context.go(AppRoutes.store),
            )
          else ...[
            ShopFront(
              name: l10n.shopName(user?.firstName ?? ''),
              eyebrow: l10n.storeAwningEyebrow,
              countLabel: l10n.storeListingsCount(listings.length),
              reviewsLabel: reviews > 0
                  ? '${(shop?.sellerRating ?? 0).toStringAsFixed(1)} · ${l10n.storeReviewsCount(reviews)}'
                  : null,
              listings: listings,
              onOpen: (listing) =>
                  context.push(AppRoutes.listingDetailsPath(listing.id)),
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
            const SizedBox(height: 10),
            proposalsButton,
            const SizedBox(height: 10),
            adsButton,
            const SizedBox(height: 14),
            SingleChildScrollView(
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
            const SizedBox(height: 18),
            if (_tab != ListingType.exchange) ...[
              listHeader(l10n.booksForSale,
                  sort: sales.isEmpty
                      ? null
                      : SortMenu(
                          value: _saleSort,
                          options: {
                            'Recent': l10n.sortRecent,
                            'Title': l10n.sortTitle,
                            'Price': l10n.sortPrice,
                          },
                          onSelected: (value) =>
                              setState(() => _saleSort = value),
                        )),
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
            if (_tab != ListingType.sale) ...[
              listHeader(l10n.booksForExchange,
                  sort: swaps.isEmpty
                      ? null
                      : SortMenu(
                          value: _swapSort,
                          options: {
                            'Recent': l10n.sortRecent,
                            'Title': l10n.sortTitle,
                          },
                          onSelected: (value) =>
                              setState(() => _swapSort = value),
                        )),
              if (swaps.isEmpty)
                HiveEmptyState(
                  title: l10n.noExchangeBooksTitle,
                  subtitle: l10n.noExchangeBooksSubtitle,
                  primaryLabel: l10n.addExchangeProposal,
                  onPrimaryTap: addSwap,
                ),
              ...swaps.map(listingCard),
              const SizedBox(height: 8),
            ],
            if (_tab == null) ...[
              listHeader(l10n.reviewsAboutMe),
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
            ],
          ],
          if (listings.isEmpty) ...[
            proposalsButton,
            const SizedBox(height: 10),
            adsButton,
          ],
        ],
      ),
    );
  }
}
