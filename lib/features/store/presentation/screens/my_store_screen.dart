import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../core/widgets/store_listing_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/logic/auth_bloc.dart';
import '../../logic/store_bloc.dart';

///My Store  Empty State
class MyStoreScreen extends StatefulWidget {
  const MyStoreScreen({super.key});

  @override
  State<MyStoreScreen> createState() => _MyStoreScreenState();
}

class _MyStoreScreenState extends State<MyStoreScreen> {
  String _selectedTab = 'All'; // All, Sales Books, Exchange Books

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = context.watch<AuthBloc>().state.user;
    final storeState = context.watch<StoreBloc>().state;
    final myListings = user == null
        ? <StoreListingModel>[]
        : storeState.listingsForUser(user.id);
    final saleListings = myListings.where((l) => l.isForSale).toList();

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(
            l10n.myShop,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFamily: 'Georgia',
                ),
          ),
          const SizedBox(height: 2),
          Text(
            l10n.myStoreTagline,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 14),

          // Screen 29: Empty My Store state when user has 0 listings
          if (myListings.isEmpty) ...[
            if (user != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      l10n.saleListingCount(0),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            HiveEmptyState(
              title: l10n.myStoreEmptyTitle,
              subtitle: l10n.myStoreEmptySubtitle,
              primaryLabel: l10n.addSaleListing,
              onPrimaryTap: () => context.push(AppRoutes.addListing),
              secondaryLabel: l10n.addExchangeProposal,
              onSecondaryTap: () => MySnackBar.showInfo(
                context,
                l10n.featureComingLater,
              ),
              tertiaryLabel: l10n.browseStore,
              onTertiaryTap: () => context.push(AppRoutes.store),
            ),
          ] else ...[
            // Awning banner card
            StoreAwningCard(
              shopName: l10n.shopName(user?.firstName ?? ''),
              rating: user?.sellerRating ?? 0,
              reviewCount: user?.sellerReviewCount ?? 0,
              listingsLabel: l10n.storeListingsCount(myListings.length),
              reviewsLabel:
                  l10n.storeReviewsCount(user?.sellerReviewCount ?? 0),
              eyebrowLabel: l10n.storeAwningEyebrow,
            ),
            const SizedBox(height: 14),

            // Owner identity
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
                        user?.fullName ?? '',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        (user?.sellerReviewCount ?? 0) > 0
                            ? '${l10n.storeListingsCount(myListings.length)} · ${user!.sellerRating} ${l10n.avgRating}'
                            : l10n.storeListingsCount(myListings.length),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Add Book and Exchange Book
            Row(
              children: [
                Expanded(
                  child: HiveButton(
                    label: l10n.addBook,
                    height: 44,
                    borderRadius: 12,
                    onPressed: () => context.push(AppRoutes.addListing),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HiveButton(
                    label: l10n.exchangeBook,
                    variant: HiveButtonVariant.outlined,
                    height: 44,
                    borderRadius: 12,
                    onPressed: () => MySnackBar.showInfo(
                      context,
                      l10n.featureComingLater,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Filter tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  (value: 'All', label: l10n.storeAllTab),
                  (value: 'Sales Books', label: l10n.salesBooksTab),
                ]
                    .map(
                      (tab) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: HiveChip(
                          label: tab.label,
                          isSelected: _selectedTab == tab.value,
                          onTap: () => setState(() => _selectedTab = tab.value),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 18),

            // Books for sale
            if (_selectedTab == 'All' || _selectedTab == 'Sales Books') ...[
              Text(l10n.booksForSale,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              if (saleListings.isEmpty)
                // Screen 33: No sale listings
                HiveEmptyState(
                  title: l10n.noSaleBooksTitle,
                  subtitle: l10n.noSaleBooksSubtitle,
                  primaryLabel: l10n.addSaleListing,
                  onPrimaryTap: () => context.push(AppRoutes.addListing),
                )
              else
                ...saleListings.map(
                  (l) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: StoreListingCard(
                      listing: l,
                      isOwnListing: true,
                      actionLabel: l10n.manageListing,
                      onActionTap: () =>
                          context.push(AppRoutes.manageListingPath(l.id)),
                    ),
                  ),
                ),
            ],

            // Reviews abt me
            if (_selectedTab == 'All') ...[
              const SizedBox(height: 8),
              Text(l10n.reviewsAboutMe,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              HiveCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            size: 16, color: AppColors.star),
                        const SizedBox(width: 5),
                        Text(
                          '${user?.sellerRating ?? 0} · ${l10n.sellerReviewCount(user?.sellerReviewCount ?? 0)}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.noWrittenReviews,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      l10n.inviteReaderReview,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
          ],
        ],
      ),
    );
  }
}
