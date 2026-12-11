import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_card.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/my_snack_bar.dart';
import '../../../../core/widgets/store_listing_card.dart';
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
    final user = context.watch<AuthBloc>().state.user;
    final storeState = context.watch<StoreBloc>().state;
    final myListings = user == null
        ? <StoreListingModel>[]
        : storeState.listingsForUser(user.id);
    final saleListings = myListings.where((l) => l.isForSale).toList();
    final exchangeListings = myListings.where((l) => l.isForExchange).toList();

    return Scaffold(
      appBar: const HiveAppBar(showBack: true, showBrand: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          Text(
            'My Store',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontFamily: 'Georgia',
                ),
          ),
          const SizedBox(height: 2),
          Text(
            'Your books. Their next chapter.',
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
                      '${user.fullName} · @${user.username}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '0 sale listings · 0 exchanges · 0 proposals',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            HiveEmptyState.variant(
              HiveEmptyVariant.emptyMyStore,
              onPrimaryTap: () => context.push(AppRoutes.addListing),
              onSecondaryTap: () =>
                  context.push('${AppRoutes.addListing}?type=exchange'),
              onTertiaryTap: () => context.go(AppRoutes.store),
            ),
          ] else ...[
            // Awning banner card
            StoreAwningCard(
              shopName: "${user?.firstName ?? ''}'s Bookshop",
              listingCount: myListings.length,
              rating: user?.sellerRating ?? 0,
              reviewCount: user?.sellerReviewCount ?? 0,
            ),
            const SizedBox(height: 14),

            // Owner identity
            Row(
              children: [
                ReaderCircleAvatar(
                  initials: user?.initials ?? 'BH',
                  radius: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          if (user?.fullName.isNotEmpty == true) user!.fullName,
                          if (user?.username.isNotEmpty == true)
                            '@${user!.username}',
                        ].join(' · '),
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      Text(
                        (user?.sellerReviewCount ?? 0) > 0
                            ? '${myListings.length} listings · ${user!.sellerRating} seller rating'
                            : '${myListings.length} listings',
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
                    label: 'Add Book',
                    height: 44,
                    borderRadius: 12,
                    onPressed: () => context.push(AppRoutes.addListing),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: HiveButton(
                    label: 'Exchange Book',
                    variant: HiveButtonVariant.outlined,
                    height: 44,
                    borderRadius: 12,
                    onPressed: () =>
                        context.push('${AppRoutes.addListing}?type=exchange'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Filter tabs
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: ['All', 'Sales Books', 'Exchange Books']
                    .map(
                      (tab) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: HiveChip(
                          label: tab,
                          isSelected: _selectedTab == tab,
                          onTap: () => setState(() => _selectedTab = tab),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 18),

            // Books for sale
            if (_selectedTab == 'All' || _selectedTab == 'Sales Books') ...[
              Text('Books for sale',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              if (saleListings.isEmpty)
                // Screen 33: No sale listings
                HiveEmptyState.variant(
                  HiveEmptyVariant.noSaleListings,
                  onPrimaryTap: () => context.push(AppRoutes.addListing),
                  onSecondaryTap: () => setState(() => _selectedTab = 'All'),
                )
              else
                ...saleListings.map(
                  (l) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: StoreListingCard(
                      listing: l,
                      isOwnListing: true,
                      actionLabel: 'Manage listing',
                      onActionTap: () =>
                          context.push(AppRoutes.manageListingPath(l.id)),
                    ),
                  ),
                ),
            ],

            // Reviews abt me
            if (_selectedTab == 'All') ...[
              const SizedBox(height: 8),
              Text('Reviews about me',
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
                          '${user?.sellerRating ?? 0} · ${user?.sellerReviewCount ?? 0} reviews',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'No written reviews yet',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'After a purchase or exchange, invite your reader to share their experience.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],

            // Books for exchange
            if (_selectedTab == 'All' || _selectedTab == 'Exchange Books') ...[
              Text('Books for exchange',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              if (exchangeListings.isEmpty)
                // Screen 31: No exchange listings
                HiveEmptyState.variant(
                  HiveEmptyVariant.noExchangeListings,
                  onPrimaryTap: () =>
                      context.push('${AppRoutes.addListing}?type=exchange'),
                  onSecondaryTap: () => setState(() => _selectedTab = 'All'),
                )
              else
                ...exchangeListings.map(
                  (l) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: StoreListingCard(
                      listing: l,
                      isOwnListing: true,
                      actionLabel: 'Manage listing',
                      onActionTap: () =>
                          context.push(AppRoutes.manageListingPath(l.id)),
                    ),
                  ),
                ),
            ],

            // Active exchange proposals
            if (_selectedTab == 'All') ...[
              const SizedBox(height: 8),
              HiveCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Active exchange proposals · 1',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "You offered Honey & Spice for Nina's The Bee Sting.",
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: context.textPrimary,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Awaiting Nina's reply · Today",
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    HiveButton(
                      label: 'Review proposal',
                      variant: HiveButtonVariant.outlined,
                      height: 40,
                      borderRadius: 10,
                      onPressed: () {
                        MySnackBar.showInfo(
                          context,
                          'Full exchange proposal workflow is scheduled post-MVP.',
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
