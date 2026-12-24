import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/models/listing_model.dart';
import '../../../../core/router/app_routes.dart';
import '../../../../core/widgets/bookhive_artwork.dart';
import '../../../../core/widgets/hex_avatar.dart';
import '../../../../core/widgets/hive_app_bar.dart';
import '../../../../core/widgets/hive_button.dart';
import '../../../../core/widgets/hive_chip.dart';
import '../../../../core/widgets/hive_empty_state.dart';
import '../../../../core/widgets/hive_sheet.dart';
import '../../../../core/widgets/store_listing_card.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../discovery/logic/book_catalog_bloc.dart';
import '../../logic/store_bloc.dart';

/// The shop of another reader.
class StorefrontScreen extends StatefulWidget {
  final String sellerId;
  const StorefrontScreen({super.key, required this.sellerId});

  @override
  State<StorefrontScreen> createState() => _StorefrontScreenState();
}

class _StorefrontScreenState extends State<StorefrontScreen> {
  ListingType? _type;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final seller = context.select(
      (BookCatalogBloc bloc) => bloc.state.findReaderById(widget.sellerId),
    );
    final all = context
        .watch<StoreBloc>()
        .state
        .listingsForUser(widget.sellerId)
        .where((listing) => listing.status == ListingStatus.available)
        .toList();
    final listings =
        all.where((l) => _type == null || l.type == _type).toList();
    void openProfile() => context.push(AppRoutes.userInfoPath(widget.sellerId));

    if (seller == null) {
      return Scaffold(
        appBar: const HiveAppBar(showBack: true),
        body: HiveEmptyState(
          title: l10n.readerNotFound,
          subtitle: l10n.noStoreResults,
        ),
      );
    }

    final handle = leftToRight('@${seller.username}');

    return Scaffold(
      appBar: const HiveAppBar(showBack: true),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          HivePageTitle(
            title: l10n.storeOf(seller.firstName),
            subtitle: all.isEmpty
                ? l10n.noActiveListingsOf(handle)
                : l10n.prelovedFrom(handle),
          ),
          const SizedBox(height: 14),
          if (all.isEmpty)
            HiveEmptyState(
              title: l10n.noAvailableBooks,
              subtitle: l10n.shelvesTakingBreather(seller.firstName),
              primaryLabel: l10n.browseStore,
              onPrimaryTap: () => context.go(AppRoutes.store),
              secondaryLabel: l10n.viewPublicProfile,
              onSecondaryTap: openProfile,
            )
          else ...[
            StoreAwningCard(
              shopName: l10n.shopName(seller.firstName),
              rating: seller.sellerRating,
              reviewCount: seller.sellerReviewCount,
              listingsLabel: l10n.booksCount(all.length),
              reviewsLabel: l10n.storeReviewsCount(seller.sellerReviewCount),
              eyebrowLabel: l10n.storeAwningEyebrow,
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                ReaderCircleAvatar(
                  initials: seller.initials,
                  imageUrl: seller.avatarUrl,
                  radius: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${seller.fullName} · $handle',
                        style: text.titleSmall,
                      ),
                      Text(
                        [
                          l10n.storeListingsCount(all.length),
                          if (seller.sellerReviewCount > 0)
                            l10n.sellerRatingLabel(
                              seller.sellerRating.toStringAsFixed(1),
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
            HiveButton(
              label: l10n.viewPublicProfile,
              variant: HiveButtonVariant.outlined,
              height: 44,
              borderRadius: 14,
              onPressed: openProfile,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (type, label) in [
                  (null, l10n.allListings),
                  (ListingType.sale, l10n.forSale),
                  (ListingType.exchange, l10n.forExchange),
                ])
                  HiveChip(
                    label: label,
                    isSelected: _type == type,
                    onTap: () => setState(() => _type = type),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (listings.isEmpty)
              Text(l10n.noStoreResults, style: text.bodySmall),
            for (final listing in listings)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: StoreListingCard(
                  listing: listing,
                  actionLabel: l10n.viewBookDetails,
                  onActionTap: () =>
                      context.push(AppRoutes.listingDetailsPath(listing.id)),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
